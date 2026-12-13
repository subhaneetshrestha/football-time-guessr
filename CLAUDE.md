# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository shape

Monorepo with three independent apps under `apps/`. There is no root package manager, workspace tool, or shared build: each app has its own manifest and lockfile, and every command runs from inside that app's directory.

| Path          | Stack                                                        |
| ------------- | ------------------------------------------------------------ |
| `apps/web`    | Angular 22, pnpm, Tailwind CSS v4 + SCSS, standalone + zoneless + OnPush, no SSR, Vitest, angular-eslint |
| `apps/mobile` | Flutter 3.50 (Android + iOS only), Dart package `football_time_guessr` |
| `apps/api`    | Go 1.27, standard library `net/http`, `pgx` for Postgres, module `football-time-guessr/api` |

The apps don't share code yet. When the web or mobile app starts calling the API, the HTTP contract in `apps/api` is the only coupling point.

## Commands

### Web (`apps/web`)
```sh
pnpm install
pnpm start                                   # dev server, http://localhost:4200
pnpm build                                   # output: dist/web
pnpm test --watch=false                      # all unit tests
pnpm test --watch=false --include src/app/app.spec.ts   # one file
pnpm test --watch=false --filter "^App"      # by suite/test name regex
pnpm lint                                    # angular-eslint (eslint.config.js)
pnpm exec prettier --check .                 # formatting (printWidth 100, single quotes)
```
Pass `--watch=false` to tests in non-interactive shells.

### API (`apps/api`)
```sh
docker compose up -d --wait                  # local Postgres 18 (see apps/api/docs/local-dev.md)
go run ./cmd/api                             # listens on :8080; env PORT, HOST (default all interfaces)
go test ./...
go test ./internal/httpapi -run TestHealth   # single test
go vet ./... && gofmt -l .
```

### Mobile (`apps/mobile`)
```sh
flutter pub get
flutter run
flutter test
flutter test test/widget_test.dart --plain-name "Counter increments smoke test"   # single test
flutter analyze                              # flutter_lints; android/ and ios/ excluded
```
Flutter is installed via scoop (`~/scoop/apps/flutter/current/bin`). A shell started before the install may not have it on PATH.

## Architecture

### API
Go conventions (idiomatic style, error handling, context, testing, verification commands) are in `apps/api/CLAUDE.md`. Follow them for any change under `apps/api`.

- `cmd/api/main.go`: process entry. It reads `HOST`, `PORT`, and optional `DATABASE_URL` (a lazy `pgxpool` pool), builds the `http.Server`, and shuts down gracefully on SIGINT/SIGTERM. It also sets up `slog` JSON logging (`LOG_LEVEL`, `LOG_FORMAT=text`).
- `internal/httpapi`: all routing. `NewRouter()` returns a `http.ServeMux` using Go 1.22+ method patterns (`"GET /healthz"`). `/healthz` never touches the database; `/readyz` pings it. A logging middleware there adds `X-Request-Id`, one access-log line per request, and panic recovery (spec: `docs/telemetry.md`). Register new endpoints there. Tests drive `NewRouter()` through `httptest` without starting a server.

### Web
Angular conventions (declarative style, signals, OnPush, folder layout) are in `apps/web/CLAUDE.md`. Follow them for any change under `apps/web`.

Standalone-component Angular app without zone.js. Global providers live in `src/app/app.config.ts` and routes in `src/app/app.routes.ts`. Generated files use the 2025 naming style (`app.ts`, not `app.component.ts`).

### Mobile
Flutter conventions (feature-first layout, layering, sealed UI states, verification commands) are in `apps/mobile/CLAUDE.md`. Follow them for any change under `apps/mobile`.

Feature-first app with the entry point at `lib/main.dart`. `lib/features/daily_round` plays the daily round against the API. `lib/features/reminders` schedules local notifications for the next round at a time the player picks. There is no push server, which keeps the app F-Droid compatible. The `android/` and `ios/` folders are generated platform shells.

## Checks

- **`main` is protected** (GitHub ruleset "Protect main"): no direct pushes, force pushes, or deletion, with no bypass. Work on a branch, push it, and open a pull request with `gh pr create`. Merging needs no approvals.

- **Pre-commit hook:** `.githooks/pre-commit` runs `apps/web` lint and the Prettier check when a commit touches `apps/web`. Enable it once per clone with `git config core.hooksPath .githooks`. Don't bypass it with `--no-verify`; fix the failure.
- **CI:**
  - `.github/workflows/web.yml` runs lint, the Prettier check, unit tests, and the production build for changes under `apps/web` (Node 26).
  - `.github/workflows/api.yml` runs golangci-lint, `go vet`, `go test -race` (with a Postgres 18 service container), and `go build`, then builds and smoke-tests the Docker image, for changes under `apps/api`. On `main` it then deploys to Koyeb through the `production` environment (secret `FTG_KOYEB_API_TOKEN`); see `apps/api/docs/deploy-koyeb.md`.
  - `.github/workflows/mobile.yml` runs format, analyze and tests on pull requests, and builds the release APK on `main` (see `apps/mobile/CLAUDE.md`).

## Conventions

- `.gitattributes` stores text files with LF endings (`.bat`/`.cmd`/`.ps1` keep CRLF). The CRLF-to-LF warnings git prints on Windows are expected.
- `.editorconfig` at the root sets 2-space indent, with tabs for Go. `apps/web` has its own `.editorconfig` and `.prettierrc`.
- Placeholders to confirm before release: the Flutter org `com.footballtimeguessr` (sets the Android applicationId and iOS bundle id) and the Go module path.
