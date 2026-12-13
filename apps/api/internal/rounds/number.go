package rounds

import "time"

// FirstDay is the UTC day of round #1. It becomes permanent once the first round is frozen.
var FirstDay = time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC)

// Number is a round's place in the archive. Round 1 is played on FirstDay.
type Number int

// NumberOn returns the round number of the UTC date of t. Dates before FirstDay give 0 or
// a negative number.
func NumberOn(t time.Time) Number {
	y, m, d := t.UTC().Date()
	midnight := time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
	// Both times are UTC midnights, so the difference is a whole number of days.
	return Number(midnight.Sub(FirstDay)/(24*time.Hour)) + 1
}

// Day returns UTC midnight of the day round n is played on.
func (n Number) Day() time.Time { return FirstDay.AddDate(0, 0, int(n)-1) }
