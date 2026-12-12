// Command harvest builds internal/rounds/catalog.json from Wikidata, Wikimedia Commons
// and the Wikimedia media requests API. Run it from apps/api: go run ./cmd/harvest.
package main

import (
	"cmp"
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"os"
	"os/signal"
	"slices"
	"syscall"
	"time"

	"football-time-guessr/api/internal/rounds"
)

func main() {
	out := flag.String("out", "internal/rounds/catalog.json", "catalog file to write")
	flag.Parse()

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	if err := run(ctx, *out, time.Now()); err != nil {
		slog.Error("harvest failed", "err", err)
		os.Exit(1)
	}
}

// dropped counts photos left out of the catalog, by reason.
type dropped map[string]int

// requestInterval is the pause between any two Wikimedia requests.
const requestInterval = 600 * time.Millisecond

func run(ctx context.Context, outPath string, now time.Time) error {
	f := newFetcher(requestInterval)
	drops := dropped{}

	slog.Info("querying Wikidata")
	rows, skipped, err := f.queryMatches(ctx)
	if err != nil {
		return err
	}
	drops["unusable SPARQL row"] += skipped
	slog.Info("SPARQL rows parsed", "rows", len(rows))

	// Sort so that "keep the first match" is the same on every run.
	slices.SortFunc(rows, compareMatches)

	cands := dedupe(rows, drops)
	slog.Info("matches after image filter", "n", len(cands))

	slog.Info("querying Commons")
	infos, err := f.fileInfos(ctx, titlesOf(cands))
	if err != nil {
		return err
	}
	cands = attachInfo(cands, infos, drops)

	until := viewsUntil(now)
	slog.Info("fetching views", "files", len(cands), "until", until.Format(time.DateOnly))
	if err := f.fetchViews(ctx, cands, until); err != nil {
		return err
	}

	photos := toPhotos(cands)
	catalog := rounds.CatalogFile{ViewsUntil: until, Photos: photos}
	if _, err := rounds.NewCatalog(catalog); err != nil {
		return fmt.Errorf("harvested catalog is unusable: %w", err)
	}
	if err := writeCatalog(outPath, catalog); err != nil {
		return err
	}

	fmt.Fprintf(os.Stderr, "rows: %d\nfinal: %d\n", len(rows), len(photos))
	for reason, n := range drops {
		fmt.Fprintf(os.Stderr, "dropped (%s): %d\n", reason, n)
	}
	return nil
}

// compareMatches orders SPARQL rows on every field a row can differ in, so the unstable
// sort gives one order even for a match with several venues or dates.
func compareMatches(a, b match) int {
	return cmp.Or(
		cmp.Compare(a.id, b.id),
		cmp.Compare(a.imageURL, b.imageURL),
		a.date.Compare(b.date),
		cmp.Compare(a.precision, b.precision),
		cmp.Compare(a.venueName, b.venueName),
		cmp.Compare(a.lat, b.lat),
		cmp.Compare(a.lng, b.lng),
	)
}

func precisionOf(wikidataPrecision int) rounds.DatePrecision {
	switch {
	case wikidataPrecision >= 11:
		return rounds.PrecisionDay
	case wikidataPrecision == 10:
		return rounds.PrecisionMonth
	}
	return rounds.PrecisionYear
}

// writeCatalog writes via a temp file so a failed run never leaves a half-written catalog.
func writeCatalog(path string, catalog rounds.CatalogFile) error {
	data, err := json.MarshalIndent(catalog, "", "  ")
	if err != nil {
		return fmt.Errorf("encoding catalog: %w", err)
	}
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, append(data, '\n'), 0o644); err != nil {
		return fmt.Errorf("writing catalog: %w", err)
	}
	if err := os.Rename(tmp, path); err != nil {
		return errors.Join(fmt.Errorf("replacing catalog: %w", err), os.Remove(tmp))
	}
	return nil
}
