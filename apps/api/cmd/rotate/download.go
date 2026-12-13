package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"mime"
	"net/http"
	"strconv"
	"strings"
	"time"
)

// userAgent names the project and a URL, as the Wikimedia User-Agent policy asks.
const userAgent = "football-time-guessr-rotate/0.1 (https://github.com/subhaneetshrestha/football-time-guessr)"

const (
	// requestInterval is the pause between two image requests.
	requestInterval = time.Second
	maxAttempts     = 5
	maxImageBytes   = 20 << 20
)

// downloader fetches images one at a time, pausing between requests and retrying
// throttled or failing ones.
type downloader struct {
	client   *http.Client
	interval time.Duration
	backoff  time.Duration // first retry delay, doubled each attempt
	last     time.Time
}

func newDownloader(interval time.Duration) *downloader {
	return &downloader{client: &http.Client{Timeout: 90 * time.Second}, interval: interval, backoff: 2 * time.Second}
}

func (d *downloader) fetch(ctx context.Context, url string) ([]byte, error) {
	var lastErr error
	for attempt := range maxAttempts {
		if err := sleep(ctx, time.Until(d.last.Add(d.interval))); err != nil {
			return nil, err
		}
		body, wait, err := d.once(ctx, url)
		d.last = time.Now()
		if err == nil {
			return body, nil
		}
		var re retryableError
		if !errors.As(err, &re) {
			return nil, err
		}
		lastErr = err
		if wait == 0 {
			wait = d.backoff << attempt
		}
		wait = min(wait, 2*time.Minute)
		slog.Warn("download failed, retrying", "wait", wait, "err", err)
		if err := sleep(ctx, wait); err != nil {
			return nil, err
		}
	}
	return nil, fmt.Errorf("giving up after %d attempts: %w", maxAttempts, lastErr)
}

// retryableError marks a failure that another attempt may fix.
type retryableError struct{ err error }

func (e retryableError) Error() string { return e.err.Error() }
func (e retryableError) Unwrap() error { return e.err }

// once makes one request. wait is the server's Retry-After hint, if any.
func (d *downloader) once(ctx context.Context, url string) (body []byte, wait time.Duration, err error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return nil, 0, fmt.Errorf("building request: %w", err)
	}
	req.Header.Set("User-Agent", userAgent)
	resp, err := d.client.Do(req)
	if err != nil {
		if ctx.Err() != nil {
			return nil, 0, ctx.Err()
		}
		return nil, 0, retryableError{err}
	}
	defer func() { _ = resp.Body.Close() }() // a close error after the body is read changes nothing

	if resp.StatusCode != http.StatusOK {
		_, _ = io.Copy(io.Discard, resp.Body) // drain so the connection can be reused
		err := fmt.Errorf("unexpected HTTP status %d", resp.StatusCode)
		if resp.StatusCode == http.StatusTooManyRequests || resp.StatusCode >= 500 {
			if secs, perr := strconv.Atoi(resp.Header.Get("Retry-After")); perr == nil {
				wait = time.Duration(secs) * time.Second
			}
			return nil, wait, retryableError{err}
		}
		return nil, 0, err
	}
	if mt, _, perr := mime.ParseMediaType(resp.Header.Get("Content-Type")); perr != nil || !strings.HasPrefix(mt, "image/") {
		return nil, 0, fmt.Errorf("content type %q is not an image", resp.Header.Get("Content-Type"))
	}
	body, err = io.ReadAll(io.LimitReader(resp.Body, maxImageBytes+1))
	if err != nil {
		return nil, 0, retryableError{err}
	}
	if len(body) > maxImageBytes {
		return nil, 0, fmt.Errorf("image is larger than %d bytes", maxImageBytes)
	}
	if len(bytes.TrimSpace(body)) == 0 {
		return nil, 0, errors.New("image is empty")
	}
	return body, 0, nil
}

func sleep(ctx context.Context, d time.Duration) error {
	if d <= 0 {
		return ctx.Err()
	}
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-t.C:
		return nil
	}
}
