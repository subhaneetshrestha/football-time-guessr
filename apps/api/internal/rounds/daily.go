package rounds

import (
	"math/rand/v2"
	"time"
)

// Difficulty ranks a photo by how popular it is: easy is the most viewed quarter.
type Difficulty string

const (
	Easy   Difficulty = "easy"
	Medium Difficulty = "medium"
	Tricky Difficulty = "tricky"
	Hard   Difficulty = "hard"
)

type Timeline struct {
	StartYear int
	EndYear   int
}

type Pick struct {
	Photo
	Difficulty Difficulty
}

type Round struct {
	Date     time.Time
	Timeline Timeline
	Photos   []Pick
}

// Daily returns the round for the UTC date of day. The same date always gives the same round.
func Daily(c Catalog, day time.Time) Round {
	day = day.UTC()
	y, m, dd := day.Date()
	seed := uint64(y*10000 + int(m)*100 + dd)
	rng := rand.New(rand.NewPCG(seed, seed))

	round := Round{
		Date:     time.Date(day.Year(), day.Month(), day.Day(), 0, 0, 0, 0, time.UTC),
		Timeline: Timeline{StartYear: c.earliestYear, EndYear: day.Year()},
	}
	for i, d := range difficulties {
		band := c.bands[i]
		for _, j := range rng.Perm(len(band))[:d.count] {
			round.Photos = append(round.Photos, Pick{Photo: band[j], Difficulty: d.level})
		}
	}
	return round
}
