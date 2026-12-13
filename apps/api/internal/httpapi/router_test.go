package httpapi

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"

	"football-time-guessr/api/internal/rounds"
)

// update rewrites the golden file: go test ./internal/httpapi -run Golden -update
var update = flag.Bool("update", false, "rewrite testdata golden files")

func testCatalog(t *testing.T) rounds.Catalog {
	t.Helper()
	photos := make([]rounds.Photo, 40)
	for i := range photos {
		photos[i] = rounds.Photo{
			ID:            fmt.Sprintf("Q%03d", i),
			Title:         "title",
			ImageURL:      "https://example.test/img.jpg",
			TakenAt:       time.Date(1950+i, 6, 13, 0, 0, 0, 0, time.UTC),
			DatePrecision: rounds.PrecisionDay,
			Location:      rounds.Location{Lat: 1.5, Lng: 2.5, Name: "Stadium"},
			Attribution:   rounds.Attribution{Artist: "A", License: "CC BY 4.0", SourceURL: "https://example.test/file"},
			Views:         int64(1000 - i),
		}
	}
	c, err := rounds.NewCatalog(rounds.CatalogFile{ViewsUntil: time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), Photos: photos})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

// dayNow is round 20 (2027-01-02).
var dayNow = time.Date(2027, 1, 2, 9, 0, 0, 0, time.UTC)

func newTestRouter(t *testing.T) http.Handler {
	t.Helper()
	now := func() time.Time { return dayNow }
	return NewRouter(testCatalog(t), now, nil)
}

func TestHealth(t *testing.T) {
	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/healthz", nil)
	newTestRouter(t).ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d", rec.Code, http.StatusOK)
	}
	if body := strings.TrimSpace(rec.Body.String()); body != `{"status":"ok"}` {
		t.Fatalf("body = %s", body)
	}
}

type fakePinger struct{ err error }

func (f fakePinger) Ping(context.Context) error { return f.err }

func TestReady(t *testing.T) {
	now := func() time.Time { return time.Date(2026, 12, 12, 9, 0, 0, 0, time.UTC) }
	tests := []struct {
		name       string
		db         Pinger
		wantStatus int
		wantBody   string
	}{
		{"database reachable", fakePinger{}, http.StatusOK, `{"database":"ok","status":"ok"}`},
		{"database unreachable", fakePinger{err: errors.New("dial tcp: refused")}, http.StatusServiceUnavailable, `{"database":"unreachable","status":"unavailable"}`},
		{"no database configured", nil, http.StatusServiceUnavailable, `{"database":"not configured","status":"unavailable"}`},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			rec := httptest.NewRecorder()
			req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/readyz", nil)
			NewRouter(testCatalog(t), now, tc.db).ServeHTTP(rec, req)

			if rec.Code != tc.wantStatus {
				t.Errorf("status = %d, want %d", rec.Code, tc.wantStatus)
			}
			if got := rec.Header().Get("Content-Type"); got != "application/json" {
				t.Errorf("Content-Type = %q", got)
			}
			if body := strings.TrimSpace(rec.Body.String()); body != tc.wantBody {
				t.Errorf("body = %s, want %s", body, tc.wantBody)
			}
		})
	}
}

func TestHealthDoesNotPingDatabase(t *testing.T) {
	now := func() time.Time { return time.Date(2026, 12, 12, 9, 0, 0, 0, time.UTC) }
	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/healthz", nil)
	NewRouter(testCatalog(t), now, fakePinger{err: errors.New("down")}).ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d: /healthz must not depend on the database", rec.Code, http.StatusOK)
	}
}

func TestDailyRound(t *testing.T) {
	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/rounds/daily", nil)
	newTestRouter(t).ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d", rec.Code, http.StatusOK)
	}
	if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "*" {
		t.Errorf("Access-Control-Allow-Origin = %q", got)
	}
	if got := rec.Header().Get("Content-Type"); got != "application/json" {
		t.Errorf("Content-Type = %q", got)
	}

	var body struct {
		Date     string `json:"date"`
		Number   int    `json:"number"`
		Timeline struct {
			StartYear int `json:"startYear"`
			EndYear   int `json:"endYear"`
		} `json:"timeline"`
		Photos []struct {
			ID            string `json:"id"`
			ImageURL      string `json:"imageUrl"`
			TakenAt       string `json:"takenAt"`
			DatePrecision string `json:"datePrecision"`
			Title         string `json:"title"`
			Description   string `json:"description"`
			Location      struct {
				Lat  float64 `json:"lat"`
				Lng  float64 `json:"lng"`
				Name string  `json:"name"`
			} `json:"location"`
			Difficulty  string `json:"difficulty"`
			Attribution struct {
				Artist    string `json:"artist"`
				License   string `json:"license"`
				SourceURL string `json:"sourceUrl"`
			} `json:"attribution"`
		} `json:"photos"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatalf("decoding body: %v", err)
	}

	if body.Date != "2027-01-02" || body.Number != 20 {
		t.Errorf("date = %s, number = %d", body.Date, body.Number)
	}
	if body.Timeline.StartYear != 1950 || body.Timeline.EndYear != 2027 {
		t.Errorf("timeline = %+v", body.Timeline)
	}
	if len(body.Photos) != 10 {
		t.Fatalf("got %d photos, want 10", len(body.Photos))
	}
	counts := map[string]int{}
	for _, p := range body.Photos {
		counts[p.Difficulty]++
		if p.ID == "" || p.ImageURL == "" || p.Title == "" || p.Attribution.License == "" || p.Location.Name == "" {
			t.Errorf("photo missing fields: %+v", p)
		}
		if _, err := time.Parse(time.DateOnly, p.TakenAt); err != nil {
			t.Errorf("takenAt %q: %v", p.TakenAt, err)
		}
		if p.DatePrecision != "day" {
			t.Errorf("datePrecision = %q", p.DatePrecision)
		}
	}
	want := map[string]int{"easy": 4, "medium": 2, "tricky": 3, "hard": 1}
	for k, v := range want {
		if counts[k] != v {
			t.Errorf("%s count = %d, want %d", k, counts[k], v)
		}
	}
	if body.Photos[0].Difficulty != "easy" || body.Photos[9].Difficulty != "hard" {
		t.Errorf("not ordered easy to hard")
	}
}

func TestDailyRoundRejectsPost(t *testing.T) {
	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodPost, "/rounds/daily", nil)
	newTestRouter(t).ServeHTTP(rec, req)
	if rec.Code != http.StatusMethodNotAllowed {
		t.Fatalf("status = %d, want 405", rec.Code)
	}
}

// TestDailyRoundGolden pins the exact response bytes, so a change to the rounds package's
// file format cannot silently change the public API.
func TestDailyRoundGolden(t *testing.T) {
	rec := httptest.NewRecorder()
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/rounds/daily", nil)
	newTestRouter(t).ServeHTTP(rec, req)

	if *update {
		if err := os.WriteFile("testdata/daily.golden.json", rec.Body.Bytes(), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	want, err := os.ReadFile("testdata/daily.golden.json")
	if err != nil {
		t.Fatal(err)
	}
	if got := rec.Body.String(); got != string(want) {
		t.Errorf("response changed:\n got: %s\nwant: %s", got, want)
	}
}
