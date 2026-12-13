package main

import (
	"os"
	"strings"
	"testing"
	"time"
)

func TestNewPoolHidesInvalidURL(t *testing.T) {
	_, err := newPool("postgres://user:secretpw@[bad")
	if err == nil {
		t.Fatal("newPool accepted an invalid URL")
	}
	if strings.Contains(err.Error(), "secretpw") {
		t.Errorf("error leaks the password: %v", err)
	}
}

// TestNewPoolConnects needs a real Postgres. Locally, start compose.yaml and set
// TEST_DATABASE_URL to the DATABASE_URL in .env.example. CI runs it against a service container.
func TestNewPoolConnects(t *testing.T) {
	url := os.Getenv("TEST_DATABASE_URL")
	if url == "" {
		t.Skip("TEST_DATABASE_URL not set")
	}
	pool, err := newPool(url)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)

	if n := pool.Stat().TotalConns(); n != 0 {
		t.Errorf("pool opened %d connections before first use, want 0", n)
	}
	if err := pool.Ping(t.Context()); err != nil {
		t.Fatalf("ping: %v", err)
	}
	var version string
	if err := pool.QueryRow(t.Context(), "SHOW server_version").Scan(&version); err != nil {
		t.Fatalf("query: %v", err)
	}
	t.Logf("connected to Postgres %s", version)

	cfg := pool.Config()
	if cfg.MinConns != 0 || cfg.MaxConnIdleTime > 5*time.Minute {
		t.Errorf("MinConns = %d, MaxConnIdleTime = %s: idle connections must close before the free database's 5-minute sleep", cfg.MinConns, cfg.MaxConnIdleTime)
	}
}
