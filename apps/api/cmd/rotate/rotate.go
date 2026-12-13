package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"log/slog"
	"os"
	"path/filepath"

	"football-time-guessr/api/internal/rounds"
)

type rotator struct {
	catalog  rounds.Catalog
	out      string
	existing map[string]bool
	dl       *downloader

	roundsWritten    int
	imagesDownloaded int
}

func roundKey(n rounds.Number) string { return fmt.Sprintf("rounds/%d.json", n) }

func (r *rotator) run(ctx context.Context, through rounds.Number) error {
	for n := rounds.Number(1); n <= through; n++ {
		if r.existing[roundKey(n)] {
			continue
		}
		if err := r.freeze(ctx, n); err != nil {
			return fmt.Errorf("freezing round %d: %w", n, err)
		}
	}
	slog.Info("rotate done", "through", through, "roundsWritten", r.roundsWritten, "imagesDownloaded", r.imagesDownloaded)
	return nil
}

func (r *rotator) freeze(ctx context.Context, n rounds.Number) error {
	round := rounds.Pick(r.catalog, n)
	frozen, err := rounds.Freeze(round)
	if err != nil {
		return err
	}
	for i, p := range round.Photos {
		if err := r.ensureImage(ctx, p.Photo, frozen.Photos[i].Image); err != nil {
			return err
		}
	}
	raw, err := json.MarshalIndent(frozen, "", "  ")
	if err != nil {
		return fmt.Errorf("encoding round: %w", err)
	}
	if err := writeAtomic(filepath.Join(r.out, filepath.FromSlash(roundKey(n))), append(raw, '\n')); err != nil {
		return err
	}
	r.roundsWritten++
	return nil
}

func (r *rotator) ensureImage(ctx context.Context, p rounds.Photo, key string) error {
	if r.existing[key] {
		return nil
	}
	dst := filepath.Join(r.out, filepath.FromSlash(key))
	if _, err := os.Stat(dst); err == nil {
		return nil
	} else if !errors.Is(err, fs.ErrNotExist) {
		return fmt.Errorf("checking %s: %w", dst, err)
	}
	body, err := r.dl.fetch(ctx, p.ImageURL)
	if err != nil {
		return fmt.Errorf("downloading image of %s: %w", p.ID, err)
	}
	if err := writeAtomic(dst, body); err != nil {
		return err
	}
	r.imagesDownloaded++
	return nil
}

func writeAtomic(path string, data []byte) (err error) {
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return fmt.Errorf("creating directory: %w", err)
	}
	tmp, err := os.CreateTemp(filepath.Dir(path), ".tmp-*")
	if err != nil {
		return fmt.Errorf("creating temp file: %w", err)
	}
	defer func() {
		if err != nil {
			_ = os.Remove(tmp.Name())
		}
	}()
	if _, err = tmp.Write(data); err != nil {
		_ = tmp.Close()
		return fmt.Errorf("writing %s: %w", path, err)
	}
	if err = tmp.Close(); err != nil {
		return fmt.Errorf("closing %s: %w", path, err)
	}
	if err = os.Rename(tmp.Name(), path); err != nil {
		return fmt.Errorf("renaming into %s: %w", path, err)
	}
	return nil
}
