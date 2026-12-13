# Deploy to Koyeb (free tier)

The API runs as one Koyeb web service built from `apps/api/Dockerfile`. A Koyeb managed Postgres database sits next to it. Both use the free tier.

`cmd/api` connects to the database through `DATABASE_URL` with a `pgxpool` pool. No endpoint stores data yet. `GET /readyz` pings the database so you can check the connection.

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

When you change the `go` line in `go.mod`, change the `FROM golang:` tag too. CI builds and smoke-tests the image on every API pull request, so a broken Dockerfile fails there before Koyeb sees it.

## Create the database

1. In the Koyeb control panel, go to **Databases** > **Create Database Service**.
2. Pick the **Free** instance and the region you'll use for the service (Frankfurt).
3. Pick Postgres version 18, the version local development and CI use. Koyeb announced 18 in its [October 2025 changelog](https://www.koyeb.com/changelog), though the [Databases page](https://www.koyeb.com/docs/databases) still lists 14 to 17. If 18 isn't in the dropdown, pick the highest version offered and change `postgres:18-alpine` in `compose.yaml` and `.github/workflows/api.yml` to match.
4. Keep the default database name (`koyebdb`) and role, or rename them.
5. Open the database's **Connection Details** tab and copy the connection string. It looks like `postgres://<role>:<password>@<host>.<region>.pg.koyeb.app/koyebdb`.
6. Go to **Secrets** > **Create Secret**. Name it `database-url` and paste the connection string with `?sslmode=require` added to the end.

To work against a local database instead, see [Local development](local-dev.md).

## Set up GitHub (once)

GitHub Actions deploys the API, not Koyeb's push-to-deploy. The `deploy` job in `.github/workflows/api.yml` runs on a push to `main` that touches `apps/api/**`, after the `check` and `image` jobs pass. It deploys that exact commit. You can also run it by hand from the **Actions** tab (**api** > **Run workflow** on `main`).

The job creates the Koyeb app `football-time-guessr` and the service `api` on its first run, and updates them after that. The workflow holds the service settings, so change them there, not in the Koyeb control panel: the next deploy overwrites panel edits.

| Setting | Value |
| --- | --- |
| Source | `github.com/<owner>/football-time-guessr`, the commit that triggered the run. Koyeb's push-to-deploy is off. |
| Builder | Dockerfile, work directory `apps/api` |
| Instance, region | `free`, `fra` (Frankfurt) |
| Port, route | `8000:http`, `/` |
| Health check | HTTP `GET /healthz` on port 8000 |
| Environment | `DATABASE_URL` from the Koyeb secret `database-url`. `B2_KEY_ID` and `B2_APPLICATION_KEY` from the Koyeb secrets `b2-key-id` and `b2-application-key`. `B2_BUCKET` from the repository variable `FTG_B2_BUCKET`. The `B2_*` settings are optional at run time; see [Round archive](archive.md). |

What's already set up in GitHub:

- **Environment `production`.** The deploy job runs in it. Only `main` can deploy to it (**Settings** > **Environments** > **production** > **Deployment branches**).

What you add:

1. **Create a Koyeb API token.** In the Koyeb control panel, go to **Settings** > **API** and create a token. Copy it.
2. **Store it in GitHub as `FTG_KOYEB_API_TOKEN`,** as an environment secret on `production`, not a repository secret:

   ```sh
   gh secret set FTG_KOYEB_API_TOKEN --env production
   ```

   `gh` prompts for the value, so the token stays out of your shell history. Or use **Settings** > **Environments** > **production** > **Add environment secret**.
3. **Create the Koyeb secret `database-url`** (see [Create the database](#create-the-database)). The service reads `DATABASE_URL` from it, so the connection string never goes through GitHub.
4. **Create the archive settings** (see [Round archive](archive.md#set-up-once)): the Koyeb secrets `b2-key-id` and `b2-application-key`, and the repository variable `FTG_B2_BUCKET`. The deploy fails if a secret named in `service-env` doesn't exist in Koyeb.
5. **Merge the PR, or run the workflow by hand.** The deploy step builds on Koyeb, waits until the service is healthy, then calls `/healthz` and `/rounds/daily` on the public URL. The run summary links to it.

After the first deploy, check `/readyz` once. It should return `{"database":"ok","status":"ok"}`. The first call can take a few seconds while the database wakes up. A 503 `unreachable` means the connection failed; the service logs in Koyeb show why.

The repo is public, so Koyeb clones it without the Koyeb GitHub App. If the build fails because Koyeb can't access the repository, install the app from the Koyeb control panel (**Settings** > **GitHub**).

### How the deploy job works

- It installs a pinned Koyeb CLI release (`KOYEB_CLI_VERSION`) and checks its SHA-256 against the release's `checksums.txt`. Koyeb's own install action, `koyeb-community/koyeb-actions`, was archived in September 2026.
- It writes the token to `~/.koyeb.yaml`, which the CLI reads.
- It runs `koyeb/action-git-deploy`, pinned to the commit behind its `v1` tag. The action creates or updates the service, passes `--git-no-deploy-on-push`, streams the build logs, and fails the job if the service isn't healthy within 15 minutes.
- Deploys share the `koyeb-production` concurrency group, so two merges deploy one after the other, not at the same time.

## Health and readiness

| Endpoint | Checks | Who calls it |
| --- | --- | --- |
| `GET /healthz` | The process is serving. Never touches the database. | Koyeb's health check, every 60 s. |
| `GET /readyz` | Pings Postgres with a 10 s timeout. 200 if reachable, 503 if not or if `DATABASE_URL` is unset. | You, on demand. |

Don't point Koyeb's health check, or an uptime monitor that polls every few minutes, at `/readyz`. Each call wakes the database for at least 5 minutes, so polling it uses up the 5 free hours within days.

## Keep the database asleep

The free database has 5 compute hours a month. `cmd/api` already follows the first three rules; keep them when adding queries:

- **Don't touch the database in `/healthz`.** Koyeb calls it every 60 s, which would keep the database awake and use up the month in about 5 hours.
- **Don't ping the database at startup or on a timer.** Connect lazily, on the first request that needs it.
- **Let idle connections close.** The pool uses `MinConns = 0` and `MaxConnIdleTime = 1m`. Its background check only closes expired connections and sends no queries, so it never wakes the database.
- **Keep the pool small.** 0.1 vCPU can't use many connections. The pool allows 4.
- **Cache reads that change once a day,** like the daily round, in memory so most requests never reach Postgres.
