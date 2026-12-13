package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"football-time-guessr/api/internal/rounds"
)

var imageBytes = []byte("\xff\xd8\xff\xe0fake jpeg")

// wikimedia stands in for upload.wikimedia.org. It counts requests and can fail chosen paths.
type wikimedia struct {
	*httptest.Server
	requests atomic.Int32
	failing  atomic.Value // path prefix that answers 404
	seenUA   atomic.Value
}

func newWikimedia(t *testing.T) *wikimedia {
	t.Helper()
	w := &wikimedia{}
	w.failing.Store("")
	w.Server = httptest.NewServer(http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		w.requests.Add(1)
		w.seenUA.Store(r.UserAgent())
		if p := w.failing.Load().(string); p != "" && strings.HasPrefix(r.URL.Path, p) {
			http.NotFound(rw, r)
			return
		}
		rw.Header().Set("Content-Type", "image/jpeg")
		_, _ = rw.Write(imageBytes)
	}))
	t.Cleanup(w.Close)
	return w
}

func testCatalog(t *testing.T, base string) rounds.Catalog {
	t.Helper()
	photos := make([]rounds.Photo, 40)
	for i := range photos {
		photos[i] = rounds.Photo{
			ID:            fmt.Sprintf("Q%03d", i),
			ImageURL:      fmt.Sprintf("%s/thumb/Q%03d.JPG?utm_source=test", base, i),
			TakenAt:       time.Date(1950+i, 6, 13, 0, 0, 0, 0, time.UTC),
			DatePrecision: rounds.PrecisionDay,
			UploadedAt:    time.Date(2016, 1, 1, 0, 0, 0, 0, time.UTC),
			Views:         int64(1_000_000 - i*20_000),
		}
	}
	c, err := rounds.NewCatalog(rounds.CatalogFile{ViewsUntil: time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), Photos: photos})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

func newRotator(c rounds.Catalog, out string, existing map[string]bool) *rotator {
	dl := newDownloader(0)
	dl.backoff = time.Millisecond
	return &rotator{catalog: c, out: out, existing: existing, dl: dl}
}

// listFiles returns every file under dir as a slash-separated key, like rclone lsf -R.
func listFiles(t *testing.T, dir string) []string {
	t.Helper()
	var keys []string
	err := filepath.WalkDir(dir, func(p string, d os.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, err := filepath.Rel(dir, p)
		keys = append(keys, filepath.ToSlash(rel))
		return err
	})
	if os.IsNotExist(err) {
		return nil
	}
	if err != nil {
		t.Fatal(err)
	}
	slices.Sort(keys)
	return keys
}

func roundKeys(keys []string) []string {
	var out []string
	for _, k := range keys {
		if strings.HasPrefix(k, "rounds/") {
			out = append(out, k)
		}
	}
	return out
}

func TestRotateWritesRoundsAndImages(t *testing.T) {
	w := newWikimedia(t)
	c := testCatalog(t, w.URL)
	out := t.TempDir()
	r := newRotator(c, out, map[string]bool{})
	if err := r.run(t.Context(), 2); err != nil {
		t.Fatal(err)
	}

	if got, want := roundKeys(listFiles(t, out)), []string{"rounds/1.json", "rounds/2.json"}; !slices.Equal(got, want) {
		t.Fatalf("rounds = %v, want %v", got, want)
	}
	if ua, _ := w.seenUA.Load().(string); !strings.Contains(ua, "github.com/subhaneetshrestha/football-time-guessr") {
		t.Errorf("User-Agent = %q, want one that names the project URL", ua)
	}
	for n := rounds.Number(1); n <= 2; n++ {
		raw, err := os.ReadFile(filepath.Join(out, "rounds", fmt.Sprintf("%d.json", n)))
		if err != nil {
			t.Fatal(err)
		}
		var f rounds.Frozen
		if err := json.Unmarshal(raw, &f); err != nil {
			t.Fatal(err)
		}
		if f.Version != 1 || f.Number != n || len(f.Photos) != 10 {
			t.Fatalf("round %d = version %d number %d photos %d", n, f.Version, f.Number, len(f.Photos))
		}
		for _, p := range f.Photos {
			got, err := os.ReadFile(filepath.Join(out, filepath.FromSlash(p.Image)))
			if err != nil || string(got) != string(imageBytes) {
				t.Errorf("image %s = %q, %v", p.Image, got, err)
			}
			if !strings.HasSuffix(p.Image, ".jpg") {
				t.Errorf("image key %q should have a lower-case extension", p.Image)
			}
		}
	}
	for _, k := range listFiles(t, out) {
		if strings.Contains(k, ".tmp-") {
			t.Errorf("temp file left behind: %s", k)
		}
	}
}

func TestRotateRerunDoesNothing(t *testing.T) {
	w := newWikimedia(t)
	c := testCatalog(t, w.URL)
	first := t.TempDir()
	if err := newRotator(c, first, map[string]bool{}).run(t.Context(), 3); err != nil {
		t.Fatal(err)
	}
	existing := map[string]bool{}
	for _, k := range listFiles(t, first) {
		existing[k] = true
	}
	before := w.requests.Load()

	second := t.TempDir()
	if err := newRotator(c, second, existing).run(t.Context(), 3); err != nil {
		t.Fatal(err)
	}
	if got := listFiles(t, second); len(got) != 0 {
		t.Errorf("second run wrote %v", got)
	}
	if got := w.requests.Load() - before; got != 0 {
		t.Errorf("second run made %d downloads", got)
	}
}

func TestRotateFillsGap(t *testing.T) {
	w := newWikimedia(t)
	c := testCatalog(t, w.URL)
	existing := map[string]bool{"rounds/1.json": true, "rounds/2.json": true}
	out := t.TempDir()
	if err := newRotator(c, out, existing).run(t.Context(), 5); err != nil {
		t.Fatal(err)
	}
	got := roundKeys(listFiles(t, out))
	want := []string{"rounds/3.json", "rounds/4.json", "rounds/5.json"}
	if !slices.Equal(got, want) {
		t.Errorf("rounds = %v, want %v", got, want)
	}
}

func TestRotateSkipsImagesTheBucketHas(t *testing.T) {
	w := newWikimedia(t)
	c := testCatalog(t, w.URL)
	f, err := rounds.Freeze(rounds.Pick(c, 1))
	if err != nil {
		t.Fatal(err)
	}
	existing := map[string]bool{}
	for _, p := range f.Photos {
		existing[p.Image] = true
	}
	out := t.TempDir()
	if err := newRotator(c, out, existing).run(t.Context(), 1); err != nil {
		t.Fatal(err)
	}
	if got := w.requests.Load(); got != 0 {
		t.Errorf("made %d downloads for images the bucket has", got)
	}
	if got := listFiles(t, out); !slices.Equal(got, []string{"rounds/1.json"}) {
		t.Errorf("files = %v, want only the round", got)
	}
}

func TestRotateFailedDownloadLeavesNoRound(t *testing.T) {
	w := newWikimedia(t)
	c := testCatalog(t, w.URL)
	f, err := rounds.Freeze(rounds.Pick(c, 2))
	if err != nil {
		t.Fatal(err)
	}
	// Round 2's last photo fails; round 1 stays fine unless it shares that photo.
	bad := strings.TrimSuffix(strings.TrimPrefix(f.Photos[9].Image, "images/"), ".jpg")
	w.failing.Store("/thumb/" + bad)

	out := t.TempDir()
	err = newRotator(c, out, map[string]bool{}).run(t.Context(), 3)
	if err == nil {
		t.Fatal("run succeeded despite a failed download")
	}
	files := listFiles(t, out)
	if slices.Contains(files, "rounds/2.json") || slices.Contains(files, "rounds/3.json") {
		t.Errorf("round written after a failed download: %v", roundKeys(files))
	}
	for _, k := range files {
		if strings.Contains(k, ".tmp-") || strings.Contains(k, bad) {
			t.Errorf("unexpected file %s", k)
		}
	}
}

func TestDownloaderRejectsBadResponses(t *testing.T) {
	var calls atomic.Int32
	tests := []struct {
		name        string
		handler     http.HandlerFunc
		wantCalls   int32
		wantSuccess bool
	}{
		{"html page", func(w http.ResponseWriter, _ *http.Request) {
			w.Header().Set("Content-Type", "text/html")
			_, _ = w.Write([]byte("<html>"))
		}, 1, false},
		{"not found is not retried", func(w http.ResponseWriter, r *http.Request) { http.NotFound(w, r) }, 1, false},
		{"server error is retried", func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusBadGateway) }, maxAttempts, false},
		{"throttled once then fine", func(w http.ResponseWriter, _ *http.Request) {
			if calls.Load() == 1 {
				w.Header().Set("Retry-After", "0")
				w.WriteHeader(http.StatusTooManyRequests)
				return
			}
			w.Header().Set("Content-Type", "image/png")
			_, _ = w.Write(imageBytes)
		}, 2, true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			calls.Store(0)
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				calls.Add(1)
				tc.handler(w, r)
			}))
			t.Cleanup(srv.Close)
			dl := newDownloader(0)
			dl.backoff = time.Millisecond
			_, err := dl.fetch(context.Background(), srv.URL)
			if (err == nil) != tc.wantSuccess {
				t.Errorf("err = %v, want success %v", err, tc.wantSuccess)
			}
			if calls.Load() != tc.wantCalls {
				t.Errorf("calls = %d, want %d", calls.Load(), tc.wantCalls)
			}
		})
	}
}

func TestReadListing(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "existing.txt")
	if err := os.WriteFile(path, []byte("images/\nimages/Q1.jpg\nrounds/\nrounds/1.json\n\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		name string
		path string
		want []string
	}{
		{"listing", path, []string{"images/Q1.jpg", "rounds/1.json"}},
		{"missing file is an empty bucket", filepath.Join(dir, "nope.txt"), nil},
		{"no flag", "", nil},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := readListing(tc.path)
			if err != nil {
				t.Fatal(err)
			}
			if len(got) != len(tc.want) {
				t.Fatalf("got %v, want %v", got, tc.want)
			}
			for _, k := range tc.want {
				if !got[k] {
					t.Errorf("missing %s in %v", k, got)
				}
			}
		})
	}
}
