package httpapi

import (
	"net/http"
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
