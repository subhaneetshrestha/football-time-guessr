package httpapi

import (
	"net/http"
	"strconv"
	"time"

	"football-time-guessr/api/internal/rounds"
)

type roundResponse struct {
	Date     string           `json:"date"`
	Number   int              `json:"number"`
	Timeline timelineJSON     `json:"timeline"`
	Photos   []roundPhotoJSON `json:"photos"`
}

type timelineJSON struct {
	StartYear int `json:"startYear"`
	EndYear   int `json:"endYear"`
}

type roundPhotoJSON struct {
	ID            string               `json:"id"`
	ImageURL      string               `json:"imageUrl"`
	TakenAt       string               `json:"takenAt"`
	DatePrecision rounds.DatePrecision `json:"datePrecision"`
	Title         string               `json:"title"`
	Description   string               `json:"description"`
	Location      locationJSON         `json:"location"`
	Difficulty    rounds.Difficulty    `json:"difficulty"`
	Attribution   attributionJSON      `json:"attribution"`
}

type locationJSON struct {
	Lat  float64 `json:"lat"`
	Lng  float64 `json:"lng"`
	Name string  `json:"name"`
}

type attributionJSON struct {
	Artist    string `json:"artist"`
	License   string `json:"license"`
	SourceURL string `json:"sourceUrl"`
}

// roundBody maps a round to its response shape. Every endpoint that serves a round uses it.
func roundBody(r rounds.Round) roundResponse {
	resp := roundResponse{
		Date:     r.Date.Format(time.DateOnly),
		Number:   int(r.Number),
		Timeline: timelineJSON{StartYear: r.Timeline.StartYear, EndYear: r.Timeline.EndYear},
		Photos:   make([]roundPhotoJSON, len(r.Photos)),
	}
	for i, p := range r.Photos {
		resp.Photos[i] = roundPhotoJSON{
			ID:            p.ID,
			ImageURL:      p.ImageURL,
			TakenAt:       p.TakenAt.UTC().Format(time.DateOnly),
			DatePrecision: p.DatePrecision,
			Title:         p.Title,
			Description:   p.Description,
			Location:      locationJSON{Lat: p.Location.Lat, Lng: p.Location.Lng, Name: p.Location.Name},
			Difficulty:    p.Difficulty,
			Attribution: attributionJSON{
				Artist:    p.Attribution.Artist,
				License:   p.Attribution.License,
				SourceURL: p.Attribution.SourceURL,
			},
		}
	}
	return resp
}

func dailyRound(c rounds.Catalog, now func() time.Time) http.HandlerFunc {
	return func(w http.ResponseWriter, _ *http.Request) {
		writePublicJSON(w, http.StatusOK, roundBody(rounds.Pick(c, rounds.NumberOn(now()))))
	}
}

type archiveEntryJSON struct {
	Number int    `json:"number"`
	Date   string `json:"date"`
}

type archiveResponse struct {
	Rounds []archiveEntryJSON `json:"rounds"`
}

// archive lists the past rounds, newest first. Today's round is not past, so it is left out.
func archive(now func() time.Time) http.HandlerFunc {
	return func(w http.ResponseWriter, _ *http.Request) {
		today := rounds.NumberOn(now())
		resp := archiveResponse{Rounds: []archiveEntryJSON{}}
		for n := today - 1; n >= 1; n-- {
			resp.Rounds = append(resp.Rounds, archiveEntryJSON{Number: int(n), Date: n.Day().Format(time.DateOnly)})
		}
		writePublicJSON(w, http.StatusOK, resp)
	}
}

// pastRound serves one past round. Today's round comes only from /rounds/daily and a future
// round is never served.
func pastRound(c rounds.Catalog, now func() time.Time) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		v, err := strconv.Atoi(r.PathValue("number"))
		if err != nil {
			writePublicJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid round number"})
			return
		}
		n := rounds.Number(v)
		if n < 1 || n >= rounds.NumberOn(now()) {
			writePublicJSON(w, http.StatusNotFound, map[string]string{"error": "round not found"})
			return
		}
		writePublicJSON(w, http.StatusOK, roundBody(rounds.Pick(c, n)))
	}
}
