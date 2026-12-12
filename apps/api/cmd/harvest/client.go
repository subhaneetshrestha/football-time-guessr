package main

import (
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"strconv"
	"sync"
	"time"
)

const userAgent = "photo-catalog-harvester/0.1"

const (
	maxAttempts = 10
	maxBackoff  = 2 * time.Minute
)

// errNotFound is returned for HTTP 404, which the media requests API uses for "no data".
var errNotFound = errors.New("not found")

// fetcher issues HTTP requests politely: it retries throttled and failing requests
// and honours Retry-After.
type fetcher struct {
	client   *http.Client
	interval time.Duration // minimum gap between request starts, across all goroutines

	mu   sync.Mutex
	next time.Time // earliest start of the next request; pushed out by Retry-After
}

func newFetcher(interval time.Duration) *fetcher {
	return &fetcher{client: &http.Client{Timeout: 90 * time.Second}, interval: interval}
}

// pace waits for this goroutine's slot. Slots are handed out one interval apart, so
// concurrent workers share one request rate instead of each running at full speed.
func (f *fetcher) pace(ctx context.Context) error {
	f.mu.Lock()
	slot := f.next
	if now := time.Now(); slot.Before(now) {
		slot = now
	}
	f.next = slot.Add(f.interval)
	f.mu.Unlock()
	return sleep(ctx, time.Until(slot))
}

// backOff delays every goroutine, not just the one that was throttled.
func (f *fetcher) backOff(d time.Duration) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if t := time.Now().Add(d); t.After(f.next) {
		f.next = t
	}
}

// do sends the request built by build and returns the body of a 200 response. build is
// called again for each retry because a request body can be read only once.
func (f *fetcher) do(ctx context.Context, build func(context.Context) (*http.Request, error)) ([]byte, error) {
	var lastErr error
	for attempt := range maxAttempts {
		req, err := build(ctx)
		if err != nil {
			return nil, err
		}
		req.Header.Set("User-Agent", userAgent)

		if err := f.pace(ctx); err != nil {
			return nil, err
		}
		body, wait, err := f.once(req)
		if err == nil || !retryable(err) {
			return body, err
		}
		lastErr = err
		if wait == 0 {
			wait = min(maxBackoff, time.Duration(2<<attempt)*time.Second)
		} else {
			wait += time.Second
		}
		slog.Warn("throttled, backing off", "wait", wait, "err", err)
		f.backOff(wait)
	}
	return nil, fmt.Errorf("giving up after %d attempts: %w", maxAttempts, lastErr)
}

type statusError struct{ code int }

func (e statusError) Error() string { return fmt.Sprintf("unexpected HTTP status %d", e.code) }

// transientError is a transport or body-read failure worth retrying. It keeps the cause.
type transientError struct{ err error }

func (e transientError) Error() string { return "transient failure: " + e.err.Error() }
func (e transientError) Unwrap() error { return e.err }

func retryable(err error) bool {
	var te transientError
	if errors.As(err, &te) {
		return true
	}
	var se statusError
	return errors.As(err, &se) && (se.code == http.StatusTooManyRequests || se.code >= 500)
}

// once performs one request. wait is the server's Retry-After hint, if any.
func (f *fetcher) once(req *http.Request) (body []byte, wait time.Duration, err error) {
	resp, err := f.client.Do(req)
	if err != nil {
		if req.Context().Err() != nil {
			return nil, 0, req.Context().Err()
		}
		return nil, 0, transientError{err} // transport failure: retry
	}
	defer func() { _ = resp.Body.Close() }() // a close error after the body is read changes nothing

	switch {
	case resp.StatusCode == http.StatusNotFound:
		return nil, 0, errNotFound
	case resp.StatusCode != http.StatusOK:
		if secs, perr := strconv.Atoi(resp.Header.Get("Retry-After")); perr == nil {
			wait = time.Duration(secs) * time.Second
		}
		_, _ = io.Copy(io.Discard, resp.Body) // drain so the connection can be reused
		return nil, wait, statusError{code: resp.StatusCode}
	}
	body, err = io.ReadAll(resp.Body)
	if err != nil {
		return nil, 0, transientError{err}
	}
	return body, 0, nil
}

func sleep(ctx context.Context, d time.Duration) error {
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-t.C:
		return nil
	}
}
