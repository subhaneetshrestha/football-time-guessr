package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

const sparqlEndpoint = "https://query.wikidata.org/sparql"

const sparqlQuery = `
SELECT ?m ?mLabel ?mDesc ?img ?d ?prec ?v ?vLabel ?c WHERE {
  VALUES ?cls { wd:Q17315159 wd:Q1366722 }
  ?m wdt:P31 ?cls ;
     wdt:P18 ?img ;
     p:P585/psv:P585 [ wikibase:timeValue ?d ; wikibase:timePrecision ?prec ] ;
     wdt:P276 ?v .
  ?v wdt:P625 ?c .
  FILTER(?prec >= 9)
  OPTIONAL { ?m rdfs:label ?mLabel . FILTER(LANG(?mLabel) = "en") }
  OPTIONAL { ?m schema:description ?mDesc . FILTER(LANG(?mDesc) = "en") }
  OPTIONAL { ?v rdfs:label ?vLabel . FILTER(LANG(?vLabel) = "en") }
}`

// match is one SPARQL row: a football match with an image and a venue.
type match struct {
	id          string // Wikidata QID
	title       string
	description string
	imageURL    string // Special:FilePath URL
	date        time.Time
	precision   int // 9 year, 10 month, 11 day
	venueName   string
	lat, lng    float64
}

type sparqlResponse struct {
	Results struct {
		Bindings []map[string]struct {
			Value string `json:"value"`
		} `json:"bindings"`
	} `json:"results"`
}

// queryMatches returns the usable rows and how many rows were skipped.
func (f *fetcher) queryMatches(ctx context.Context) ([]match, int, error) {
	body, err := f.do(ctx, func(ctx context.Context) (*http.Request, error) {
		form := url.Values{"query": {sparqlQuery}}
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, sparqlEndpoint, strings.NewReader(form.Encode()))
		if err != nil {
			return nil, fmt.Errorf("building SPARQL request: %w", err)
		}
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		req.Header.Set("Accept", "application/sparql-results+json")
		return req, nil
	})
	if err != nil {
		return nil, 0, fmt.Errorf("querying Wikidata: %w", err)
	}
	return parseMatches(body)
}

// parseMatches decodes a SPARQL JSON result. Rows with unusable values are skipped
// and their number is returned as skipped.
func parseMatches(body []byte) ([]match, int, error) {
	var resp sparqlResponse
	if err := json.Unmarshal(body, &resp); err != nil {
		return nil, 0, fmt.Errorf("decoding SPARQL response: %w", err)
	}
	var out []match
	skipped := 0
	for _, row := range resp.Results.Bindings {
		m := match{
			id:          row["m"].Value[strings.LastIndex(row["m"].Value, "/")+1:],
			title:       row["mLabel"].Value,
			description: row["mDesc"].Value,
			imageURL:    row["img"].Value,
			venueName:   row["vLabel"].Value,
		}
		var err error
		if m.date, err = time.Parse(time.RFC3339, row["d"].Value); err != nil {
			skipped++
			continue
		}
		if m.precision, err = strconv.Atoi(row["prec"].Value); err != nil {
			skipped++
			continue
		}
		if m.lat, m.lng, err = parseWKTPoint(row["c"].Value); err != nil {
			skipped++
			continue
		}
		out = append(out, m)
	}
	return out, skipped, nil
}
