# Health check

The health check lets a client or load balancer confirm the API process is up and serving HTTP. It answers `GET /healthz` with a JSON status and rejects other methods.

## Sub-features

- `health-ok` returns `200` with `Content-Type: application/json` and body `{"status":"ok"}`.
- `health-method` returns `405 Method Not Allowed` for non-GET methods.

## How to get to it (user POV)

- Request `GET <url>/healthz` from any HTTP client.

## Driving it with curl

Preconditions:

- `verify-api.ps1 doctor -RunId <id>` reports all `OK`.
- `$url` and `$ev = 'apps/api/.verify/evidence/<id>'` are set.

- **Healthy response.** Run `curl.exe -sS -i "$url/healthz" -o "$ev/health-get.txt" -w "%{http_code}"`. It prints `200`, and the file contains `HTTP/1.1 200 OK`, `Content-Type: application/json`, and the body `{"status":"ok"}`.
- **Wrong method.** Run `curl.exe -sS -i -X POST "$url/healthz" -o "$ev/health-post.txt" -w "%{http_code}"`. It prints `405`, and the file contains `HTTP/1.1 405 Method Not Allowed` with an `Allow` header that lists `GET`.
- **Proof.** Keep `health-get.txt` and `health-post.txt`. After `stop`, `stderr.log` in the same directory shows the `api listening` line with the run's address.

## Gotchas

- `/healthz` also answers `HEAD`, because Go's `GET` pattern covers `HEAD`. Use `POST` for the negative case.
- A `200` from `:8080` may be a developer's own server, not this run. Always use the `$url` from the run's state file.
- The body ends with a newline from `json.Encoder`. Compare it trimmed.
