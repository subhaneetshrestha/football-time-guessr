package httpapi

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strconv"
	"strings"
	"testing"
	"time"

	"football-time-guessr/api/internal/rounds"
)

// routerOn serves the test catalog on the UTC day of round n.
func routerOn(t *testing.T, n rounds.Number) http.Handler {
	t.Helper()
	now := func() time.Time { return n.Day().Add(9 * time.Hour) }
	return NewRouter(testCatalog(t), now, nil)
}

func get(t *testing.T, h http.Handler, path string) *httptest.ResponseRecorder {
	t.Helper()
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, httptest.NewRequestWithContext(t.Context(), http.MethodGet, path, nil))
	return rec
}

func TestArchive(t *testing.T) {
	tests := []struct {
		name  string
		today rounds.Number
		want  string
	}{
		{"before round 1", 0, `{"rounds":[]}`},
		{"day of round 1", 1, `{"rounds":[]}`},
		{"day of round 2", 2, `{"rounds":[{"number":1,"date":"2026-12-14"}]}`},
		{"day of round 4", 4, `{"rounds":[{"number":3,"date":"2026-12-16"},{"number":2,"date":"2026-12-15"},{"number":1,"date":"2026-12-14"}]}`},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			rec := get(t, routerOn(t, tc.today), "/rounds/archive")
			if rec.Code != http.StatusOK {
				t.Fatalf("status = %d", rec.Code)
			}
			if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "*" {
				t.Errorf("Access-Control-Allow-Origin = %q", got)
			}
			if body := strings.TrimSpace(rec.Body.String()); body != tc.want {
				t.Errorf("body = %s\nwant   %s", body, tc.want)
			}
		})
	}
}

func TestArchiveLongListIsNewestFirst(t *testing.T) {
	rec := get(t, routerOn(t, 101), "/rounds/archive")
	var body struct {
		Rounds []struct {
			Number int    `json:"number"`
			Date   string `json:"date"`
		} `json:"rounds"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
		t.Fatal(err)
	}
	if len(body.Rounds) != 100 {
		t.Fatalf("got %d rounds, want 100", len(body.Rounds))
	}
	for i, e := range body.Rounds {
		n := rounds.Number(100 - i)
		if e.Number != int(n) || e.Date != n.Day().Format(time.DateOnly) {
			t.Fatalf("entry %d = %+v, want round %d on %s", i, e, n, n.Day().Format(time.DateOnly))
		}
	}
}

func TestRoundByNumber(t *testing.T) {
	const today = rounds.Number(20)
	h := routerOn(t, today)

	t.Run("matches Pick and the daily body", func(t *testing.T) {
		for _, n := range []rounds.Number{1, 7, 19} {
			rec := get(t, h, "/rounds/"+strconv.Itoa(int(n)))
			if rec.Code != http.StatusOK {
				t.Fatalf("round %d: status = %d", n, rec.Code)
			}
			if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "*" {
				t.Errorf("Access-Control-Allow-Origin = %q", got)
			}
			// The same round served as that day's daily round must give identical bytes.
			daily := get(t, routerOn(t, n), "/rounds/daily")
			if rec.Body.String() != daily.Body.String() {
				t.Errorf("round %d differs from its daily body:\n got: %s\nwant: %s", n, rec.Body, daily.Body)
			}
			var body struct {
				Number int `json:"number"`
				Photos []struct {
					ID string `json:"id"`
				} `json:"photos"`
			}
			if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
				t.Fatal(err)
			}
			want := rounds.Pick(testCatalog(t), n)
			if body.Number != int(n) || len(body.Photos) != len(want.Photos) {
				t.Fatalf("round %d: number %d, %d photos", n, body.Number, len(body.Photos))
			}
			for i, p := range want.Photos {
				if body.Photos[i].ID != p.ID {
					t.Errorf("round %d photo %d = %s, want %s", n, i, body.Photos[i].ID, p.ID)
				}
			}
		}
	})

	errs := []struct {
		name, path string
		status     int
		body       string
	}{
		{"zero", "/rounds/0", http.StatusNotFound, `{"error":"round not found"}`},
		{"negative", "/rounds/-3", http.StatusNotFound, `{"error":"round not found"}`},
		{"today", "/rounds/20", http.StatusNotFound, `{"error":"round not found"}`},
		{"tomorrow", "/rounds/21", http.StatusNotFound, `{"error":"round not found"}`},
		{"far future", "/rounds/99999", http.StatusNotFound, `{"error":"round not found"}`},
		{"not a number", "/rounds/abc", http.StatusBadRequest, `{"error":"invalid round number"}`},
		{"decimal", "/rounds/1.5", http.StatusBadRequest, `{"error":"invalid round number"}`},
		{"overflow", "/rounds/99999999999999999999", http.StatusBadRequest, `{"error":"invalid round number"}`},
	}
	for _, tc := range errs {
		t.Run(tc.name, func(t *testing.T) {
			rec := get(t, h, tc.path)
			if rec.Code != tc.status {
				t.Errorf("status = %d, want %d", rec.Code, tc.status)
			}
			if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "*" {
				t.Errorf("Access-Control-Allow-Origin = %q", got)
			}
			if got := rec.Header().Get("Content-Type"); got != "application/json" {
				t.Errorf("Content-Type = %q", got)
			}
			if body := strings.TrimSpace(rec.Body.String()); body != tc.body {
				t.Errorf("body = %s, want %s", body, tc.body)
			}
		})
	}
}

func TestStaticRoutesBeatRoundNumber(t *testing.T) {
	h := routerOn(t, 3)
	for _, path := range []string{"/rounds/daily", "/rounds/archive"} {
		if rec := get(t, h, path); rec.Code != http.StatusOK {
			t.Errorf("%s: status = %d", path, rec.Code)
		}
	}
}
