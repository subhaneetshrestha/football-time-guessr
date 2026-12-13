package rounds

import "time"

func FirstDay() time.Time { return time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC) }

type Number int

func NumberOn(t time.Time) Number {
	y, m, d := t.UTC().Date()
	midnight := time.Date(y, m, d, 0, 0, 0, 0, time.UTC)
	return Number(midnight.Sub(FirstDay())/(24*time.Hour)) + 1
}

func (n Number) Day() time.Time { return FirstDay().AddDate(0, 0, int(n)-1) }
