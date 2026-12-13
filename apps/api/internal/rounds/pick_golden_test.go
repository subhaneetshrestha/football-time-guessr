package rounds

import (
	"fmt"
	"strings"
	"testing"
)

// TestPickGolden pins the exact rounds the embedded catalog gives for fixed round numbers, so a
// refactor of banding or ranking cannot change which photos players get. Regenerate the
// expectations only when catalog.json or the picking rules change on purpose.
//
// These expectations were regenerated on purpose: the picking rule changed from a PCG
// draw seeded by date to no-repeat cycles per band, keyed by round number.
func TestPickGolden(t *testing.T) {
	c, err := Embedded()
	if err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		n         Number
		startYear int
		want      string
	}{
		{1, 1872, "Q2245355:easy Q137545417:easy Q115699062:easy Q2787403:easy Q115906367:medium Q469126:medium Q115780739:tricky Q115865557:tricky Q136527672:tricky Q131608105:hard"},
		{2, 1872, "Q109115502:easy Q13424657:easy Q18822110:easy Q123753382:easy Q30512332:medium Q115780611:medium Q55602430:tricky Q115699053:tricky Q20036080:tricky Q115865516:hard"},
		{53, 1872, "Q4493723:easy Q24201786:easy Q4612261:easy Q115495646:easy Q115495723:medium Q14518269:medium Q128210162:tricky Q24201934:tricky Q123752245:tricky Q115907210:hard"},
		{54, 1872, "Q137545497:easy Q18822110:easy Q123739963:easy Q18640421:easy Q134986535:medium Q115699025:medium Q65120849:tricky Q115495396:tricky Q135115619:tricky Q115869139:hard"},
		{400, 1872, "Q137545386:easy Q115495167:easy Q13424657:easy Q55620455:easy Q34133922:medium Q28231251:medium Q137545434:tricky Q100501421:tricky Q115905959:tricky Q115934540:hard"},
	}
	for _, tc := range tests {
		t.Run(fmt.Sprint(tc.n), func(t *testing.T) {
			r := Pick(c, tc.n)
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
