package httpapi

import (
	"encoding/json"
	"net/http"
	"time"

	"football-time-guessr/api/internal/rounds"
)

// NewRouter serves the API. now supplies the current time so tests control the date.
func NewRouter(c rounds.Catalog, now func() time.Time) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", health)
	mux.HandleFunc("GET /rounds/daily", dailyRound(c, now))
	return mux
}

func health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, map[string]string{"status": "ok"})
}

func writeJSON(w http.ResponseWriter, v any) {
	w.Header().Set("Content-Type", "application/json")
	// The status line is already sent, so a write error only means the client went away.
	_ = json.NewEncoder(w).Encode(v)
}
