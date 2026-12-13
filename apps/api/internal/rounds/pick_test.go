package rounds

import (
	"encoding/json"
	"fmt"
	"slices"
	"strings"
	"testing"
	"time"
)

// testCatalog has 40 photos; views fall with the index and all share one age, so the bands are predictable.
func testCatalog(t *testing.T) Catalog {
	t.Helper()
	photos := make([]Photo, 40)
	for i := range photos {
		photos[i] = Photo{
			ID:            fmt.Sprintf("Q%03d", i),
			ImageURL:      fmt.Sprintf("https://upload.example.test/thumb/Q%03d.jpg?utm_source=test", i),
			TakenAt:       time.Date(2000, 1, 1, 0, 0, 0, 0, time.UTC),
			UploadedAt:    time.Date(2016, 1, 1, 0, 0, 0, 0, time.UTC),
			DatePrecision: PrecisionDay,
			Views:         int64(1_000_000 - i*20_000),
		}
	}
	photos[39].TakenAt = time.Date(1872, 3, 4, 0, 0, 0, 0, time.UTC)
	photos[39].Views = 1
	c, err := NewCatalog(CatalogFile{ViewsUntil: testViewsUntil, Photos: photos})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

var testViewsUntil = time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)

func ids(r Round) []string {
	out := make([]string, len(r.Photos))
	for i, p := range r.Photos {
		out[i] = p.ID
	}
	return out
}

func TestPickShape(t *testing.T) {
	c := testCatalog(t)
	r := Pick(c, 20)

	if len(r.Photos) != 4+2+3+1 {
		t.Fatalf("got %d photos, want %d", len(r.Photos), 4+2+3+1)
	}
	want := []Difficulty{Easy, Easy, Easy, Easy, Medium, Medium, Tricky, Tricky, Tricky, Hard}
	for i, p := range r.Photos {
		if p.Difficulty != want[i] {
			t.Errorf("photo %d difficulty = %s, want %s", i, p.Difficulty, want[i])
		}
	}
	if r.Number != 20 {
		t.Errorf("number = %d", r.Number)
	}
	if got := r.Date.Format("2006-01-02"); got != "2027-01-02" {
		t.Errorf("date = %s", got)
	}
	if r.Timeline != (Timeline{StartYear: 1872, EndYear: 2027}) {
		t.Errorf("timeline = %+v", r.Timeline)
	}
	seen := map[string]bool{}
	for _, p := range r.Photos {
		if seen[p.ID] {
			t.Errorf("duplicate photo %s", p.ID)
		}
		seen[p.ID] = true
	}
}

func TestPickEasyIsMostPopular(t *testing.T) {
	c := testCatalog(t)
	r := Pick(c, 5)
	var easyMin, hardMax int64 = 1 << 62, 0
	for _, p := range r.Photos {
		switch p.Difficulty {
		case Easy:
			easyMin = min(easyMin, p.Views)
		case Hard:
			hardMax = max(hardMax, p.Views)
		}
	}
	if easyMin <= hardMax {
		t.Errorf("easy photo with %d views is not more popular than hard photo with %d", easyMin, hardMax)
	}
}

func TestPickDeterminism(t *testing.T) {
	c := testCatalog(t)
	at := func(day, hour int) time.Time { return time.Date(2027, 1, day, hour, 0, 0, 0, time.UTC) }
	tests := []struct {
		name  string
		a, b  time.Time
		equal bool
	}{
		{"same instant", at(12, 0), at(12, 0), true},
		{"same UTC day, different time", at(12, 0), at(12, 23), true},
		{"next day", at(12, 0), at(13, 0), false},
		{"next month", at(12, 0), time.Date(2027, 2, 12, 0, 0, 0, 0, time.UTC), false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := slices.Equal(ids(Pick(c, NumberOn(tc.a))), ids(Pick(c, NumberOn(tc.b))))
			if got != tc.equal {
				t.Errorf("rounds equal = %v, want %v", got, tc.equal)
			}
		})
	}
}

func TestNewCatalogRejectsSmall(t *testing.T) {
	tests := []struct {
		name   string
		photos int
	}{
		{"empty", 0},
		{"fewer than a round", 9},
		{"a band too small for its draw", 10},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if _, err := NewCatalog(CatalogFile{ViewsUntil: testViewsUntil, Photos: make([]Photo, tc.photos)}); err == nil {
				t.Error("want error")
			}
		})
	}
}

// photosJSON is a JSON array of n photos with valid precisions.
func photosJSON(t *testing.T, n int) string {
	t.Helper()
	photos := make([]Photo, n)
	for i := range photos {
		photos[i] = Photo{ID: fmt.Sprintf("Q%03d", i), DatePrecision: PrecisionDay}
	}
	b, err := json.Marshal(photos)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestParseCatalog(t *testing.T) {
	photos := photosJSON(t, 40)
	tests := []struct {
		name    string
		data    string
		wantErr bool
	}{
		{"valid", `{"viewsUntil":"2026-12-01T00:00:00Z","photos":` + photos + `}`, false},
		{"bad JSON", `not json`, true},
		{"top-level array without a views date", photos, true},
		{"missing views date", `{"photos":` + photos + `}`, true},
		{"views date before view data starts", `{"viewsUntil":"2014-12-01T00:00:00Z","photos":` + photos + `}`, true},
		{"unknown precision", `{"viewsUntil":"2026-12-01T00:00:00Z","photos":` + strings.Replace(photos, `"day"`, `"decade"`, 1) + `}`, true},
		{"too few photos", `{"viewsUntil":"2026-12-01T00:00:00Z","photos":` + photosJSON(t, 9) + `}`, true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			_, err := ParseCatalog([]byte(tc.data))
			if (err != nil) != tc.wantErr {
				t.Fatalf("err = %v, want error %v", err, tc.wantErr)
			}
		})
	}
}

func TestEmbeddedCatalogParses(t *testing.T) {
	if _, err := Embedded(); err != nil {
		t.Fatal(err)
	}
}

// A photo is judged by views per visible year, not by when it was taken: a 1902 photo
// and a 2019 photo with the same rate must rank together.
func TestPickIgnoresTakenAtForPopularity(t *testing.T) {
	day := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	upload2015 := time.Date(2015, 1, 1, 0, 0, 0, 0, time.UTC)
	upload2019 := time.Date(2019, 1, 1, 0, 0, 0, 0, time.UTC)

	// 40 photos with strictly falling rates; the old and new photo sit at the same rate
	// (ID Q020 and Q021 are adjacent in rank, so they land in the same band).
	photos := make([]Photo, 40)
	for i := range photos {
		photos[i] = Photo{
			ID: fmt.Sprintf("Q%03d", i), TakenAt: time.Date(2000, 1, 1, 0, 0, 0, 0, time.UTC),
			UploadedAt: upload2015, Views: int64(11 * (1000 - i*10)),
		}
	}
	// Rate 11*(1000-200)/11yr = 800/yr for Q020. Give Q021 a 2019 upload and the same rate over 7 years.
	photos[20].TakenAt = time.Date(1902, 5, 1, 0, 0, 0, 0, time.UTC)
	photos[21].TakenAt = time.Date(2019, 5, 1, 0, 0, 0, 0, time.UTC)
	photos[21].UploadedAt = upload2019
	photos[21].Views = int64(800 * 7)
	c, err := NewCatalog(CatalogFile{ViewsUntil: day, Photos: photos})
	if err != nil {
		t.Fatal(err)
	}

	bandOf := map[string]Difficulty{}
	// Many dates so both photos are drawn at least once.
	for d := range 400 {
		for _, p := range Pick(c, Number(d+1)).Photos {
			bandOf[p.ID] = p.Difficulty
		}
	}
	old, ok1 := bandOf["Q020"]
	recent, ok2 := bandOf["Q021"]
	if !ok1 || !ok2 {
		t.Fatalf("photos never drawn: %v %v", ok1, ok2)
	}
	if old != recent {
		t.Errorf("1902 photo is %s, 2019 photo is %s; want the same band", old, recent)
	}
}

// bandsFrom records the band each photo was drawn in over 400 rounds from round start.
func bandsFrom(c Catalog, start Number) map[string]Difficulty {
	bandOf := map[string]Difficulty{}
	for d := range 400 {
		for _, p := range Pick(c, start+Number(d)).Photos {
			bandOf[p.ID] = p.Difficulty
		}
	}
	return bandOf
}

// View counts are frozen when the catalog is harvested, so a photo's band must not move
// as round numbers pass, however recently it was uploaded.
func TestPickBandsDoNotDriftWithRoundDate(t *testing.T) {
	// Rates fall with the index, and old and recent uploads alternate, so every band
	// holds both and a recent photo sits next to an old one at each band boundary.
	photos := make([]Photo, 40)
	for i := range photos {
		uploaded := time.Date(2016, 1, 1, 0, 0, 0, 0, time.UTC)
		if i%2 == 1 {
			uploaded = time.Date(2026, 6, 1, 0, 0, 0, 0, time.UTC)
		}
		years := testViewsUntil.Sub(uploaded).Hours() / 24 / 365.25
		photos[i] = Photo{
			ID: fmt.Sprintf("Q%03d", i), TakenAt: time.Date(2000, 1, 1, 0, 0, 0, 0, time.UTC),
			UploadedAt: uploaded, Views: int64(float64(1000-i*20) * years),
		}
	}
	c, err := NewCatalog(CatalogFile{ViewsUntil: testViewsUntil, Photos: photos})
	if err != nil {
		t.Fatal(err)
	}

	first := bandsFrom(c, 1)
	later := bandsFrom(c, 1000)
	if len(first) != len(photos) || len(later) != len(photos) {
		t.Fatalf("drew %d and %d of %d photos, want all", len(first), len(later), len(photos))
	}
	for id, band := range first {
		if later[id] != band {
			t.Errorf("%s is %s in the first rounds and %s in later ones", id, band, later[id])
		}
	}
}
