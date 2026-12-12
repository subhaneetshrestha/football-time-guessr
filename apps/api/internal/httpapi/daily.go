package httpapi

import (
	"net/http"
	"time"

	"football-time-guessr/api/internal/rounds"
)

type dailyRoundResponse struct {
	Date     string           `json:"date"`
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
	Location      rounds.Location      `json:"location"`
	Difficulty    rounds.Difficulty    `json:"difficulty"`
	Attribution   rounds.Attribution   `json:"attribution"`
}

func dailyRound(c rounds.Catalog, now func() time.Time) http.HandlerFunc {
	return func(w http.ResponseWriter, _ *http.Request) {
		r := rounds.Daily(c, now())
		resp := dailyRoundResponse{
			Date:     r.Date.Format(time.DateOnly),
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
				Location:      p.Location,
				Difficulty:    p.Difficulty,
				Attribution:   p.Attribution,
			}
		}
		w.Header().Set("Access-Control-Allow-Origin", "*")
		writeJSON(w, resp)
	}
}
