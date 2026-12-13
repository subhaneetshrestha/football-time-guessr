// Package rounds models the photo catalog and picks the daily round from it.
package rounds

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"slices"
	"strings"
	"time"
)

// DatePrecision says how much of TakenAt is known.
type DatePrecision string

const (
	PrecisionDay   DatePrecision = "day"
	PrecisionMonth DatePrecision = "month"
	PrecisionYear  DatePrecision = "year"
)

// UnmarshalText rejects unknown precisions so a bad catalog fails at startup.
func (p *DatePrecision) UnmarshalText(b []byte) error {
	switch v := DatePrecision(b); v {
	case PrecisionDay, PrecisionMonth, PrecisionYear:
		*p = v
		return nil
	}
	return fmt.Errorf("unknown date precision %q", b)
}

type Location struct {
	Lat  float64 `json:"lat"`
	Lng  float64 `json:"lng"`
	Name string  `json:"name"`
}

type Attribution struct {
	Artist    string `json:"artist"`
	License   string `json:"license"`
	SourceURL string `json:"sourceUrl"`
}

// Photo is one catalog entry. Popularity is derived at pick time, not stored.
type Photo struct {
	ID            string        `json:"id"`
	Title         string        `json:"title"`
	Description   string        `json:"description"`
	ImageURL      string        `json:"imageUrl"`
	TakenAt       time.Time     `json:"takenAt"`
	DatePrecision DatePrecision `json:"datePrecision"`
	Location      Location      `json:"location"`
	Attribution   Attribution   `json:"attribution"`
	Views         int64         `json:"views"`
	UploadedAt    time.Time     `json:"uploadedAt"`
}

// CatalogFile is the shape of catalog.json.
type CatalogFile struct {
	// ViewsUntil is the exclusive end of the window that Photo.Views counts.
	ViewsUntil time.Time `json:"viewsUntil"`
	Photos     []Photo   `json:"photos"`
}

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

// Catalog is a validated set of photos, split into popularity bands.
type Catalog struct {
	bands        [len(difficulties)][]Photo // bands[i] holds difficulties[i], most popular first
	earliestYear int
	byID         map[string]Photo
}

// Photo returns the catalog photo with the given ID.
func (c Catalog) Photo(id string) (Photo, bool) {
	p, ok := c.byID[id]
	return p, ok
}

// ViewsDataStart is when Wikimedia media-request data starts. Views before it were
// never counted, so a photo is not credited with years it could not have been counted.
func ViewsDataStart() time.Time { return time.Date(2015, 1, 1, 0, 0, 0, 0, time.UTC) }

// minVisibleYears keeps a just-uploaded photo from getting an enormous score.
const minVisibleYears = 1.0 / 12

// popularity is views per year the photo has been visible, counted from the later of
// its upload and the start of view data to viewsUntil, when the counts were taken.
func popularity(p Photo, viewsUntil time.Time) float64 {
	since := p.UploadedAt
	if start := ViewsDataStart(); since.Before(start) {
		since = start
	}
	years := max(minVisibleYears, viewsUntil.Sub(since).Hours()/24/365.25)
	return float64(p.Views) / years
}

// rank returns photos ordered from most to least popular, ties broken by ID.
func rank(photos []Photo, viewsUntil time.Time) []Photo {
	ranked := slices.Clone(photos)
	slices.SortFunc(ranked, func(a, b Photo) int {
		pa, pb := popularity(a, viewsUntil), popularity(b, viewsUntil)
		switch {
		case pa > pb:
			return -1
		case pa < pb:
			return 1
		}
		return strings.Compare(a.ID, b.ID)
	})
	return ranked
}

// NewCatalog validates f, ranks its photos and splits them into equal-size popularity
// bands. The view window must end after view data starts, and every band must hold
// enough photos for a round.
func NewCatalog(f CatalogFile) (Catalog, error) {
	if !f.ViewsUntil.After(ViewsDataStart()) {
		return Catalog{}, fmt.Errorf("views end %s is not after view data starts", f.ViewsUntil.Format(time.DateOnly))
	}
	ranked := rank(f.Photos, f.ViewsUntil)
	c := Catalog{byID: make(map[string]Photo, len(ranked))}
	n := len(ranked)
	for i, d := range difficulties {
		c.bands[i] = ranked[i*n/len(difficulties) : (i+1)*n/len(difficulties)]
		if size := len(c.bands[i]); size < d.count {
			return Catalog{}, fmt.Errorf("%s band has %d photos, need %d", d.level, size, d.count)
		}
	}
	c.earliestYear = ranked[0].TakenAt.Year()
	for _, p := range ranked {
		c.byID[p.ID] = p
		c.earliestYear = min(c.earliestYear, p.TakenAt.Year())
	}
	return c, nil
}

// ParseCatalog decodes catalog.json and validates it.
func ParseCatalog(data []byte) (Catalog, error) {
	var f CatalogFile
	if err := json.Unmarshal(data, &f); err != nil {
		return Catalog{}, fmt.Errorf("decoding catalog: %w", err)
	}
	c, err := NewCatalog(f)
	if err != nil {
		return Catalog{}, fmt.Errorf("invalid catalog: %w", err)
	}
	return c, nil
}
