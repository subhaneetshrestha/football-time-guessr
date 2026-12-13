# CLAUDE.md (Go API)

This file adds Go rules on top of the repo-root `CLAUDE.md`. Run every command from `apps/api`.

## Build & Verification Commands

Always run these before finishing a task:

- **Format & Imports:** `gofmt -s -w .` (or `goimports -w .` when installed)
- **Vet & Static Analysis:** `go vet ./...` and `golangci-lint run` (if installed)
- **Test (with race detector):** `go test -race -v ./...`
- **Build:** `go build ./...`

Tool notes:

- `golangci-lint` (v2, via scoop) uses `.golangci.yml`. That file adds `errorlint`, `noctx`, `contextcheck` and `bodyclose` to the defaults, and checks `gofmt -s` and `goimports` formatting. Fix findings rather than adding `//nolint`.
- `goimports` is installed with `go install` into the current mise Go version's bin directory. After a Go upgrade it disappears; reinstall it with `go install golang.org/x/tools/cmd/goimports@latest`.
- `go test -race` needs cgo and a C compiler. The Windows dev machine has neither (`CGO_ENABLED=0`, no gcc or clang), so `-race` fails there with "-race requires cgo". Run `go test -v ./...` locally, say that the race detector didn't run, and rely on CI (`.github/workflows/api.yml`), which runs `-race` on Linux. Don't report race-free results you didn't get.

## Core Philosophy: Tight-Knit Idiomatic Go

- **Simplicity over cleverness:** Write clear, boring, readable Go. Prefer explicit control flow over magic or heavy reflection.
- **Accept interfaces, return structs:** Define small interfaces (1–3 methods) in the *consumer* package, not the producer package.
- **Avoid premature abstraction:** Don't create layers, wrappers, or generic helpers until there are at least three concrete duplicates.
- **Zero-value usefulness:** Design structs so their zero values are valid and ready to use without mandatory constructors where possible.

## Project Structure & Naming

- Keep packages focused by domain or responsibility, not by technical layer (avoid `models/`, `controllers/`, `utils/`).
- Avoid `common`, `shared`, or `helpers` packages. Put functions where they're used.
- Use short, contextual variable names in small scopes (`ctx`, `err`, `req`, `r`, `w`) and descriptive names for exported types and wider scopes.
- Follow standard Go initialisms (`userID`, `httpClient`, `parseJSON`, not `userId` or `parseJson`).

Current layout:

- `cmd/api/main.go` is the process entry. It reads `HOST`, `PORT`, and optional `DATABASE_URL`, and shuts down gracefully. It also installs the `slog` default: JSON lines with `source` on stdout, or text with `LOG_FORMAT=text`, at `LOG_LEVEL` (`debug|info|warn|error`, default `info`). The Postgres pool is lazy and tuned for Koyeb's free database; see `docs/deploy-koyeb.md`. Local Postgres runs from `compose.yaml` (`docs/local-dev.md`); set `TEST_DATABASE_URL` to run `TestNewPoolConnects`.
- `internal/httpapi` owns routing. `NewRouter()` registers handlers with Go 1.22+ method patterns (`"GET /healthz"`). `internal/httpapi/logging.go` wraps the mux: it sets `X-Request-Id`, logs one `request` line per request (`/healthz` at DEBUG), and recovers panics into a logged 500. Log in handlers with `slog.*Context(r.Context(), ...)` so lines carry `request_id`. Keep the database out of `/healthz`: Koyeb probes it every 60 s and the free database has 5 compute hours a month. `/readyz` is the on-demand database check.
- `cmd/rotate` freezes rounds and copies their images into a directory that the `rotate` workflow uploads to the private B2 bucket. `internal/archive` reads frozen rounds from that bucket and signs image URLs, using `B2_KEY_ID`, `B2_APPLICATION_KEY` and `B2_BUCKET`. Without them the API serves rounds from the catalog only. See `docs/archive.md`.
- Add domain packages under `internal/<domain>` (for example `internal/rounds`), not new technical layers.

## Error Handling

- **Never ignore errors:** Handle every error explicitly, or assign it to `_` with a brief comment explaining why.
- **Wrap with context:** Use `fmt.Errorf("doing action %s: %w", id, err)` to add context. Don't capitalize the message or end it with punctuation.
- **Sentinel & custom errors:** Use `errors.Is` and `errors.As` for inspection. Never compare `err.Error()` strings.
- **Guard clauses:** Handle errors early and return, keeping the happy path unindented on the left.

## Concurrency & Context

- Pass `context.Context` as the **first parameter** (`ctx context.Context`) of any I/O, network, or long-running function. Never store `ctx` inside a struct. In HTTP handlers, use `r.Context()`.
- **Bounded concurrency:** Never spawn an unbounded number of goroutines. Make sure every goroutine has a clear exit condition via `ctx.Done()` or channel closure.
- Use `errgroup.WithContext` when coordinating parallel tasks that can fail. It lives in `golang.org/x/sync`, an external module, so adding it needs approval under the dependency rule below.

## Dependencies & Standard Library

- **Prefer the standard library:** Exhaust `net/http`, `encoding/json`, `slices`, `maps`, `slog`, and `cmp` before reaching for third-party packages.
- Don't add external dependencies to `go.mod` without explicit approval. Approved so far: `github.com/jackc/pgx/v5` (Postgres).

## Testing Standards

- Write **table-driven tests** (`[]struct{ name string; ... }`) with `t.Run(tc.name, ...)` for functions with multiple cases.
- Test behavior through exported APIs rather than internal unexported state. For HTTP, drive `NewRouter()` with `httptest`.
- Use `t.Helper()` in test helper functions and `t.Cleanup()` for resource teardown.
- Use standard `testing` assertions (`if got != want`), since `testify` isn't in `go.mod`.
- To prove behavior over real HTTP, use the `verify` skill in `.claude/skills/verify/`.

## Agent Workflow Rules

1. **Plan before editing:** For multi-file changes, briefly state the files you'll touch and the interfaces involved before writing code.
2. **Keep diffs minimal:** Don't refactor or reformat unrelated code outside the scope of the request.
3. **Verify compilation & tests:** Never consider a task done until `go vet ./...` and `go test -race ./...` pass cleanly. Where `-race` can't run (see above), run `go test ./...` and report that the race detector was skipped.
