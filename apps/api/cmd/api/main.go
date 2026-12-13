package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"football-time-guessr/api/internal/archive"
	"football-time-guessr/api/internal/httpapi"
	"football-time-guessr/api/internal/rounds"
)

func main() {
	setupLogging()

	catalog, err := rounds.Embedded()
	if err != nil {
		slog.Error("loading photo catalog", "err", err)
		os.Exit(1)
	}

	var db httpapi.Pinger
	if url := os.Getenv("DATABASE_URL"); url != "" {
		pool, err := newPool(url)
		if err != nil {
			slog.Error("configuring database pool", "err", err)
			os.Exit(1)
		}
		defer pool.Close()
		db = pool
	} else {
		slog.Warn("DATABASE_URL not set; running without a database")
	}

	frozen, err := newArchive()
	if err != nil {
		slog.Error("configuring archive", "err", err)
		os.Exit(1)
	}

	addr := envOr("HOST", "") + ":" + envOr("PORT", "8080")
	srv := &http.Server{
		Addr:              addr,
		Handler:           httpapi.NewRouter(catalog, time.Now, db, frozen),
		ReadHeaderTimeout: 5 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	go func() {
		slog.Info("api listening", "addr", addr)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			slog.Error("server failed", "err", err)
			os.Exit(1)
		}
	}()

	<-ctx.Done()
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		slog.Error("shutdown failed", "err", err)
	}
}

// setupLogging installs the default logger: JSON lines on stdout, or text when
// LOG_FORMAT=text. LOG_LEVEL sets the minimum level (debug, info, warn, error).
func setupLogging() {
	var level slog.Level
	if err := level.UnmarshalText([]byte(envOr("LOG_LEVEL", "info"))); err != nil {
		level = slog.LevelInfo
		defer slog.Warn("invalid LOG_LEVEL, using info", "value", os.Getenv("LOG_LEVEL"))
	}
	opts := &slog.HandlerOptions{AddSource: true, Level: level}
	var h slog.Handler = slog.NewJSONHandler(os.Stdout, opts)
	if os.Getenv("LOG_FORMAT") == "text" {
		h = slog.NewTextHandler(os.Stdout, opts)
	}
	slog.SetDefault(slog.New(httpapi.NewRequestIDHandler(h)))
}

// newPool configures a lazy pool for the free Koyeb database, which has 5 compute hours a
// month and sleeps after 5 idle minutes. With MinConns 0 the pool opens no connection until a
// request needs one, and its background check sends no queries, so it never wakes the
// database on its own. Idle connections close after a minute.
func newPool(url string) (*pgxpool.Pool, error) {
	cfg, err := pgxpool.ParseConfig(url)
	if err != nil {
		// The error can echo the URL, password included, so don't wrap it.
		return nil, errors.New("parsing DATABASE_URL: invalid connection string")
	}
	cfg.MinConns = 0
	cfg.MaxConns = 4
	cfg.MaxConnIdleTime = time.Minute
	cfg.MaxConnLifetime = 30 * time.Minute
	pool, err := pgxpool.NewWithConfig(context.Background(), cfg)
	if err != nil {
		return nil, fmt.Errorf("creating pool: %w", err)
	}
	return pool, nil
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func newArchive() (httpapi.FrozenRounds, error) {
	cfg := archive.Config{
		KeyID:  os.Getenv("B2_KEY_ID"),
		Key:    os.Getenv("B2_APPLICATION_KEY"),
		Bucket: os.Getenv("B2_BUCKET"),
		APIURL: os.Getenv("B2_API_URL"),
	}
	if cfg.KeyID == "" || cfg.Key == "" || cfg.Bucket == "" {
		slog.Warn("B2_KEY_ID, B2_APPLICATION_KEY and B2_BUCKET are not all set; rounds always come from the catalog")
		return nil, nil
	}
	client, err := archive.New(cfg)
	if err != nil {
		return nil, err
	}
	return client, nil
}
