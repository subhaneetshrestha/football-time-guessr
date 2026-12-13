# Deploy to Koyeb (free tier)

The API runs as one Koyeb web service built from `apps/api/Dockerfile`. A Koyeb managed Postgres database sits next to it. Both use the free tier.

The API doesn't use the database yet. This page covers how to create and wire it so the first feature that needs storage can use it.

## Free-tier limits that shape the setup

| Resource | Limit | What it means here |
| --- | --- | --- |
| Web service | One free instance per organization: 0.1 vCPU, 512 MB RAM, 2 GB disk. Frankfurt or Washington, D.C. only. No volumes, no custom scaling. | Keep the binary small and stateless. |
| Scale to zero | The service sleeps after 1 hour without traffic. The next request wakes it in about 1 to 5 seconds. HTTP/2 requests can't wake it. | The first daily request after a quiet hour is slow. Clients need a timeout of more than 5 s. |
| Postgres | `free` instance: 0.25 vCPU, 1 GB RAM, 1 GB storage, **5 compute hours per month**. Sleeps after 5 minutes without queries. About 112 connections. | Every query wakes the database for at least 5 minutes, so 5 hours is roughly 60 wake-ups a month. See [Keep the database asleep](#keep-the-database-asleep). |
| Shutdown | SIGTERM, then 30 s, then SIGKILL. | `cmd/api` drains in at most 10 s, so it finishes inside the grace period. |

Put the service and the database in the **same region**. Both are free in Frankfurt and Washington, D.C. This guide uses Frankfurt.

Source: [Instances](https://www.koyeb.com/docs/reference/instances), [Scale to zero](https://www.koyeb.com/docs/run-and-scale/scale-to-zero), [Databases](https://www.koyeb.com/docs/databases).

## Why the Dockerfile builder

Koyeb's Go buildpack reads the Go version from `go.mod`, but its docs don't confirm Go 1.27 support, how to pick the `./cmd/api` main package, or where the binary ends up. The Dockerfile pins all three:

- `golang:1.27-alpine` builds a static binary (`CGO_ENABLED=0`). The photo catalog is embedded with `go:embed`, so the binary is the whole app.
- `distroless/static:nonroot` runs it as a non-root user with no shell.
- `PORT=8000` matches the exposed port. Koyeb also sets `PORT` itself.

When you change the `go` line in `go.mod`, change the `FROM golang:` tag too. CI builds the image on every API pull request, so a broken Dockerfile fails there before Koyeb sees it.

## Create the database

1. In the Koyeb control panel, go to **Databases** > **Create Database Service**.
2. Pick the **Free** instance and the region you'll use for the service (Frankfurt).
3. Pick Postgres version 16. The docs list 14 to 17 on the create form, but their limitations section only lists 14 to 16.
4. Keep the default database name (`koyebdb`) and role, or rename them.
5. Open the database's **Connection Details** tab and copy the connection string. It looks like `postgres://<role>:<password>@<host>.<region>.pg.koyeb.app/koyebdb`.
6. Go to **Secrets** > **Create Secret**. Name it `database-url` and paste the connection string with `?sslmode=require` added to the end.

## Create the web service

1. Go to **Create Web Service** > **GitHub** and pick this repository, branch `main`.
2. **Builder:** Dockerfile.
   - **Work directory:** override it to `apps/api`. Only that directory is in the build, and it's the Docker build context.
   - **Dockerfile location:** `Dockerfile` (relative to the work directory).
3. **Instance:** Free. **Region:** the database's region.
4. **Environment variables:**
   - `DATABASE_URL` = `{{ secret.database-url }}`. The app ignores it until a feature uses the database.
5. **Exposed ports:** `8000`, protocol HTTP, path `/`.
6. **Health checks:** change the port 8000 check from TCP to HTTP with path `/healthz`. Keep the defaults for grace period (5 s), interval (60 s), and restart limit (3).
7. Deploy. When it's healthy, check `https://<app>-<org>.koyeb.app/healthz` returns `{"status":"ok"}`, and `/rounds/daily` returns a round.

The CLI equivalent:

```sh
koyeb app init football-time-guessr-api \
  --git github.com/<owner>/football-time-guessr \
  --git-branch main \
  --git-workdir apps/api \
  --git-builder docker \
  --git-docker-dockerfile Dockerfile \
  --instance-type free \
  --regions fra \
  --ports 8000:http \
  --routes /:8000 \
  --checks 8000:http:/healthz \
  --env 'DATABASE_URL={{ secret.database-url }}'
```

## Autodeploy

Koyeb redeploys on every push to `main`. It has no path allowlist, only `.koyebignore` at the repo root: a push redeploys unless every changed file matches a pattern there. That file lists everything outside the API's runtime code, so web, mobile, and docs changes don't rebuild the API. Add new top-level folders to it.

## Keep the database asleep

The free database has 5 compute hours a month. When the API starts using it:

- **Don't touch the database in `/healthz`.** Koyeb calls it every 60 s, which would keep the database awake and use up the month in about 5 hours.
- **Don't ping the database at startup or on a timer.** Connect lazily, on the first request that needs it.
- **Let idle connections close.** Set the pool's maximum idle time below 5 minutes. With `pgxpool`, set `MaxConnIdleTime` and `MinConns = 0`. An idle open connection doesn't wake the database by itself, but a pool health check does.
- **Keep the pool small.** 0.1 vCPU can't use many connections. 2 to 4 is plenty.
- **Cache reads that change once a day,** like the daily round, in memory so most requests never reach Postgres.

Adding a Postgres driver such as `github.com/jackc/pgx/v5` is a new dependency in `go.mod`, which needs approval (see `apps/api/CLAUDE.md`).
