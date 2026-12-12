package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"sync"
	"sync/atomic"
	"time"

	"football-time-guessr/api/internal/rounds"
)

const (
	viewsConcurrency = 4
	viewsEndpoint    = "https://wikimedia.org/api/rest_v1/metrics/mediarequests/per-file/all-referers/user/"
)

// viewsUntil is the end of the views window for a harvest run at now: the first of
// now's UTC month, so the window holds whole months only.
func viewsUntil(now time.Time) time.Time {
	now = now.UTC()
	return time.Date(now.Year(), now.Month(), 1, 0, 0, 0, 0, time.UTC)
}

// viewsURL is the monthly request count URL from the start of the API's data in 2015
// to until. The API leaves out the month that starts at until.
func viewsURL(escapedPath string, until time.Time) string {
	return viewsEndpoint + escapedPath + "/monthly/" + rounds.ViewsDataStart().Format("20060102") + "00/" + until.Format("20060102") + "00"
}

type viewsResponse struct {
	Items []struct {
		Requests int64 `json:"requests"`
	} `json:"items"`
}

// sumViews adds up the monthly request counts of a media requests response.
func sumViews(body []byte) (int64, error) {
	var resp viewsResponse
	if err := json.Unmarshal(body, &resp); err != nil {
		return 0, fmt.Errorf("decoding views response: %w", err)
	}
	var total int64
	for _, it := range resp.Items {
		total += it.Requests
	}
	return total, nil
}

// fetchViews sets views on every candidate to its requests before until. A 404 from the
// API means no recorded requests, so the candidate gets 0 views.
func (f *fetcher) fetchViews(ctx context.Context, cands []candidate, until time.Time) error {
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()

	indexes := make(chan int)
	var done atomic.Int64
	var (
		mu       sync.Mutex
		wg       sync.WaitGroup
		firstErr error
	)
	for range viewsConcurrency {
		wg.Go(func() {
			for i := range indexes {
				views, err := f.views(ctx, cands[i].path, until)
				if err != nil {
					mu.Lock()
					if firstErr == nil {
						firstErr = fmt.Errorf("views for %s: %w", cands[i].m.id, err)
						cancel()
					}
					mu.Unlock()
				}
				cands[i].views = views // each worker writes only the index it received
				if n := done.Add(1); n%50 == 0 {
					slog.Info("views fetched", "done", n, "of", len(cands))
				}
			}
		})
	}
feed:
	for i := range cands {
		select {
		case indexes <- i:
		case <-ctx.Done():
			break feed
		}
	}
	close(indexes)
	wg.Wait()
	if firstErr != nil {
		return firstErr
	}
	return ctx.Err()
}

func (f *fetcher) views(ctx context.Context, escapedPath string, until time.Time) (int64, error) {
	body, err := f.do(ctx, func(ctx context.Context) (*http.Request, error) {
		return http.NewRequestWithContext(ctx, http.MethodGet, viewsURL(escapedPath, until), nil)
	})
	if errors.Is(err, errNotFound) {
		return 0, nil
	}
	if err != nil {
		return 0, err
	}
	return sumViews(body)
}
