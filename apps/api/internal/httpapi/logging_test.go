package httpapi

import (
	"bytes"
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// captureLogs routes slog.Default to a buffer at DEBUG for the test. It swaps the global
// default, so tests that call it must not run in parallel. NewRouter keeps its signature
// because the middleware logs through slog.Default, the same logger main installs.
func captureLogs(t *testing.T) func() []map[string]any {
	t.Helper()
	var buf bytes.Buffer
	prev := slog.Default()
	slog.SetDefault(slog.New(NewRequestIDHandler(slog.NewJSONHandler(&buf, &slog.HandlerOptions{Level: slog.LevelDebug}))))
	t.Cleanup(func() { slog.SetDefault(prev) })
	return func() []map[string]any {
		t.Helper()
		var lines []map[string]any
		for _, l := range strings.Split(strings.TrimSpace(buf.String()), "\n") {
			if l == "" {
				continue
			}
			var m map[string]any
			if err := json.Unmarshal([]byte(l), &m); err != nil {
				t.Fatalf("log line %q: %v", l, err)
			}
			lines = append(lines, m)
		}
		return lines
	}
}

func TestRequestID(t *testing.T) {
	tests := []struct {
		name     string
		incoming string
		wantSame bool
	}{
		{"no header generates one", "", false},
		{"valid id is echoed", "abc-123_XYZ", true},
		{"id with bad characters is replaced", "bad id\"{}", false},
		{"too long id is replaced", strings.Repeat("a", 65), false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			logs := captureLogs(t)
			rec := httptest.NewRecorder()
			req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/rounds/daily", nil)
			if tc.incoming != "" {
				req.Header.Set("X-Request-Id", tc.incoming)
			}
			newTestRouter(t).ServeHTTP(rec, req)

			got := rec.Header().Get("X-Request-Id")
			if got == "" {
				t.Fatal("missing X-Request-Id")
			}
			if (got == tc.incoming) != tc.wantSame {
				t.Errorf("X-Request-Id = %q, incoming %q, wantSame %v", got, tc.incoming, tc.wantSame)
			}
			if !tc.wantSame && !validRequestID(got) {
				t.Errorf("generated id %q is not a valid token", got)
			}
			if h := rec.Header().Get("Access-Control-Expose-Headers"); h != "X-Request-Id" {
				t.Errorf("Access-Control-Expose-Headers = %q", h)
			}
			lines := logs()
			if len(lines) != 1 || lines[0]["request_id"] != got {
				t.Errorf("log lines = %v, want one with request_id %q", lines, got)
			}
		})
	}
}

func TestAccessLog(t *testing.T) {
	tests := []struct {
		name       string
		method     string
		path       string
		wantStatus int
		wantLevel  string
		wantRoute  string
	}{
		{"ok logs info", http.MethodGet, "/rounds/daily", 200, "INFO", "GET /rounds/daily"},
		{"healthz logs debug", http.MethodGet, "/healthz", 200, "DEBUG", "GET /healthz"},
		{"unknown path logs warn", http.MethodGet, "/nope", 404, "WARN", ""},
		{"wrong method logs warn", http.MethodPost, "/rounds/daily", 405, "WARN", ""},
		{"unavailable logs error", http.MethodGet, "/readyz", 503, "ERROR", "GET /readyz"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			logs := captureLogs(t)
			rec := httptest.NewRecorder()
			req := httptest.NewRequestWithContext(t.Context(), tc.method, tc.path, nil)
			newTestRouter(t).ServeHTTP(rec, req)

			lines := logs()
			if len(lines) != 1 {
				t.Fatalf("got %d log lines, want 1: %v", len(lines), lines)
			}
			l := lines[0]
			if l["msg"] != "request" || l["level"] != tc.wantLevel || l["route"] != tc.wantRoute ||
				l["method"] != tc.method || l["path"] != tc.path || l["status"] != float64(tc.wantStatus) {
				t.Errorf("log = %v", l)
			}
			if got, want := l["bytes"], float64(rec.Body.Len()); got != want {
				t.Errorf("bytes = %v, want %v", got, want)
			}
			if _, ok := l["duration_ms"]; !ok {
				t.Error("missing duration_ms")
			}
		})
	}
}

func TestPanicRecovery(t *testing.T) {
	tests := []struct {
		name      string
		handler   http.HandlerFunc
		wantCode  int
		wantBody  string
		wantPanic bool
	}{
		{"panic before write", func(http.ResponseWriter, *http.Request) { panic("boom") }, 500, `{"error":"internal error"}`, true},
		{"panic after write keeps status", func(w http.ResponseWriter, _ *http.Request) {
			w.WriteHeader(http.StatusTeapot)
			panic("late")
		}, http.StatusTeapot, "", true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			logs := captureLogs(t)
			mux := http.NewServeMux()
			mux.HandleFunc("GET /boom", tc.handler)
			rec := httptest.NewRecorder()
			req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/boom", nil)
			withLogging(mux).ServeHTTP(rec, req)

			if rec.Code != tc.wantCode {
				t.Errorf("status = %d, want %d", rec.Code, tc.wantCode)
			}
			if body := strings.TrimSpace(rec.Body.String()); body != tc.wantBody {
				t.Errorf("body = %q, want %q", body, tc.wantBody)
			}
			lines := logs()
			if len(lines) != 2 {
				t.Fatalf("got %d log lines, want panic + request: %v", len(lines), lines)
			}
			p := lines[0]
			if p["msg"] != "panic" || p["level"] != "ERROR" || p["request_id"] != rec.Header().Get("X-Request-Id") {
				t.Errorf("panic log = %v", p)
			}
			if stack, _ := p["stack"].(string); !strings.Contains(stack, "goroutine") {
				t.Errorf("stack = %q", stack)
			}
			if lines[1]["msg"] != "request" || lines[1]["status"] != float64(tc.wantCode) {
				t.Errorf("request log = %v", lines[1])
			}
		})
	}
}

func TestAbortHandlerRepanics(t *testing.T) {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /abort", func(http.ResponseWriter, *http.Request) { panic(http.ErrAbortHandler) })
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/abort", nil)
	defer func() {
		p := recover()
		if err, ok := p.(error); !ok || !errors.Is(err, http.ErrAbortHandler) {
			t.Errorf("recovered %v, want http.ErrAbortHandler", p)
		}
	}()
	withLogging(mux).ServeHTTP(httptest.NewRecorder(), req)
}
