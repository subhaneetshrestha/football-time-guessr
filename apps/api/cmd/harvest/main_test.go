package main

import (
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strings"
	"testing"
	"time"
)

// A match with several venues or dates comes back as several rows with the same ID and
// image. Every input order must sort to one order, so the harvester keeps the same row.
func TestCompareMatchesIsTotal(t *testing.T) {
	day := time.Date(1954, 7, 4, 0, 0, 0, 0, time.UTC)
	base := match{id: "Q1", imageURL: "https://example.org/a.jpg", date: day, precision: 11, venueName: "Wankdorf", lat: 46.96, lng: 7.46}
	rows := []match{base, base, base, base}
	rows[1].date = day.AddDate(0, 0, 1)
	rows[2].venueName = "Bern"
	rows[3].lat = 46.95

	var want []match
	for _, perm := range [][]int{{0, 1, 2, 3}, {3, 2, 1, 0}, {1, 3, 0, 2}, {2, 0, 3, 1}} {
		in := make([]match, len(rows))
		for i, j := range perm {
			in[i] = rows[j]
		}
		slices.SortFunc(in, compareMatches)
		if want == nil {
			want = in
			continue
		}
		if !slices.Equal(in, want) {
			t.Errorf("order %v sorts to %v, want %v", perm, in, want)
		}
	}
}

// The catalog's viewsUntil and the views query must name the same date, the first of
// the harvest's UTC month.
func TestViewsWindow(t *testing.T) {
	nepal := time.FixedZone("+0545", 5*3600+45*60)
	tests := []struct {
		name    string
		now     time.Time
		until   time.Time
		urlTail string
	}{
		{"mid month", time.Date(2026, 12, 12, 21, 41, 0, 0, nepal), time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), "p/monthly/2015010100/2026120100"},
		{"local new year is still December in UTC", time.Date(2027, 1, 1, 2, 0, 0, 0, nepal), time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), "p/monthly/2015010100/2026120100"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			until := viewsUntil(tc.now)
			if !until.Equal(tc.until) {
				t.Errorf("viewsUntil = %s, want %s", until, tc.until)
			}
			if got := viewsURL("p", until); !strings.HasSuffix(got, tc.urlTail) {
				t.Errorf("viewsURL = %s, want suffix %s", got, tc.urlTail)
			}
		})
	}
}

func TestRetryable(t *testing.T) {
	cause := errors.New("connection reset")
	tests := []struct {
		name string
		err  error
		want bool
	}{
		{"transport failure", transientError{cause}, true},
		{"wrapped transport failure", fmt.Errorf("x: %w", transientError{cause}), true},
		{"throttled", statusError{http.StatusTooManyRequests}, true},
		{"server error", statusError{http.StatusBadGateway}, true},
		{"client error", statusError{http.StatusForbidden}, false},
		{"not found", errNotFound, false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := retryable(tc.err); got != tc.want {
				t.Errorf("retryable = %v, want %v", got, tc.want)
			}
		})
	}
	if err := error(transientError{cause}); !errors.Is(err, cause) {
		t.Error("transientError does not unwrap to its cause")
	}
}

func TestParseMatchesCountsSkippedRows(t *testing.T) {
	body := `{"results":{"bindings":[
	  {"m":{"value":"http://www.wikidata.org/entity/Q1"},"d":{"value":"1954-07-04T00:00:00Z"},"prec":{"value":"11"},"c":{"value":"Point(7.46 46.96)"}},
	  {"m":{"value":"http://www.wikidata.org/entity/Q2"},"d":{"value":"not a date"},"prec":{"value":"11"},"c":{"value":"Point(7.46 46.96)"}}
	]}}`
	got, skipped, err := parseMatches([]byte(body))
	if err != nil {
		t.Fatal(err)
	}
	if len(got) != 1 || skipped != 1 {
		t.Errorf("got %d matches and %d skipped, want 1 and 1", len(got), skipped)
	}
}
