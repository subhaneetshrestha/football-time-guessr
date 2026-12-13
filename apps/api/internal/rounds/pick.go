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

// RoundPhoto is a photo drawn for a round, with the band it came from.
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

// Pick returns round n. It is a pure function of the catalog and n.
//
// Each band is dealt in cycles. A cycle shuffles the band and hands out consecutive
// slices of k photos, one per round, so no photo repeats within a cycle. A band of S
// photos gives S/k rounds per cycle; the S mod k photos left over are dropped, so a
// round never straddles two shuffles.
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

// floorDivMod divides rounding toward negative infinity, so the remainder is never negative.
func floorDivMod(a, b int) (q, r int) {
	q, r = a/b, a%b
	if r < 0 {
		q, r = q-1, r+b
	}
	return q, r
}

// rawPerm is the shuffle of band i for a cycle, before any boundary adjustment.
func rawPerm(band, size, cycle int) []int {
	return rand.New(rand.NewPCG(uint64(band), uint64(cycle))).Perm(size)
}

// bandPerm returns the order band i is dealt in during cycle, for k photos per round.
//
// To keep the last round of one cycle and the first round of the next apart, the photos
// of the previous cycle's last round move to the end of this cycle's shuffle. That must
// be the last round as actually played, not as first shuffled: the move changes which
// photos sit in the last slot, and when the leftover size mod k is not zero it changes
// them for every cycle after the first. So the cycles are replayed from cycle 0 in order.
// Cycles before 0 are never adjusted, because no round precedes them in the archive.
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
