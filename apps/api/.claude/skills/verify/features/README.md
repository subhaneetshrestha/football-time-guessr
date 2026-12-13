# API verification map

This directory is the maintained source for verifying the user-facing behavior of the football-time-guessr API. Read this index before driving the API, then use the matching feature file as the recipe.

## Baseline preconditions

- An instance launched by `verify-api.ps1 launch -RunId <id>`, with `doctor -RunId <id>` all `OK`.
- `$url` read from `apps/api/.verify/runs/<id>/state.json`.
- No database is needed. Without `DATABASE_URL`, `/readyz` returns 503 `not configured`; that is the expected local result. No seed data or credentials exist yet.
- Never drive an instance this run did not launch.

## Driving conventions

- Send every request with `curl.exe -sS -i` and save the output to `apps/api/.verify/evidence/<id>/<feature>-<step>.txt`.
- Treat paths, methods, and JSON bodies in recipes as literal.
- Read back state through a second, read-only request after any mutation.

## Proof and skip reporting

- Proof is the saved status line, headers, and body of each request, plus the server logs `stop` copies.
- Include at least one negative case per feature.
- Report an unreachable path with the attempted command and the unmet precondition. Do not report it as verified through a different path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the behavior a client sees. It then uses exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with curl`, and `Gotchas`.

## Features

- [Health check](./health.md) covers `GET /healthz` and the method guard on that route.
- [Round archive](./round-archive.md) covers `GET /rounds/daily`, `GET /rounds/archive` and `GET /rounds/{number}`.
