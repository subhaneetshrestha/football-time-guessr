// Command rotate freezes daily rounds and copies their images into a directory that a
// job then uploads to the archive bucket (docs/archive.md). Run it from apps/api:
//
//	go run ./cmd/rotate -out out -existing existing.txt
//
// It is idempotent: a round or image the bucket already holds is skipped, so a rerun or a
// run after a crash converges on the same bucket.
package main

import (
	"bufio"
	"context"
	"errors"
	"flag"
	"fmt"
	"io/fs"
	"log/slog"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"football-time-guessr/api/internal/rounds"
)

func main() {
	out := flag.String("out", "", "directory to write images/ and rounds/ into (required)")
	existing := flag.String("existing", "", "file listing the bucket (rclone lsf -R); a missing file means an empty bucket")
	through := flag.Int("through", 0, "last round to freeze (default: tomorrow's round)")
	flag.Parse()
	if *out == "" {
		slog.Error("-out is required")
		os.Exit(2)
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	if err := runMain(ctx, *out, *existing, rounds.Number(*through)); err != nil {
		slog.Error("rotate failed", "err", err)
		os.Exit(1)
	}
}

func runMain(ctx context.Context, out, existingPath string, through rounds.Number) error {
	catalog, err := rounds.Embedded()
	if err != nil {
		return fmt.Errorf("loading photo catalog: %w", err)
	}
	have, err := readListing(existingPath)
	if err != nil {
		return err
	}
	if through == 0 {
		through = rounds.NumberOn(time.Now()) + 1
	}
	r := &rotator{catalog: catalog, out: out, existing: have, dl: newDownloader(requestInterval)}
	return r.run(ctx, through)
}

// readListing parses the output of rclone lsf -R into a set of bucket keys. Directory
// lines end in "/" and are not keys.
func readListing(path string) (map[string]bool, error) {
	set := map[string]bool{}
	if path == "" {
		return set, nil
	}
	f, err := os.Open(path)
	if errors.Is(err, fs.ErrNotExist) {
		return set, nil
	}
	if err != nil {
		return nil, fmt.Errorf("opening existing listing: %w", err)
	}
	defer func() { _ = f.Close() }() // read-only file, nothing to flush
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		if line := strings.TrimSpace(sc.Text()); line != "" && !strings.HasSuffix(line, "/") {
			set[line] = true
		}
	}
	if err := sc.Err(); err != nil {
		return nil, fmt.Errorf("reading existing listing: %w", err)
	}
	return set, nil
}
