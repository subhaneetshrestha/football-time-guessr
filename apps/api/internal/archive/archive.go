// Package archive reads frozen rounds from the private B2 archive bucket through
// Backblaze's native API (docs/archive.md).
package archive

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"sync"
	"time"

	"football-time-guessr/api/internal/rounds"
)

const (
	requestTimeout = 5 * time.Second
	maxRoundBytes  = 1 << 20
	// maxCached bounds the round cache. A frozen round is about 7 KB, so 4096 rounds is
	// roughly 30 MB, enough for eleven years of daily rounds. When it is full, later rounds
	// are still served but not cached.
	maxCached = 4096

	// DefaultAPIURL is where b2_authorize_account lives.
	DefaultAPIURL = "https://api.backblazeb2.com"

	// An account token is valid for at most 24 h, so re-authorize a little earlier.
	sessionLifetime = 23 * time.Hour
	// A download token lasts the 7 day maximum and is replaced when a day is left, so every
	// image URL handed out is valid for at least a day.
	downloadTokenLifetime = 7 * 24 * time.Hour
	downloadTokenRefresh  = 6 * 24 * time.Hour
	imagePrefix           = "images/"
)

// Config says which bucket to read and with what key. APIURL is where to authorize;
// leave it empty except in tests and local verification.
type Config struct {
	KeyID  string
	Key    string
	Bucket string
	APIURL string
}

// session is the result of b2_authorize_account.
type session struct {
	token       string
	apiURL      string
	downloadURL string
	bucketID    string
	expires     time.Time
}

type downloadToken struct {
	token     string
	refreshAt time.Time
}

// Client reads frozen rounds and signs image URLs. Frozen rounds never change, so it keeps
// each one it has read. Misses and errors are not cached, so a round that is frozen after
// a miss is picked up on the next request.
type Client struct {
	cfg  Config
	http *http.Client
	now  func() time.Time

	authMu sync.Mutex // guards sess and dl; held across the requests that refresh them
	sess   *session
	dl     *downloadToken

	cacheMu sync.Mutex
	cache   map[rounds.Number]rounds.Frozen
}

// New returns a Client for cfg. It makes no request until the first use.
func New(cfg Config) (*Client, error) {
	if cfg.KeyID == "" || cfg.Key == "" || cfg.Bucket == "" {
		return nil, errors.New("archive needs a key ID, an application key and a bucket")
	}
	if cfg.APIURL == "" {
		cfg.APIURL = DefaultAPIURL
	}
	u, err := url.Parse(cfg.APIURL)
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
		return nil, fmt.Errorf("archive API URL %q is not an http(s) URL", cfg.APIURL)
	}
	cfg.APIURL = strings.TrimRight(cfg.APIURL, "/")
	return &Client{
		cfg:   cfg,
		http:  &http.Client{Timeout: requestTimeout},
		now:   time.Now,
		cache: map[rounds.Number]rounds.Frozen{},
	}, nil
}

// Round returns frozen round n, with its images as bucket keys. The bool is false, with a
// nil error, when the bucket has no such round yet.
func (c *Client) Round(ctx context.Context, n rounds.Number) (rounds.Frozen, bool, error) {
	c.cacheMu.Lock()
	f, ok := c.cache[n]
	c.cacheMu.Unlock()
	if ok {
		return f, true, nil
	}

	f, found, err := c.fetchRound(ctx, n)
	if err != nil || !found {
		return rounds.Frozen{}, false, err
	}
	c.cacheMu.Lock()
	if len(c.cache) < maxCached {
		c.cache[n] = f
	}
	c.cacheMu.Unlock()
	return f, true, nil
}

func (c *Client) fetchRound(ctx context.Context, n rounds.Number) (rounds.Frozen, bool, error) {
	resp, err := c.do(ctx, func(ctx context.Context, s session) (*http.Request, error) {
		req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.fileURL(s, fmt.Sprintf("rounds/%d.json", n)), nil)
		if err == nil {
			req.Header.Set("Authorization", s.token)
		}
		return req, err
	})
	if err != nil {
		return rounds.Frozen{}, false, fmt.Errorf("fetching round %d: %w", n, err)
	}
	defer func() { _ = resp.Body.Close() }() // a close error after the body is read changes nothing

	switch resp.StatusCode {
	case http.StatusOK:
	case http.StatusNotFound:
		_, _ = io.Copy(io.Discard, resp.Body)
		return rounds.Frozen{}, false, nil
	default:
		return rounds.Frozen{}, false, fmt.Errorf("fetching round %d: %w", n, statusError(resp))
	}

	var f rounds.Frozen
	if err := json.NewDecoder(io.LimitReader(resp.Body, maxRoundBytes)).Decode(&f); err != nil {
		return rounds.Frozen{}, false, fmt.Errorf("decoding round %d: %w", n, err)
	}
	if f.Number != n {
		return rounds.Frozen{}, false, fmt.Errorf("bucket file for round %d holds round %d", n, f.Number)
	}
	if err := f.Validate(); err != nil {
		return rounds.Frozen{}, false, fmt.Errorf("round %d: %w", n, err)
	}
	return f, true, nil
}

// ImageURL returns a URL that serves the image at key for at least a day. The bucket is
// private, so the URL carries a download token that covers only images/.
func (c *Client) ImageURL(ctx context.Context, key string) (string, error) {
	if !strings.HasPrefix(key, imagePrefix) {
		return "", fmt.Errorf("image key %q is outside %s", key, imagePrefix)
	}
	tok, err := c.downloadToken(ctx)
	if err != nil {
		return "", err
	}
	s, err := c.session(ctx)
	if err != nil {
		return "", err
	}
	return c.fileURL(s, key) + "?" + url.Values{"Authorization": {tok}}.Encode(), nil
}

func (c *Client) fileURL(s session, key string) string {
	return s.downloadURL + "/file/" + url.PathEscape(c.cfg.Bucket) + "/" + key
}

// downloadToken returns the cached download token, asking B2 for a new one when a day or
// less of its validity is left.
func (c *Client) downloadToken(ctx context.Context) (string, error) {
	c.authMu.Lock()
	if c.dl != nil && c.now().Before(c.dl.refreshAt) {
		tok := c.dl.token
		c.authMu.Unlock()
		return tok, nil
	}
	c.authMu.Unlock()

	resp, err := c.do(ctx, func(ctx context.Context, s session) (*http.Request, error) {
		payload, err := json.Marshal(map[string]any{
			"bucketId":               s.bucketID,
			"fileNamePrefix":         imagePrefix,
			"validDurationInSeconds": int(downloadTokenLifetime / time.Second),
		})
		if err != nil {
			return nil, err
		}
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, s.apiURL+"/b2api/v4/b2_get_download_authorization", bytes.NewReader(payload))
		if err == nil {
			req.Header.Set("Authorization", s.token)
			req.Header.Set("Content-Type", "application/json")
		}
		return req, err
	})
	if err != nil {
		return "", fmt.Errorf("getting download authorization: %w", err)
	}
	defer func() { _ = resp.Body.Close() }() // a close error after the body is read changes nothing
	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("getting download authorization: %w", statusError(resp))
	}
	var out struct {
		AuthorizationToken string `json:"authorizationToken"`
	}
	if err := json.NewDecoder(io.LimitReader(resp.Body, maxRoundBytes)).Decode(&out); err != nil || out.AuthorizationToken == "" {
		return "", errors.New("getting download authorization: response has no token")
	}
	c.authMu.Lock()
	c.dl = &downloadToken{token: out.AuthorizationToken, refreshAt: c.now().Add(downloadTokenRefresh)}
	c.authMu.Unlock()
	return out.AuthorizationToken, nil
}

// do sends the request that build makes, authorized with the current session. If B2 answers
// 401 it authorizes again once and retries, since the token may have been revoked or aged out.
func (c *Client) do(ctx context.Context, build func(context.Context, session) (*http.Request, error)) (*http.Response, error) {
	for attempt := 0; ; attempt++ {
		s, err := c.session(ctx)
		if err != nil {
			return nil, err
		}
		req, err := build(ctx, s)
		if err != nil {
			return nil, fmt.Errorf("building request: %w", err)
		}
		resp, err := c.http.Do(req)
		if err != nil {
			return nil, err
		}
		if resp.StatusCode != http.StatusUnauthorized || attempt > 0 {
			return resp, nil
		}
		_, _ = io.Copy(io.Discard, resp.Body)
		_ = resp.Body.Close() // the 401 body is not needed
		c.forget(s)
	}
}

// forget drops s if it is still the cached session, so the next call authorizes again.
func (c *Client) forget(s session) {
	c.authMu.Lock()
	defer c.authMu.Unlock()
	if c.sess != nil && c.sess.token == s.token {
		c.sess = nil
	}
}

// session returns the cached session, authorizing first if there is none or it is stale.
func (c *Client) session(ctx context.Context) (session, error) {
	c.authMu.Lock()
	defer c.authMu.Unlock()
	if c.sess != nil && c.now().Before(c.sess.expires) {
		return *c.sess, nil
	}
	s, err := c.authorize(ctx)
	if err != nil {
		return session{}, err
	}
	c.sess = &s
	return s, nil
}

// authorize calls b2_authorize_account (API v4).
func (c *Client) authorize(ctx context.Context) (session, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.cfg.APIURL+"/b2api/v4/b2_authorize_account", nil)
	if err != nil {
		return session{}, fmt.Errorf("building authorize request: %w", err)
	}
	req.SetBasicAuth(c.cfg.KeyID, c.cfg.Key)
	resp, err := c.http.Do(req)
	if err != nil {
		return session{}, fmt.Errorf("authorizing: %w", err)
	}
	defer func() { _ = resp.Body.Close() }() // a close error after the body is read changes nothing
	if resp.StatusCode != http.StatusOK {
		return session{}, fmt.Errorf("authorizing: %w", statusError(resp))
	}
	var out struct {
		AuthorizationToken string `json:"authorizationToken"`
		APIInfo            struct {
			StorageAPI struct {
				APIURL      string `json:"apiUrl"`
				DownloadURL string `json:"downloadUrl"`
				Allowed     struct {
					Buckets []struct {
						ID   string  `json:"id"`
						Name *string `json:"name"`
					} `json:"buckets"`
				} `json:"allowed"`
			} `json:"storageApi"`
		} `json:"apiInfo"`
	}
	if err := json.NewDecoder(io.LimitReader(resp.Body, maxRoundBytes)).Decode(&out); err != nil {
		return session{}, fmt.Errorf("decoding authorize response: %w", err)
	}
	api := out.APIInfo.StorageAPI
	if out.AuthorizationToken == "" || api.APIURL == "" || api.DownloadURL == "" {
		return session{}, errors.New("authorize response is missing the token or URLs")
	}
	// A key scoped to one bucket lists it, and its name may be null.
	var bucketID string
	for _, b := range api.Allowed.Buckets {
		if (b.Name != nil && *b.Name == c.cfg.Bucket) || (b.Name == nil && len(api.Allowed.Buckets) == 1) {
			bucketID = b.ID
		}
	}
	if bucketID == "" {
		return session{}, fmt.Errorf("the key is not scoped to bucket %q", c.cfg.Bucket)
	}
	return session{
		token:       out.AuthorizationToken,
		apiURL:      strings.TrimRight(api.APIURL, "/"),
		downloadURL: strings.TrimRight(api.DownloadURL, "/"),
		bucketID:    bucketID,
		expires:     c.now().Add(sessionLifetime),
	}, nil
}

// statusError describes a failed B2 response with its code, which B2 puts in the JSON body.
func statusError(resp *http.Response) error {
	var body struct {
		Code string `json:"code"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 4096)).Decode(&body) // the status alone is enough if the body isn't JSON
	if body.Code != "" {
		return fmt.Errorf("unexpected HTTP status %d (%s)", resp.StatusCode, body.Code)
	}
	return fmt.Errorf("unexpected HTTP status %d", resp.StatusCode)
}
