# Local development

Run the API against a local Postgres 18 in Docker, the same major version as the Koyeb database. Run every command from `apps/api`.

## Prerequisites

- Go, the version in `go.mod`.
- Docker Desktop, running.

## Start the database

```sh
docker compose up -d --wait
```

`compose.yaml` starts `postgres:18-alpine` on `127.0.0.1:5432` with user, password, and database all set to `ftg`. Data persists in the `pg18-data` volume.

| Task | Command |
| --- | --- |
| Stop, keep data | `docker compose down` |
| Stop, delete data | `docker compose down -v` |
| Open `psql` | `docker compose exec db psql -U ftg -d ftg` |

## Run the API

The API reads environment variables only and doesn't load `.env` files. `.env.example` lists the local values.

PowerShell:

```powershell
$env:DATABASE_URL = 'postgres://ftg:ftg@localhost:5432/ftg?sslmode=disable'
go run ./cmd/api
```

Git Bash:

```sh
DATABASE_URL='postgres://ftg:ftg@localhost:5432/ftg?sslmode=disable' go run ./cmd/api
```

Then check it:

```sh
curl http://localhost:8080/healthz   # {"status":"ok"}
curl http://localhost:8080/readyz    # {"database":"ok","status":"ok"}
```

Without `DATABASE_URL` the API still starts, logs a warning, and `/readyz` returns 503 `not configured`.

## Run the database test

`TestNewPoolConnects` in `cmd/api` connects to a real Postgres. It's skipped unless `TEST_DATABASE_URL` is set. CI sets it against a Postgres service container.

PowerShell:

```powershell
$env:TEST_DATABASE_URL = 'postgres://ftg:ftg@localhost:5432/ftg?sslmode=disable'
go test ./...
```

Git Bash:

```sh
TEST_DATABASE_URL='postgres://ftg:ftg@localhost:5432/ftg?sslmode=disable' go test ./...
```

## Local and Koyeb differences

| | Local | Koyeb |
| --- | --- | --- |
| TLS | `sslmode=disable` | `sslmode=require` |
| Sleep | Never | Sleeps after 5 idle minutes; 5 compute hours a month |
| Connection string | `.env.example` | Koyeb secret `database-url` |
