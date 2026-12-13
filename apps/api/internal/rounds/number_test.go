package rounds

import (
	"testing"
	"time"
)

func TestNumberOn(t *testing.T) {
	west := time.FixedZone("west", -10*3600)
	tests := []struct {
		name string
		t    time.Time
		want Number
	}{
		{"first day, midnight", FirstDay(), 1},
		{"first day, last second", FirstDay().Add(24*time.Hour - time.Second), 1},
		{"second day", FirstDay().AddDate(0, 0, 1), 2},
		{"two years later, across a leap day", time.Date(2028, 12, 14, 0, 0, 0, 0, time.UTC), 1 + 365 + 366},
		{"day before first", FirstDay().AddDate(0, 0, -1), 0},
		{"last second before first", FirstDay().Add(-time.Second), 0},
		{"two days before first", FirstDay().AddDate(0, 0, -2), -1},
		{"far before first", time.Date(2016, 12, 14, 0, 0, 0, 0, time.UTC), 1 - 3652},
		{"zone behind UTC, late in the UTC day", time.Date(2026, 12, 14, 23, 0, 0, 0, time.UTC).In(west), 1},
		{"zone behind UTC, local date is the day before", time.Date(2026, 12, 14, 1, 0, 0, 0, time.UTC).In(west), 1},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := NumberOn(tc.t); got != tc.want {
				t.Errorf("NumberOn(%s) = %d, want %d", tc.t, got, tc.want)
			}
		})
	}
}

func TestNumberDayRoundTrip(t *testing.T) {
	if got := Number(1).Day(); !got.Equal(FirstDay()) {
		t.Errorf("Number(1).Day() = %s, want %s", got, FirstDay())
	}
	offsets := []time.Duration{0, time.Second, 12 * time.Hour, 24*time.Hour - time.Nanosecond}
	for n := Number(-800); n <= 800; n++ {
		day := n.Day()
		if y, m, d := day.Date(); !day.Equal(time.Date(y, m, d, 0, 0, 0, 0, time.UTC)) {
			t.Fatalf("Number(%d).Day() = %s, not UTC midnight", n, day)
		}
		for _, off := range offsets {
			if got := NumberOn(day.Add(off)); got != n {
				t.Fatalf("NumberOn(Number(%d).Day() + %s) = %d", n, off, got)
			}
		}
	}
}

func TestFirstDayIsPinned(t *testing.T) {
	want := time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC)
	if got := FirstDay(); !got.Equal(want) {
		t.Fatalf("FirstDay() = %s, want %s: moving it renumbers every archived round", got, want)
	}
}
