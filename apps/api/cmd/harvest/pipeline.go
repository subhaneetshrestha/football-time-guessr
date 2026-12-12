package main

import (
	"cmp"
	"slices"
	"strings"

	"football-time-guessr/api/internal/rounds"
)

// candidate is a match on its way to becoming a catalog photo. Each stage fills in more
// fields or drops the candidate and records why.
type candidate struct {
	m     match
	title string   // Commons file title, set by dedupe
	info  fileInfo // set by attachInfo
	path  string   // media requests API file path, set by attachInfo
	views int64    // set by fetchViews
}

// dedupe turns sorted SPARQL rows into candidates, keeping the first row for each
// image file and each match, and dropping rows that cannot make a photo.
func dedupe(rows []match, drops dropped) []candidate {
	var out []candidate
	seenImage, seenID := map[string]bool{}, map[string]bool{}
	for _, m := range rows {
		title, err := commonsTitle(m.imageURL)
		switch {
		case err != nil || !isPhotoFile(title):
			drops["not a jpg/png/tif image"]++
		case seenImage[title]:
			drops["duplicate image file"]++
		case seenID[m.id]:
			drops["second image for the same match"]++
		case m.title == "":
			drops["no English match label"]++
		case m.venueName == "":
			drops["no English venue label"]++
		default:
			seenImage[title], seenID[m.id] = true, true
			out = append(out, candidate{m: m, title: title})
		}
	}
	return out
}

func titlesOf(cands []candidate) []string {
	titles := make([]string, 0, len(cands))
	for _, c := range cands {
		titles = append(titles, c.title)
	}
	return titles
}

// attachInfo adds the Commons file info and drops candidates whose file is missing,
// unlicensed, dated in another year or has no usable upload URL.
func attachInfo(cands []candidate, infos map[string]fileInfo, drops dropped) []candidate {
	var out []candidate
	for _, c := range cands {
		info, ok := infos[c.title]
		switch {
		case !ok:
			drops["not found on Commons"]++
			continue
		case info.license == "":
			drops["no licence on Commons"]++
			continue
		case yearMismatch(info.dateTimeOriginal, c.m.date.Year()):
			drops["file date is another year"]++
			continue
		}
		p, err := mediaRequestPath(info.originalURL)
		if err != nil {
			drops["no usable upload URL"]++
			continue
		}
		c.info, c.path = info, p
		out = append(out, c)
	}
	return out
}

// toPhotos builds the catalog photos, ordered by date taken and then ID.
func toPhotos(cands []candidate) []rounds.Photo {
	photos := make([]rounds.Photo, 0, len(cands))
	for _, c := range cands {
		photos = append(photos, rounds.Photo{
			ID:            c.m.id,
			Title:         c.m.title,
			Description:   cmp.Or(c.info.description, c.m.description),
			ImageURL:      c.info.thumbURL,
			TakenAt:       c.m.date.UTC(),
			DatePrecision: precisionOf(c.m.precision),
			Location:      rounds.Location{Lat: c.m.lat, Lng: c.m.lng, Name: c.m.venueName},
			Attribution:   rounds.Attribution{Artist: c.info.artist, License: c.info.license, SourceURL: c.info.sourceURL},
			Views:         c.views,
			UploadedAt:    c.info.uploadedAt,
		})
	}
	slices.SortFunc(photos, func(a, b rounds.Photo) int {
		return cmp.Or(a.TakenAt.Compare(b.TakenAt), strings.Compare(a.ID, b.ID))
	})
	return photos
}
