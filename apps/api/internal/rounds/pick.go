package rounds

import (
	"math/rand/v2"
	"slices"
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

type RoundPhoto struct {
	Photo
	Difficulty Difficulty
}

type Round struct {
	Number   Number
	Date     time.Time
	Timeline Timeline
	Photos   []RoundPhoto
}

func Pick(c Catalog, n Number) Round {
	day := n.Day()
	round := Round{
		Number:   n,
		Date:     day,
		Timeline: Timeline{StartYear: c.earliestYear, EndYear: day.Year()},
	}
	for i, d := range difficulties {
		band := c.bands[i]
		perLen := len(band) / d.count
		cycle, slot := floorDivMod(int(n)-1, perLen)
		perm := bandPerm(i, len(band), d.count, cycle)
		for _, j := range perm[slot*d.count : (slot+1)*d.count] {
			round.Photos = append(round.Photos, RoundPhoto{Photo: band[j], Difficulty: d.level})
		}
	}
	return round
}

func floorDivMod(a, b int) (q, r int) {
	q, r = a/b, a%b
	if r < 0 {
		q, r = q-1, r+b
	}
	return q, r
}

func rawPerm(band, size, cycle int) []int {
	return rand.New(rand.NewPCG(uint64(band), uint64(cycle))).Perm(size)
}

func bandPerm(band, size, k, cycle int) []int {
	perLen := size / k
	perm := rawPerm(band, size, min(cycle, 0))
	for c := 1; c <= cycle; c++ {
		last := perm[(perLen-1)*k : perLen*k]
		var rest, moved []int
		for _, p := range rawPerm(band, size, c) {
			if slices.Contains(last, p) {
				moved = append(moved, p)
			} else {
				rest = append(rest, p)
			}
		}
		perm = append(rest, moved...)
	}
	return perm
}
