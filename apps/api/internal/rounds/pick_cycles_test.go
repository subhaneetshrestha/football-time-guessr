package rounds

import (
	"fmt"
	"testing"
	"time"
)

// sizedCatalog has n photos whose views fall with the index, so the bands are the
// consecutive quarters n*i/4 of the index range.
func sizedCatalog(t *testing.T, n int) Catalog {
	t.Helper()
	photos := make([]Photo, n)
	for i := range photos {
		photos[i] = Photo{
			ID:            fmt.Sprintf("Q%04d", i),
			TakenAt:       time.Date(2000, 1, 1, 0, 0, 0, 0, time.UTC),
			UploadedAt:    time.Date(2016, 1, 1, 0, 0, 0, 0, time.UTC),
			DatePrecision: PrecisionDay,
			Views:         int64(10_000_000 - i*1000),
		}
	}
	c, err := NewCatalog(CatalogFile{ViewsUntil: testViewsUntil, Photos: photos})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

// cycleCatalogs are catalog sizes divisible and not divisible by 4 and by the draw counts.
var cycleSizes = []int{40, 41, 43, 53, 100, 854}

var drawCounts = [4]int{4, 2, 3, 1}

// roundsPerCycle is how many rounds a band of the catalog's size deals before it reshuffles.
func roundsPerCycle(total, band int) int {
	size := (band+1)*total/4 - band*total/4
	return size / drawCounts[band]
}

func TestPickShapeAcrossCatalogs(t *testing.T) {
	counts := map[Difficulty]int{Easy: 4, Medium: 2, Tricky: 3, Hard: 1}
	for _, size := range cycleSizes {
		c := sizedCatalog(t, size)
		for n := Number(-5); n < 200; n++ {
			r := Pick(c, n)
			if len(r.Photos) != 10 {
				t.Fatalf("size %d round %d: %d photos", size, n, len(r.Photos))
			}
			got := map[Difficulty]int{}
			seen := map[string]bool{}
			for _, p := range r.Photos {
				got[p.Difficulty]++
				if seen[p.ID] {
					t.Fatalf("size %d round %d: duplicate %s", size, n, p.ID)
				}
				seen[p.ID] = true
			}
			for d, want := range counts {
				if got[d] != want {
					t.Fatalf("size %d round %d: %d %s photos, want %d", size, n, got[d], d, want)
				}
			}
		}
	}
}

// Within one cycle of a band, no photo may come back.
func TestPickNoRepeatWithinBandCycle(t *testing.T) {
	for _, size := range cycleSizes {
		t.Run(fmt.Sprint(size), func(t *testing.T) {
			c := sizedCatalog(t, size)
			for band := range drawCounts {
				length := roundsPerCycle(size, band)
				k := drawCounts[band]
				for cycle := range 4 {
					seen := map[string]Number{}
					for slot := range length {
						n := Number(cycle*length + slot + 1)
						photos := Pick(c, n).Photos
						start := 0
						for b := range band {
							start += drawCounts[b]
						}
						for _, p := range photos[start : start+k] {
							if prev, dup := seen[p.ID]; dup {
								t.Fatalf("band %d cycle %d: %s in rounds %d and %d", band, cycle, p.ID, prev, n)
							}
							seen[p.ID] = n
						}
					}
				}
			}
		})
	}
}

// No photo may appear on two consecutive days, including across a cycle boundary. The
// span covers at least three cycles of the longest band, and a band reshuffles a
// different number of rounds in, so this exercises boundaries where the played last
// round differs from the freshly shuffled one.
func TestPickNoSharedPhotoBetweenConsecutiveRounds(t *testing.T) {
	for _, size := range cycleSizes {
		t.Run(fmt.Sprint(size), func(t *testing.T) {
			c := sizedCatalog(t, size)
			longest := 0
			for band := range drawCounts {
				longest = max(longest, roundsPerCycle(size, band))
			}
			prev := Pick(c, 1)
			for n := Number(2); n <= Number(5*longest); n++ {
				cur := Pick(c, n)
				in := map[string]bool{}
				for _, p := range prev.Photos {
					in[p.ID] = true
				}
				for _, p := range cur.Photos {
					if in[p.ID] {
						t.Fatalf("rounds %d and %d share %s", n-1, n, p.ID)
					}
				}
				prev = cur
			}
		})
	}
}

// Rounds before round 1 are not served, but Pick must still answer for them.
func TestPickBeforeFirstRound(t *testing.T) {
	c := sizedCatalog(t, 854)
	for _, n := range []Number{0, -1, -53, -1000, -100000} {
		r := Pick(c, n)
		if len(r.Photos) != 10 || r.Number != n || !r.Date.Equal(n.Day()) {
			t.Errorf("Pick(%d) = %d photos, number %d, date %s", n, len(r.Photos), r.Number, r.Date)
		}
	}
}

func TestPickEmbeddedCatalog(t *testing.T) {
	c, err := Embedded()
	if err != nil {
		t.Fatal(err)
	}
	// 854 photos: bands of 213 or 214, so easy cycles every 53 rounds.
	prev := Pick(c, 1)
	for n := Number(2); n <= 3*53+10; n++ {
		cur := Pick(c, n)
		in := map[string]bool{}
		for _, p := range prev.Photos {
			in[p.ID] = true
		}
		for _, p := range cur.Photos {
			if in[p.ID] {
				t.Fatalf("rounds %d and %d share %s", n-1, n, p.ID)
			}
		}
		prev = cur
	}
	seen := map[string]bool{}
	for n := Number(1); n <= 53; n++ {
		for _, p := range Pick(c, n).Photos {
			if p.Difficulty != Easy {
				continue
			}
			if seen[p.ID] {
				t.Fatalf("easy photo %s repeats within the first 53 rounds (round %d)", p.ID, n)
			}
			seen[p.ID] = true
		}
	}
}
