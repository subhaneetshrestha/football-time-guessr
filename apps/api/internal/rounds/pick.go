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
	StartYear int `json:"startYear"`
	EndYear   int `json:"endYear"`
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
		cycleLen := len(band) / d.count
		cycle, slot := floorDivMod(int(n)-1, cycleLen)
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
	if cycle <= 0 {
		return rawPerm(band, size, cycle)
	}
	cycleLen := size / k
	perm := rawPerm(band, size, 0)
	for c := 1; c <= cycle; c++ {
		lastRound := perm[(cycleLen-1)*k : cycleLen*k]
		perm = moveToEnd(rawPerm(band, size, c), lastRound)
	}
	return perm
}

func moveToEnd(perm, photos []int) []int {
	var rest, moved []int
	for _, p := range perm {
		if slices.Contains(photos, p) {
			moved = append(moved, p)
		} else {
			rest = append(rest, p)
		}
	}
	return append(rest, moved...)
}
