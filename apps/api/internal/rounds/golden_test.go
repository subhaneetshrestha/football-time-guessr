package rounds

import (
	"fmt"
	"strings"
	"testing"
	"time"
)

// TestDailyGolden pins the exact rounds the embedded catalog gives for fixed dates, so a
// refactor of banding or ranking cannot change which photos players get. Regenerate the
// expectations only when catalog.json or the picking rules change on purpose.
func TestDailyGolden(t *testing.T) {
	c, err := Embedded()
	if err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		day       time.Time
		startYear int
		want      string
	}{
		{time.Date(2026, 12, 12, 0, 0, 0, 0, time.UTC), 1872, "Q19968898:easy Q62398032:easy Q55064790:easy Q55659738:easy Q123597088:medium Q61944659:medium Q115936711:tricky Q31189417:tricky Q17006467:tricky Q115869110:hard"},
		{time.Date(2024, 2, 29, 0, 0, 0, 0, time.UTC), 1872, "Q123734343:easy Q2610314:easy Q115936327:easy Q115495514:easy Q115936606:medium Q115495710:medium Q137545420:tricky Q30590699:tricky Q115495794:tricky Q115495836:hard"},
		{time.Date(2027, 1, 1, 0, 0, 0, 0, time.UTC), 1872, "Q28325548:easy Q126367306:easy Q2459340:easy Q115699783:easy Q2933634:medium Q123747462:medium Q115495161:tricky Q128796731:tricky Q138338191:tricky Q115495827:hard"},
		{time.Date(2030, 7, 15, 0, 0, 0, 0, time.UTC), 1872, "Q115646990:easy Q19947985:easy Q115647026:easy Q54986148:easy Q115475686:medium Q55058039:medium Q123734353:tricky Q104212088:tricky Q136527672:tricky Q62618593:hard"},
	}
	for _, tc := range tests {
		t.Run(tc.day.Format(time.DateOnly), func(t *testing.T) {
			r := Daily(c, tc.day)
			var got []string
			for _, p := range r.Photos {
				got = append(got, fmt.Sprintf("%s:%s", p.ID, p.Difficulty))
			}
			if g := strings.Join(got, " "); g != tc.want {
				t.Errorf("round = %s\nwant    %s", g, tc.want)
			}
			if r.Timeline.StartYear != tc.startYear {
				t.Errorf("start year = %d, want %d", r.Timeline.StartYear, tc.startYear)
			}
		})
	}
}
