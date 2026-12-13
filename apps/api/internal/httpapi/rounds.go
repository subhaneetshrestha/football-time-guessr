package httpapi

import (
	"context"
	"log/slog"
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

// roundSource prefers a frozen round and falls back to picking it from the catalog, so
// the archive being down never fails a request.
type roundSource struct {
	catalog rounds.Catalog
	frozen  FrozenRounds
}

func (s roundSource) round(ctx context.Context, n rounds.Number) rounds.Round {
	if s.frozen != nil {
		f, ok, err := s.frozen.Round(ctx, n)
		if err != nil {
			slog.ErrorContext(ctx, "reading frozen round; picking from the catalog", "number", n, "err", err)
		} else if ok {
			r, err := f.Round(func(p rounds.FrozenPhoto) (string, error) { return s.imageURL(ctx, p) })
			if err == nil {
				return r
			}
			slog.ErrorContext(ctx, "resolving frozen round; picking from the catalog", "number", n, "err", err)
		}
	}
	return rounds.Pick(s.catalog, n)
}

// imageURL signs the archive copy of p's image. If that fails it falls back to the
// Wikimedia URL in the catalog, so a photo still loads while the archive is unreachable.
func (s roundSource) imageURL(ctx context.Context, p rounds.FrozenPhoto) (string, error) {
	u, err := s.frozen.ImageURL(ctx, p.Image)
	if err == nil {
		return u, nil
	}
	slog.ErrorContext(ctx, "signing archive image; using the catalog's URL", "photo", p.ID, "err", err)
	if photo, ok := s.catalog.Photo(p.ID); ok {
		return photo.ImageURL, nil
	}
	return "", err
}

func dailyRound(src roundSource, now func() time.Time) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		writePublicJSON(w, http.StatusOK, roundBody(src.round(r.Context(), rounds.NumberOn(now()))))
	}
}

type archiveEntryJSON struct {
	Number int    `json:"number"`
	Date   string `json:"date"`
}

type archiveResponse struct {
	Rounds []archiveEntryJSON `json:"rounds"`
}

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

func pastRound(src roundSource, now func() time.Time) http.HandlerFunc {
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
		writePublicJSON(w, http.StatusOK, roundBody(src.round(r.Context(), n)))
	}
}
