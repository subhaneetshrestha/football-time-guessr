package main

import (
	"maps"
	"slices"
	"testing"
	"time"
)

func testMatch(id, image string) match {
	return match{
		id: id, title: "Match " + id, imageURL: image, venueName: "Stadium",
		date: time.Date(2012, 6, 13, 0, 0, 0, 0, time.UTC), precision: 11,
	}
}

func TestDedupe(t *testing.T) {
	noLabel := testMatch("Q5", "https://c.org/Special:FilePath/e.jpg")
	noLabel.title = ""
	noVenue := testMatch("Q6", "https://c.org/Special:FilePath/f.jpg")
	noVenue.venueName = ""
	rows := []match{
		testMatch("Q1", "https://c.org/Special:FilePath/a_b.jpg"),
		testMatch("Q1", "https://c.org/Special:FilePath/c.jpg"),     // second image for Q1
		testMatch("Q2", "https://c.org/Special:FilePath/a%20b.jpg"), // same file as Q1
		testMatch("Q3", "https://c.org/Special:FilePath/d.gif"),
		testMatch("Q4", "https://c.org/Special:FilePath/g.JPG"),
		noLabel,
		noVenue,
	}
	drops := dropped{}
	got := dedupe(rows, drops)

	var ids []string
	for _, c := range got {
		ids = append(ids, c.m.id)
	}
	if want := []string{"Q1", "Q4"}; !slices.Equal(ids, want) {
		t.Errorf("kept %v, want %v", ids, want)
	}
	if got[0].title != "File:a b.jpg" {
		t.Errorf("title = %q", got[0].title)
	}
	want := dropped{
		"second image for the same match": 1, "duplicate image file": 1, "not a jpg/png/tif image": 1,
		"no English match label": 1, "no English venue label": 1,
	}
	if !maps.Equal(drops, want) {
		t.Errorf("drops = %v, want %v", drops, want)
	}
}

func TestAttachInfo(t *testing.T) {
	good := fileInfo{license: "CC0", originalURL: "https://u.org/wikipedia/commons/a/a1/F.jpg", dateTimeOriginal: "2012-06-13"}
	unlicensed := good
	unlicensed.license = ""
	otherYear := good
	otherYear.dateTimeOriginal = "1999"
	badURL := good
	badURL.originalURL = "https://u.org"
	infos := map[string]fileInfo{
		"File:good.jpg": good, "File:unlicensed.jpg": unlicensed, "File:year.jpg": otherYear, "File:url.jpg": badURL,
	}
	cands := []candidate{
		{m: testMatch("Q1", ""), title: "File:good.jpg"},
		{m: testMatch("Q2", ""), title: "File:missing.jpg"},
		{m: testMatch("Q3", ""), title: "File:unlicensed.jpg"},
		{m: testMatch("Q4", ""), title: "File:year.jpg"},
		{m: testMatch("Q5", ""), title: "File:url.jpg"},
	}
	drops := dropped{}
	got := attachInfo(cands, infos, drops)

	if len(got) != 1 || got[0].m.id != "Q1" {
		t.Fatalf("kept %+v, want only Q1", got)
	}
	if got[0].info.license != "CC0" || got[0].path != "%2Fwikipedia%2Fcommons%2Fa%2Fa1%2FF.jpg" {
		t.Errorf("candidate = %+v", got[0])
	}
	want := dropped{
		"not found on Commons": 1, "no licence on Commons": 1, "file date is another year": 1, "no usable upload URL": 1,
	}
	if !maps.Equal(drops, want) {
		t.Errorf("drops = %v, want %v", drops, want)
	}
}

func TestToPhotos(t *testing.T) {
	late, early := testMatch("Q1", ""), testMatch("Q2", "")
	early.date = early.date.AddDate(-1, 0, 0)
	early.description = "from Wikidata"
	cands := []candidate{
		{m: late, info: fileInfo{description: "from Commons", license: "CC0"}, views: 7},
		{m: early, info: fileInfo{license: "CC0"}, views: 3},
	}
	got := toPhotos(cands)
	if len(got) != 2 || got[0].ID != "Q2" || got[1].ID != "Q1" {
		t.Fatalf("order = %+v, want Q2 then Q1", got)
	}
	if got[0].Description != "from Wikidata" || got[1].Description != "from Commons" {
		t.Errorf("descriptions = %q, %q", got[0].Description, got[1].Description)
	}
	if got[0].Views != 3 || got[1].Views != 7 {
		t.Errorf("views = %d, %d", got[0].Views, got[1].Views)
	}
}
