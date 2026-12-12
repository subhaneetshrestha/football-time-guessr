package rounds

import (
	_ "embed"
	"math/rand/v2"
	"strconv"
	"time"
)

// RoundSize is the number of photos in a daily round.
const RoundSize = 10

// Difficulty ranks a photo by how popular it is: easy is the most viewed quarter.
type Difficulty string

const (
	Easy   Difficulty = "easy"
	Medium Difficulty = "medium"
	Tricky Difficulty = "tricky"
	Hard   Difficulty = "hard"
)

// difficulties lists the popularity bands from most to least popular and how many
// photos a round draws from each.
var difficulties = [4]struct {
	level Difficulty
	count int
}{{Easy, 4}, {Medium, 2}, {Tricky, 3}, {Hard, 1}}

//go:embed catalog.json
var embeddedCatalog []byte

// Embedded parses the catalog compiled into the binary.
func Embedded() (Catalog, error) { return ParseCatalog(embeddedCatalog) }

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
	seed, _ := strconv.ParseUint(day.Format("20060102"), 10, 64) // always digits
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
