---
name: verify
description: Drive the real football-time-guessr Go API (apps/api) over HTTP to prove an endpoint works. Launches an isolated build on 127.0.0.1, checks it, captures request/response evidence, and tears it down. Use after changing anything in apps/api, or when asked to verify, run, or smoke-test the API.
---

# Verify the API (`apps/api`)

The API is a Go `net/http` server. Users (the web and mobile apps) reach it only over HTTP, so drive it only over HTTP. Don't call Go functions, and don't treat `go test` as proof.

All commands below run from the repo root in `pwsh`. `$V` is the helper:

```powershell
$V = 'apps/api/.claude/skills/verify/scripts/verify-api.ps1'
```

## Launch

```powershell
pwsh -NoProfile -File $V launch -RunId <id>
```

- Builds `./cmd/api` into `apps/api/.verify/runs/<id>/api.exe`.
- Starts it with `HOST=127.0.0.1` and a free `PORT`. Binding to loopback avoids Windows Firewall prompts.
- Polls `GET /healthz` for up to 20 s.
- Prints `READY <url> pid=<pid>` and `EVIDENCE <dir>` when usable.
- `DATABASE_URL` is optional. Without it the API runs with no database and `/readyz` returns 503 `not configured`. No seed data or auth exists, so no other setup is needed.

The base URL for later commands is in the run's state file:

```powershell
$url = (Get-Content apps/api/.verify/runs/<id>/state.json | ConvertFrom-Json).url
```

If launch fails, read `apps/api/.verify/runs/<id>/stderr.log` (slog writes there), then run `stop` before retrying.

## Isolation

Each `-RunId` gets its own binary, port, logs, and evidence directory, so runs can go side by side. `launch` refuses a `RunId` that already has state. Never drive an API you didn't launch, such as a developer's `go run` on `:8080`.

## Doctor

Run this first whenever something looks off. It changes nothing.

```powershell
pwsh -NoProfile -File $V doctor -RunId <id>
```

It checks four things. Exit code 1 means at least one `FAIL` line.

- The process tree this run started is alive (its root PID and start time match launch).
- This run's `api.exe`, inside that tree, owns the listening port.
- `/healthz` returns `{"status":"ok"}`.
- The binary is newer than every `.go`, `go.mod` and `go.sum` file.

On a stale-binary `FAIL`, run `stop`, then `launch` again so you test the code you changed.

## Drive

Use `curl.exe` (not the PowerShell `curl` alias) and write responses straight to the evidence directory:

```powershell
$ev = 'apps/api/.verify/evidence/<id>'
curl.exe -sS -i "$url/<path>" -o "$ev/<feature>-<step>.txt" -w "%{http_code}`n"
curl.exe -sS -i -X POST "$url/<path>" -H 'Content-Type: application/json' --data-binary '@body.json' -o "$ev/<feature>-<step>.txt"
```

- `-i` keeps the status line and headers in the file.
- Routes use Go method patterns (`"GET /healthz"` in `internal/httpapi/router.go`), so a wrong method returns `405` with an `Allow` header, not `404`.
- Feature recipes are in [features/README.md](features/README.md).

## Evidence

- Proof lives in `apps/api/.verify/evidence/<id>/`. It's gitignored and `stop` never deletes it.
- For each step, save the full response (status, headers, body) as `<feature>-<step>.txt`. `stop` adds the server's `stdout.log` and `stderr.log`.
- Capture the request you sent along with the response, and include at least one negative case (wrong method, bad input) for each feature.
- When an endpoint mutates state, prove it with a second read-only request, not just the write's response.
- Exercise the real route. Don't add test-only endpoints or flags to get a pass.

## Cleanup

```powershell
pwsh -NoProfile -File $V stop -RunId <id>
```

`stop` does three things:

- Kills this run's process tree with `taskkill /T`, and only if the root's start time matches launch. The root is a hidden `cmd.exe` wrapper that writes the logs and runs `api.exe`. The wrapper starts through ShellExecute so the server inherits none of the caller's handles, which means piping or capturing `launch` output returns as soon as it prints `READY`.
- Copies the logs into the evidence directory.
- Deletes `apps/api/.verify/runs/<id>/`.

It never touches the evidence. Run it after every run, failed or not. Never kill by process name.
