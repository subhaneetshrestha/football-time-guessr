package main

import (
	"fmt"
	"html"
	"net/url"
	"path"
	"regexp"
	"strconv"
	"strings"
)

var (
	wktPoint   = regexp.MustCompile(`^Point\(\s*(-?[0-9.eE+-]+)\s+(-?[0-9.eE+-]+)\s*\)$`)
	htmlTag    = regexp.MustCompile(`(?s)<[^>]*>`)
	whitespace = regexp.MustCompile(`\s+`)
	fourDigits = regexp.MustCompile(`\b\d{4}\b`)
)

// parseWKTPoint reads a Wikidata coordinate, "Point(lng lat)".
func parseWKTPoint(s string) (lat, lng float64, err error) {
	m := wktPoint.FindStringSubmatch(strings.TrimSpace(s))
	if m == nil {
		return 0, 0, fmt.Errorf("not a WKT point: %q", s)
	}
	if lng, err = strconv.ParseFloat(m[1], 64); err != nil {
		return 0, 0, fmt.Errorf("longitude of %q: %w", s, err)
	}
	if lat, err = strconv.ParseFloat(m[2], 64); err != nil {
		return 0, 0, fmt.Errorf("latitude of %q: %w", s, err)
	}
	if lat < -90 || lat > 90 || lng < -180 || lng > 180 {
		return 0, 0, fmt.Errorf("coordinates out of range: %q", s)
	}
	return lat, lng, nil
}

// stripHTML turns Commons markup into one line of plain text.
func stripHTML(s string) string {
	s = htmlTag.ReplaceAllString(s, " ")
	s = html.UnescapeString(s)
	return strings.TrimSpace(whitespace.ReplaceAllString(s, " "))
}

// yearMismatch reports whether the file's own date names a year other than matchYear.
// A date with no four-digit year does not count as a mismatch.
func yearMismatch(dateTimeOriginal string, matchYear int) bool {
	y := fourDigits.FindString(stripHTML(dateTimeOriginal))
	if y == "" {
		return false
	}
	got, err := strconv.Atoi(y)
	return err == nil && got != matchYear
}

// commonsTitle turns a Special:FilePath URL into the file's Commons title.
func commonsTitle(filePathURL string) (string, error) {
	u, err := url.Parse(filePathURL)
	if err != nil {
		return "", fmt.Errorf("parsing image URL: %w", err)
	}
	name := path.Base(u.Path) // Path is already percent-decoded
	if name == "." || name == "/" {
		return "", fmt.Errorf("no file name in %q", filePathURL)
	}
	return "File:" + strings.ReplaceAll(name, "_", " "), nil
}

var imageExts = map[string]bool{".jpg": true, ".jpeg": true, ".png": true, ".tif": true}

func isPhotoFile(title string) bool {
	return imageExts[strings.ToLower(path.Ext(title))]
}

// mediaRequestPath turns an original upload URL into the file path segment of the
// media requests API: "/wikipedia/commons/9/9e/File.jpg", percent-encoded as one segment.
func mediaRequestPath(uploadURL string) (string, error) {
	u, err := url.Parse(uploadURL)
	if err != nil {
		return "", fmt.Errorf("parsing upload URL: %w", err)
	}
	if !strings.HasPrefix(u.Path, "/") || u.Path == "/" {
		return "", fmt.Errorf("no path in %q", uploadURL)
	}
	return url.PathEscape(u.Path), nil // u.Path drops the query string and the encoding
}
