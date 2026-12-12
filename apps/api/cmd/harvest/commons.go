package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"time"
)

const (
	commonsEndpoint = "https://commons.wikimedia.org/w/api.php"
	commonsBatch    = 50
	commonsPause    = 2 * time.Second
)

// fileInfo is what Commons knows about one file.
type fileInfo struct {
	originalURL      string
	thumbURL         string
	sourceURL        string
	uploadedAt       time.Time
	artist           string
	license          string
	description      string
	dateTimeOriginal string
}

type commonsResponse struct {
	Query struct {
		Normalized []titleMove `json:"normalized"`
		Redirects  []titleMove `json:"redirects"`
		Pages      []struct {
			Title     string `json:"title"`
			Missing   bool   `json:"missing"`
			ImageInfo []struct {
				URL            string `json:"url"`
				ThumbURL       string `json:"thumburl"`
				DescriptionURL string `json:"descriptionurl"`
				Timestamp      string `json:"timestamp"`
				ExtMetadata    map[string]struct {
					Value any `json:"value"`
				} `json:"extmetadata"`
			} `json:"imageinfo"`
		} `json:"pages"`
	} `json:"query"`
}

type titleMove struct {
	From string `json:"from"`
	To   string `json:"to"`
}

// fileInfos looks up titles in batches, one request at a time. Titles Commons does
// not know are absent from the result.
func (f *fetcher) fileInfos(ctx context.Context, titles []string) (map[string]fileInfo, error) {
	out := make(map[string]fileInfo, len(titles))
	for start := 0; start < len(titles); start += commonsBatch {
		if start > 0 {
			if err := sleep(ctx, commonsPause); err != nil {
				return nil, err
			}
		}
		batch := titles[start:min(start+commonsBatch, len(titles))]
		body, err := f.do(ctx, func(ctx context.Context) (*http.Request, error) {
			q := url.Values{
				"action":        {"query"},
				"format":        {"json"},
				"formatversion": {"2"},
				"prop":          {"imageinfo"},
				"iiprop":        {"url|timestamp|extmetadata"},
				"iiurlwidth":    {"1280"},
				"redirects":     {"1"},
				"titles":        {strings.Join(batch, "|")},
			}
			return http.NewRequestWithContext(ctx, http.MethodGet, commonsEndpoint+"?"+q.Encode(), nil)
		})
		if err != nil {
			return nil, fmt.Errorf("querying Commons image info: %w", err)
		}
		infos, err := parseFileInfos(body, batch)
		if err != nil {
			return nil, err
		}
		for title, info := range infos {
			out[title] = info
		}
	}
	return out, nil
}

// parseFileInfos maps each requested title to its file info, following the
// normalization and redirects Commons applied.
func parseFileInfos(body []byte, requested []string) (map[string]fileInfo, error) {
	var resp commonsResponse
	if err := json.Unmarshal(body, &resp); err != nil {
		return nil, fmt.Errorf("decoding Commons response: %w", err)
	}
	moves := map[string]string{}
	for _, m := range resp.Query.Normalized {
		moves[m.From] = m.To
	}
	redirects := map[string]string{}
	for _, m := range resp.Query.Redirects {
		redirects[m.From] = m.To
	}
	byTitle := map[string]fileInfo{}
	for _, p := range resp.Query.Pages {
		if p.Missing || len(p.ImageInfo) == 0 {
			continue
		}
		ii := p.ImageInfo[0]
		meta := func(key string) string {
			s, _ := ii.ExtMetadata[key].Value.(string) // non-string values count as absent
			return s
		}
		ts, _ := time.Parse(time.RFC3339, ii.Timestamp) // zero time when absent
		byTitle[p.Title] = fileInfo{
			originalURL:      ii.URL,
			thumbURL:         ii.ThumbURL,
			sourceURL:        ii.DescriptionURL,
			uploadedAt:       ts,
			artist:           stripHTML(meta("Artist")),
			license:          stripHTML(meta("LicenseShortName")),
			description:      stripHTML(meta("ImageDescription")),
			dateTimeOriginal: meta("DateTimeOriginal"),
		}
	}
	out := map[string]fileInfo{}
	for _, t := range requested {
		resolved := t
		if to, ok := moves[resolved]; ok {
			resolved = to
		}
		if to, ok := redirects[resolved]; ok {
			resolved = to
		}
		if info, ok := byTitle[resolved]; ok {
			out[t] = info
		}
	}
	return out, nil
}
