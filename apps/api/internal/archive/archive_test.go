package archive

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strconv"
	"strings"
	"sync"
	"testing"
	"time"

	"football-time-guessr/api/internal/rounds"
)

const (
	testKeyID  = "keyid"
	testKey    = "secret"
	testBucket = "ftg-archive"
)

// fakeB2 stands in for the B2 API and the download host. Authorization tokens are numbered,
// and revoke makes the current account token stop working, as B2 does when a token expires.
type fakeB2 struct {
	*httptest.Server
	t *testing.T

	mu          sync.Mutex
	authCalls   int
	dlAuthCalls int
	fileCalls   int
	account     string // the account token that works now
	buckets     string // JSON for allowed.buckets
	files       map[string][]byte
	dlAuthBody  map[string]any
	rejectFiles bool
}

func newFakeB2(t *testing.T) *fakeB2 {
	t.Helper()
	f := &fakeB2{t: t, files: map[string][]byte{}, buckets: `[{"id":"bucket123","name":"` + testBucket + `"}]`}
	f.Server = httptest.NewServer(http.HandlerFunc(f.serve))
	t.Cleanup(f.Close)
	return f
}

func (f *fakeB2) serve(w http.ResponseWriter, r *http.Request) {
	f.mu.Lock()
	defer f.mu.Unlock()
	fail := func(code int, b2code string) {
		w.WriteHeader(code)
		_, _ = w.Write([]byte(`{"status":` + strconv.Itoa(code) + `,"code":"` + b2code + `"}`))
	}
	switch {
	case r.URL.Path == "/b2api/v4/b2_authorize_account":
		if id, key, ok := r.BasicAuth(); !ok || id != testKeyID || key != testKey {
			fail(http.StatusUnauthorized, "unauthorized")
			return
		}
		f.authCalls++
		f.account = "account-token-" + string(rune('0'+f.authCalls))
		_, _ = w.Write([]byte(`{"authorizationToken":"` + f.account + `","apiInfo":{"storageApi":{"apiUrl":"` + f.URL +
			`","downloadUrl":"` + f.URL + `","allowed":{"buckets":` + f.buckets + `}}}}`))
	case r.URL.Path == "/b2api/v4/b2_get_download_authorization":
		if r.Method != http.MethodPost || r.Header.Get("Authorization") != f.account {
			fail(http.StatusUnauthorized, "bad_auth_token")
			return
		}
		f.dlAuthCalls++
		f.dlAuthBody = map[string]any{}
		if err := json.NewDecoder(r.Body).Decode(&f.dlAuthBody); err != nil {
			f.t.Errorf("download authorization body: %v", err)
		}
		_, _ = w.Write([]byte(`{"authorizationToken":"dl-token-` + string(rune('0'+f.dlAuthCalls)) + `"}`))
	case strings.HasPrefix(r.URL.Path, "/file/"+testBucket+"/"):
		f.fileCalls++
		if f.rejectFiles || r.Header.Get("Authorization") != f.account {
			fail(http.StatusUnauthorized, "expired_auth_token")
			return
		}
		body, ok := f.files[strings.TrimPrefix(r.URL.Path, "/file/"+testBucket+"/")]
		if !ok {
			fail(http.StatusNotFound, "not_found")
			return
		}
		_, _ = w.Write(body)
	default:
		fail(http.StatusNotFound, "not_found")
	}
}

func (f *fakeB2) putRound(t *testing.T, n rounds.Number, number rounds.Number) {
	t.Helper()
	fr := rounds.Frozen{
		Version:  rounds.FrozenVersion,
		Number:   number,
		Timeline: rounds.Timeline{StartYear: 1872, EndYear: 2026},
		Photos: []rounds.FrozenPhoto{{
			ID: "Q1", Image: "images/Q1.jpg", TakenAt: time.Date(2012, 6, 13, 0, 0, 0, 0, time.UTC),
			DatePrecision: rounds.PrecisionDay, Difficulty: rounds.Easy,
		}},
	}
	raw, err := json.Marshal(fr)
	if err != nil {
		t.Fatal(err)
	}
	f.mu.Lock()
	f.files["rounds/"+strconv.Itoa(int(n))+".json"] = raw
	f.mu.Unlock()
}

func (f *fakeB2) revoke() {
	f.mu.Lock()
	f.account = "revoked"
	f.mu.Unlock()
}

func (f *fakeB2) counts() (auth, dlAuth, file int) {
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.authCalls, f.dlAuthCalls, f.fileCalls
}

func newClient(t *testing.T, f *fakeB2) *Client {
	t.Helper()
	c, err := New(Config{KeyID: testKeyID, Key: testKey, Bucket: testBucket, APIURL: f.URL + "/"})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

func TestRound(t *testing.T) {
	tests := []struct {
		name      string
		setup     func(*testing.T, *fakeB2)
		ask       rounds.Number
		wantFound bool
		wantErr   bool
	}{
		{"frozen round", func(t *testing.T, f *fakeB2) { f.putRound(t, 7, 7) }, 7, true, false},
		{"not frozen yet", func(*testing.T, *fakeB2) {}, 7, false, false},
		{"wrong round in file", func(t *testing.T, f *fakeB2) { f.putRound(t, 7, 8) }, 7, false, true},
		{"not json", func(_ *testing.T, f *fakeB2) { f.files["rounds/7.json"] = []byte("<html>") }, 7, false, true},
		{"unknown version", func(_ *testing.T, f *fakeB2) {
			f.files["rounds/7.json"] = []byte(`{"version":2,"number":7,"photos":[{"id":"Q1","image":"images/Q1.jpg"}]}`)
		}, 7, false, true},
		{"key scoped to another bucket", func(_ *testing.T, f *fakeB2) { f.buckets = `[{"id":"x","name":"other"}]` }, 7, false, true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			f := newFakeB2(t)
			tc.setup(t, f)
			fr, found, err := newClient(t, f).Round(t.Context(), tc.ask)
			if (err != nil) != tc.wantErr || found != tc.wantFound {
				t.Fatalf("found = %v, err = %v; want found %v, error %v", found, err, tc.wantFound, tc.wantErr)
			}
			if found && (fr.Number != 7 || fr.Photos[0].Image != "images/Q1.jpg") {
				t.Errorf("round = %+v", fr)
			}
		})
	}
}

func TestAuthorizeFailureNamesNoSecret(t *testing.T) {
	f := newFakeB2(t)
	c, err := New(Config{KeyID: testKeyID, Key: "wrong", Bucket: testBucket, APIURL: f.URL})
	if err != nil {
		t.Fatal(err)
	}
	_, _, err = c.Round(t.Context(), 1)
	if err == nil || !strings.Contains(err.Error(), "401 (unauthorized)") || strings.Contains(err.Error(), "wrong") {
		t.Errorf("err = %v", err)
	}
}

func TestSingleNullNamedBucketIsAccepted(t *testing.T) {
	f := newFakeB2(t)
	f.buckets = `[{"id":"bucket123","name":null}]`
	f.putRound(t, 3, 3)
	if _, found, err := newClient(t, f).Round(t.Context(), 3); err != nil || !found {
		t.Errorf("found = %v, err = %v", found, err)
	}
}

func TestReauthorizesAfterUnauthorized(t *testing.T) {
	f := newFakeB2(t)
	f.putRound(t, 1, 1)
	f.putRound(t, 2, 2)
	c := newClient(t, f)
	if _, _, err := c.Round(t.Context(), 1); err != nil {
		t.Fatal(err)
	}
	f.revoke()
	if _, found, err := c.Round(t.Context(), 2); err != nil || !found {
		t.Fatalf("found = %v, err = %v after the token was revoked", found, err)
	}
	if auth, _, _ := f.counts(); auth != 2 {
		t.Errorf("authorized %d times, want 2", auth)
	}
}

func TestPersistentUnauthorizedIsAnError(t *testing.T) {
	f := newFakeB2(t)
	f.putRound(t, 1, 1)
	f.rejectFiles = true
	if _, _, err := newClient(t, f).Round(t.Context(), 1); err == nil || !strings.Contains(err.Error(), "401") {
		t.Errorf("err = %v, want a 401", err)
	}
	if auth, _, file := f.counts(); auth != 2 || file != 2 {
		t.Errorf("authorized %d times, downloaded %d times; want one retry each", auth, file)
	}
}

func TestSessionRefreshesAfterLifetime(t *testing.T) {
	f := newFakeB2(t)
	f.putRound(t, 1, 1)
	f.putRound(t, 2, 2)
	c := newClient(t, f)
	now := time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC)
	c.now = func() time.Time { return now }

	if _, _, err := c.Round(t.Context(), 1); err != nil {
		t.Fatal(err)
	}
	now = now.Add(22 * time.Hour)
	if _, _, err := c.Round(t.Context(), 2); err != nil {
		t.Fatal(err)
	}
	if auth, _, _ := f.counts(); auth != 1 {
		t.Errorf("authorized %d times within 22 h, want 1", auth)
	}
	now = now.Add(2 * time.Hour)
	f.putRound(t, 3, 3)
	if _, _, err := c.Round(t.Context(), 3); err != nil {
		t.Fatal(err)
	}
	if auth, _, _ := f.counts(); auth != 2 {
		t.Errorf("authorized %d times after 24 h, want 2", auth)
	}
}

func TestImageURL(t *testing.T) {
	f := newFakeB2(t)
	c := newClient(t, f)
	now := time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC)
	c.now = func() time.Time { return now }

	got, err := c.ImageURL(t.Context(), "images/Q1.jpg")
	if err != nil {
		t.Fatal(err)
	}
	u, err := url.Parse(got)
	if err != nil {
		t.Fatal(err)
	}
	if u.Path != "/file/"+testBucket+"/images/Q1.jpg" || u.Query().Get("Authorization") != "dl-token-1" || !strings.HasPrefix(got, f.URL) {
		t.Errorf("ImageURL = %s", got)
	}
	if f.dlAuthBody["bucketId"] != "bucket123" || f.dlAuthBody["fileNamePrefix"] != "images/" || f.dlAuthBody["validDurationInSeconds"] != float64(604800) {
		t.Errorf("download authorization request = %v", f.dlAuthBody)
	}

	// The token is reused for 6 days, then replaced while it still has a day left.
	now = now.Add(5*24*time.Hour + 23*time.Hour)
	if got, _ := c.ImageURL(t.Context(), "images/Q2.jpg"); !strings.Contains(got, "dl-token-1") {
		t.Errorf("token was replaced early: %s", got)
	}
	now = now.Add(2 * time.Hour)
	if got, _ := c.ImageURL(t.Context(), "images/Q2.jpg"); !strings.Contains(got, "dl-token-2") {
		t.Errorf("token was not refreshed with under a day left: %s", got)
	}
	if _, err := c.ImageURL(t.Context(), "rounds/1.json"); err == nil {
		t.Error("signed a key outside images/")
	}
}

func TestImageURLReauthorizes(t *testing.T) {
	f := newFakeB2(t)
	c := newClient(t, f)
	if _, err := c.ImageURL(t.Context(), "images/Q1.jpg"); err != nil {
		t.Fatal(err)
	}
	f.revoke()
	c.dl = nil // ask for a download token again
	if _, err := c.ImageURL(t.Context(), "images/Q1.jpg"); err != nil {
		t.Fatal(err)
	}
}

func TestCache(t *testing.T) {
	f := newFakeB2(t)
	c := newClient(t, f)

	for range 2 {
		if _, found, err := c.Round(t.Context(), 3); found || err != nil {
			t.Fatalf("miss: found = %v, err = %v", found, err)
		}
	}
	if _, _, file := f.counts(); file != 2 {
		t.Errorf("%d downloads for 2 misses, want 2 (misses are not cached)", file)
	}

	f.putRound(t, 3, 3)
	if _, found, _ := c.Round(t.Context(), 3); !found {
		t.Fatal("round not found once frozen")
	}
	_, _, before := f.counts()
	f.revoke() // the bucket going away must not matter now
	if _, found, err := c.Round(t.Context(), 3); !found || err != nil {
		t.Errorf("cached round: found = %v, err = %v", found, err)
	}
	if _, _, after := f.counts(); after != before {
		t.Errorf("cached round was downloaded again")
	}
}

func TestNewRejectsBadConfig(t *testing.T) {
	tests := []Config{
		{Key: "k", Bucket: "b"},
		{KeyID: "i", Bucket: "b"},
		{KeyID: "i", Key: "k"},
		{KeyID: "i", Key: "k", Bucket: "b", APIURL: "ftp://x"},
	}
	for _, cfg := range tests {
		if _, err := New(cfg); err == nil {
			t.Errorf("New(%+v) succeeded", cfg)
		}
	}
}
