package httpapi

import (
	"context"
	"encoding/json"
	"log/slog"
	"net/http"
	"time"

	"football-time-guessr/api/internal/rounds"
)

// Pinger checks that the database is reachable. *pgxpool.Pool satisfies it.
type Pinger interface {
	Ping(ctx context.Context) error
}

// FrozenRounds serves rounds frozen in the archive. Round reports false, with a nil error,
// when a round is not frozen. ImageURL turns an image key into a URL a browser can load.
// *archive.Client satisfies it.
type FrozenRounds interface {
	Round(ctx context.Context, n rounds.Number) (rounds.Frozen, bool, error)
	ImageURL(ctx context.Context, key string) (string, error)
}

// readyTimeout covers waking the free Koyeb database from sleep.
const readyTimeout = 10 * time.Second

// NewRouter serves the API. now supplies the current time so tests control the date.
// db may be nil when no database is configured; /readyz then reports it unavailable.
// frozen may be nil; rounds then always come from the catalog. When it is set, a frozen
// round wins and the catalog is the fallback.
func NewRouter(c rounds.Catalog, now func() time.Time, db Pinger, frozen FrozenRounds) http.Handler {
	src := roundSource{catalog: c, frozen: frozen}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", health)
	mux.HandleFunc("GET /readyz", ready(db))
	mux.HandleFunc("GET /rounds/daily", dailyRound(src, now))
	mux.HandleFunc("GET /rounds/archive", archive(now))
	mux.HandleFunc("GET /rounds/{number}", pastRound(src, now))
	return mux
}

// health reports only that the process is serving. Koyeb probes it every 60 s, so it must
// not touch the database: that would keep the free database awake and use up its hours.
func health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

// ready pings the database. Call it on demand, not from a frequent probe.
func ready(db Pinger) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if db == nil {
			writeJSON(w, http.StatusServiceUnavailable, map[string]string{"status": "unavailable", "database": "not configured"})
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), readyTimeout)
		defer cancel()
		if err := db.Ping(ctx); err != nil {
			slog.ErrorContext(ctx, "database ping failed", "err", err)
			writeJSON(w, http.StatusServiceUnavailable, map[string]string{"status": "unavailable", "database": "unreachable"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]string{"status": "ok", "database": "ok"})
	}
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	// The status line is already sent, so a write error only means the client went away.
	_ = json.NewEncoder(w).Encode(v)
}

func writePublicJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Access-Control-Allow-Origin", "*")
	writeJSON(w, status, v)
}
