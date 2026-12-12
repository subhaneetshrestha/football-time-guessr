package main

import "testing"

func TestParseWKTPoint(t *testing.T) {
	tests := []struct {
		name     string
		in       string
		lat, lng float64
		wantErr  bool
	}{
		{"lng comes first", "Point(36.261703 49.980858)", 49.980858, 36.261703, false},
		{"negatives", "Point(-0.1278 51.5074)", 51.5074, -0.1278, false},
		{"spaces", " Point( 2.35  48.85 ) ", 48.85, 2.35, false},
		{"not a point", "LineString(1 2, 3 4)", 0, 0, true},
		{"latitude out of range", "Point(10 95)", 0, 0, true},
		{"empty", "", 0, 0, true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			lat, lng, err := parseWKTPoint(tc.in)
			if (err != nil) != tc.wantErr {
				t.Fatalf("err = %v, wantErr %v", err, tc.wantErr)
			}
			if lat != tc.lat || lng != tc.lng {
				t.Errorf("got (%v, %v), want (%v, %v)", lat, lng, tc.lat, tc.lng)
			}
		})
	}
}

func TestStripHTML(t *testing.T) {
	tests := []struct{ name, in, want string }{
		{"plain", "Ailura", "Ailura"},
		{"link", `<a href="//commons.wikimedia.org/wiki/User:Ailura" title="User:Ailura">Ailura</a>`, "Ailura"},
		{"entities", "Tom &amp; Jerry&#039;s", "Tom & Jerry's"},
		{"nested and whitespace", "<div class=\"description\">\n  <span>A  match</span>\n at <b>X</b></div>", "A match at X"},
		{"empty", "", ""},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := stripHTML(tc.in); got != tc.want {
				t.Errorf("got %q, want %q", got, tc.want)
			}
		})
	}
}

func TestYearMismatch(t *testing.T) {
	tests := []struct {
		name  string
		in    string
		year  int
		isBad bool
	}{
		{"same year", "2012-06-13 15:22:08", 2012, false},
		{"other year", "2005-03-01", 2012, true},
		{"html wrapped", `<time class="dtstart" datetime="1999-05-01">1 May 1999</time>`, 2012, true},
		{"no year", "unknown", 2012, false},
		{"empty", "", 2012, false},
		{"textual same year", "13 June 2012", 2012, false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := yearMismatch(tc.in, tc.year); got != tc.isBad {
				t.Errorf("got %v, want %v", got, tc.isBad)
			}
		})
	}
}

func TestMediaRequestPath(t *testing.T) {
	tests := []struct{ name, in, want string }{
		{"plain", "https://upload.wikimedia.org/wikipedia/commons/9/9e/File_name.jpg",
			"%2Fwikipedia%2Fcommons%2F9%2F9e%2FFile_name.jpg"},
		{"query string dropped", "https://upload.wikimedia.org/wikipedia/commons/9/9e/File_name.jpg?x=1",
			"%2Fwikipedia%2Fcommons%2F9%2F9e%2FFile_name.jpg"},
		{"encoded name is encoded once", "https://upload.wikimedia.org/wikipedia/commons/a/ab/Caf%C3%A9_%28x%29.jpg",
			"%2Fwikipedia%2Fcommons%2Fa%2Fab%2FCaf%C3%A9_%28x%29.jpg"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := mediaRequestPath(tc.in)
			if err != nil {
				t.Fatal(err)
			}
			if got != tc.want {
				t.Errorf("got %s, want %s", got, tc.want)
			}
		})
	}
}

func TestCommonsTitle(t *testing.T) {
	tests := []struct {
		name, in, want string
		wantErr        bool
	}{
		{"filepath url", "http://commons.wikimedia.org/wiki/Special:FilePath/Ukraine_v_Sweden.jpg", "File:Ukraine v Sweden.jpg", false},
		{"percent encoded", "http://commons.wikimedia.org/wiki/Special:FilePath/Caf%C3%A9%20match.jpg", "File:Café match.jpg", false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := commonsTitle(tc.in)
			if (err != nil) != tc.wantErr || got != tc.want {
				t.Errorf("got %q, %v", got, err)
			}
		})
	}
}

func TestIsPhotoFile(t *testing.T) {
	tests := []struct {
		in   string
		want bool
	}{
		{"File:a.jpg", true}, {"File:a.JPEG", true}, {"File:a.png", true}, {"File:a.tif", true},
		{"File:a.svg", false}, {"File:a.webm", false}, {"File:a.pdf", false},
	}
	for _, tc := range tests {
		t.Run(tc.in, func(t *testing.T) {
			if got := isPhotoFile(tc.in); got != tc.want {
				t.Errorf("got %v", got)
			}
		})
	}
}
