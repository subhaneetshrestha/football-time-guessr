package httpapi

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"strings"
	"testing"
	"time"

	"football-time-guessr/api/internal/rounds"
)

type fakeFrozen struct {
	frozen   rounds.Frozen
	found    bool
	err      error
	imageErr error
	asked    []rounds.Number
}

func (f *fakeFrozen) Round(_ context.Context, n rounds.Number) (rounds.Frozen, bool, error) {
	f.asked = append(f.asked, n)
	return f.frozen, f.found, f.err
}

func (f *fakeFrozen) ImageURL(_ context.Context, key string) (string, error) {
	return "https://bucket.test/" + key + "?Authorization=tok", f.imageErr
}

// frozenRound is recognizable: it is round n, but its only photo is not in the catalog.
func frozenRound(n rounds.Number) rounds.Frozen {
	return rounds.Frozen{
		Version:  rounds.FrozenVersion,
		Number:   n,
		Timeline: rounds.Timeline{StartYear: 1800, EndYear: n.Day().Year()},
		Photos: []rounds.FrozenPhoto{{
			ID: "QFROZEN", Image: "images/QFROZEN.jpg", TakenAt: time.Date(1999, 1, 1, 0, 0, 0, 0, time.UTC),
			DatePrecision: rounds.PrecisionYear, Difficulty: rounds.Hard,
		}},
	}
}

func routerWithFrozen(t *testing.T, today rounds.Number, f FrozenRounds) http.Handler {
	t.Helper()
	now := func() time.Time { return today.Day().Add(9 * time.Hour) }
	return NewRouter(testCatalog(t), now, nil, f)
}

func firstPhoto(t *testing.T, body []byte) (id, imageURL string) {
	t.Helper()
	var resp struct {
		Photos []struct {
			ID       string `json:"id"`
			ImageURL string `json:"imageUrl"`
		} `json:"photos"`
	}
	if err := json.Unmarshal(body, &resp); err != nil || len(resp.Photos) == 0 {
		t.Fatalf("body %s: %v", body, err)
	}
	return resp.Photos[0].ID, resp.Photos[0].ImageURL
}

func TestFrozenRoundsAreServedWithSignedImages(t *testing.T) {
	tests := []struct {
		name string
		path string
		ask  rounds.Number
	}{
		{"daily", "/rounds/daily", 20},
		{"past round", "/rounds/7", 7},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			f := &fakeFrozen{frozen: frozenRound(tc.ask), found: true}
			rec := get(t, routerWithFrozen(t, 20, f), tc.path)
			if rec.Code != http.StatusOK {
				t.Fatalf("status = %d", rec.Code)
			}
			id, img := firstPhoto(t, rec.Body.Bytes())
			if id != "QFROZEN" || img != "https://bucket.test/images/QFROZEN.jpg?Authorization=tok" {
				t.Errorf("photo = %s %s, want the frozen one with a signed URL", id, img)
			}
			if len(f.asked) != 1 || f.asked[0] != tc.ask {
				t.Errorf("asked for %v, want [%d]", f.asked, tc.ask)
			}
		})
	}
}

func TestFrozenFallsBackToCatalog(t *testing.T) {
	tests := []struct {
		name   string
		frozen FrozenRounds
	}{
		{"nil", nil},
		{"not frozen yet", &fakeFrozen{}},
		{"bucket error", &fakeFrozen{err: errors.New("bucket down")}},
		{"image signing fails for a photo the catalog lacks", &fakeFrozen{frozen: frozenRound(7), found: true, imageErr: errors.New("no token")}},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			want := get(t, routerWithFrozen(t, 20, nil), "/rounds/7")
			got := get(t, routerWithFrozen(t, 20, tc.frozen), "/rounds/7")
			if got.Code != http.StatusOK || got.Body.String() != want.Body.String() {
				t.Errorf("status %d; body differs from the catalog's round:\n%s", got.Code, got.Body)
			}
		})
	}
}

func TestSigningFailureUsesCatalogImageURL(t *testing.T) {
	c := testCatalog(t)
	frozen, err := rounds.Freeze(rounds.Pick(c, 7))
	if err != nil {
		t.Fatal(err)
	}
	f := &fakeFrozen{frozen: frozen, found: true, imageErr: errors.New("no token")}
	rec := get(t, routerWithFrozen(t, 20, f), "/rounds/7")
	want := get(t, routerWithFrozen(t, 20, nil), "/rounds/7")
	if rec.Code != http.StatusOK || rec.Body.String() != want.Body.String() {
		t.Errorf("frozen round with unsignable images should serve the catalog's Wikimedia URLs:\n%s", rec.Body)
	}
	if _, img := firstPhoto(t, rec.Body.Bytes()); !strings.HasPrefix(img, "https://example.test/") {
		t.Errorf("imageUrl = %s", img)
	}
}

func TestFrozenIsNotAskedAboutInvalidRounds(t *testing.T) {
	f := &fakeFrozen{frozen: frozenRound(20), found: true}
	h := routerWithFrozen(t, 20, f)
	for _, path := range []string{"/rounds/0", "/rounds/20", "/rounds/21", "/rounds/x", "/rounds/archive"} {
		get(t, h, path)
	}
	if len(f.asked) != 0 {
		t.Errorf("asked the archive for %v", f.asked)
	}
}
