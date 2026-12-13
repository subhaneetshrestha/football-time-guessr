# Round archive

The round archive lets a client list past daily rounds and replay one by number. `GET /rounds/archive` lists the past rounds newest first, and `GET /rounds/{number}` serves one past round in the same shape as `GET /rounds/daily`.

## Sub-features

- `archive-list` returns `200` with `{"rounds":[...]}`, newest first. The list is `[]` until round 2 starts.
- `round-ok` returns `200` with the round body, whose `number` equals the requested number.
- `round-missing` returns `404` with `{"error":"round not found"}` for a number below 1, today's number, or a future number.
- `round-invalid` returns `400` with `{"error":"invalid round number"}` for a non-integer.
- `daily-number` returns `number` right after `date` in `GET /rounds/daily`.

## How to get to it (user POV)

- Request `GET <url>/rounds/archive`, then `GET <url>/rounds/<number>` for a number in the list.

## Driving it with curl

Preconditions:

- `verify-api.ps1 doctor -RunId <id>` reports all `OK`.
- `$url` and `$ev = 'apps/api/.verify/evidence/<id>'` are set.
- Round 1 is played on `2026-12-14` (UTC). Before that day the archive is empty and every number returns `404`. The server uses the real clock, so past rounds can be driven only from that day on.

- **Daily.** Run `curl.exe -sS -i "$url/rounds/daily" -o "$ev/round-archive-daily.txt" -w "%{http_code}"`. It prints `200` and the body starts `{"date":"...","number":...`.
- **List.** Run `curl.exe -sS -i "$url/rounds/archive" -o "$ev/round-archive-list.txt" -w "%{http_code}"`. It prints `200` with `Access-Control-Allow-Origin: *`. Before round 2 the body is `{"rounds":[]}`.
- **Past round.** From the day of round 3 on, run `curl.exe -sS -i "$url/rounds/1" -o "$ev/round-archive-one.txt"`. The body has `"number":1` and `"date":"2026-12-14"`.
- **Missing.** Run `curl.exe -sS -i "$url/rounds/0" -o "$ev/round-archive-zero.txt" -w "%{http_code}"`. It prints `404`.
- **Invalid.** Run `curl.exe -sS -i "$url/rounds/abc" -o "$ev/round-archive-abc.txt" -w "%{http_code}"`. It prints `400`.

## Gotchas

- `/rounds/daily` and `/rounds/archive` are literal routes and win over `/rounds/{number}`.
- Today's number is never served by `/rounds/{number}`. A request for it returns `404`.
- A catalog rebuild changes the round computed for a number. See `docs/daily-round.md`.
