# Round archive

Each daily round is frozen into a private Backblaze B2 bucket, together with copies of its photos. Past rounds then stay the same when the catalog is rebuilt, and they survive a Wikimedia file being deleted. The API serves the frozen round when it has one and falls back to the catalog otherwise, so the archive is an improvement and never a requirement.

## Bucket layout

| Key | Holds |
| --- | --- |
| `images/<photoID>.<ext>` | A copy of the photo's catalog image. `<ext>` comes from the path of the catalog's `imageUrl`, in lower case. |
| `rounds/<n>.json` | Frozen round `n`. |

The bucket is private. Nothing in it is public, so the API reads it with a key and signs the image URLs it hands out.

## Manifest

`rounds/<n>.json` is the type `rounds.Frozen`. It keeps each image as a bucket-relative key, not a URL, so moving the bucket never means rewriting rounds.

```json
{
  "version": 1,
  "number": 1,
  "timeline": { "startYear": 1872, "endYear": 2026 },
  "photos": [
    {
      "id": "Q2245355",
      "image": "images/Q2245355.jpg",
      "takenAt": "2010-06-12T00:00:00Z",
      "datePrecision": "day",
      "title": "2010 FIFA World Cup Match 5",
      "description": "…",
      "location": { "lat": -25.578611111, "lng": 27.160833333, "name": "Royal Bafokeng Stadium" },
      "difficulty": "easy",
      "attribution": { "artist": "…", "license": "…", "sourceUrl": "…" }
    }
  ]
}
```

The date of a round is not stored. It comes from `number`. The API refuses a file whose `version` it doesn't know, whose `number` differs from its name, or that has no photos, and serves the catalog's round instead.

## How the API uses it

Set `B2_KEY_ID`, `B2_APPLICATION_KEY` and `B2_BUCKET` to turn it on. If any of the three is missing, there is no archive.

| Step | B2 call (API v4) |
| --- | --- |
| Authorize, once per 23 h and again after a 401 | `b2_authorize_account` with the key. The response gives the API URL, the download URL and the bucket ID of the key's bucket. |
| Read a round | `GET {downloadUrl}/file/{bucket}/rounds/<n>.json` with the account token in the `Authorization` header. A 404 means the round isn't frozen yet. |
| Sign images | `b2_get_download_authorization` for the prefix `images/`, valid for 7 days (the maximum). The API asks again when a day is left. |
| Serve an image | `{downloadUrl}/file/{bucket}/<key>?Authorization=<download token>`, in `imageUrl`. |

- `/rounds/daily` and `/rounds/{number}` use the frozen round when there is one. On a miss or an error they log the error and use `rounds.Pick`.
- If signing fails, the photo's `imageUrl` is the catalog's Wikimedia URL, found by photo ID.
- Frozen rounds are cached in memory, as keys, for the life of the process. They never change. The cache holds at most 4096 rounds, then stops adding. Misses and errors are not cached.
- Requests to B2 time out after 5 s.
- `B2_API_URL` replaces `https://api.backblazeb2.com` as the place to authorize. It exists for tests and local verification only. Don't set it in production.

## The rotate job

`.github/workflows/rotate.yml` runs `cmd/rotate` every day at 12:17 UTC, and on demand. It runs in the `production` environment, and only `main` can use that, so a pull request never touches the bucket. One run at a time (`concurrency: rotate`).

1. `rclone lsf -R b2:$BUCKET > existing.txt` lists the bucket.
2. `go run ./cmd/rotate -out out -existing existing.txt` writes what is missing into `out/`.
3. `rclone copy out/images` uploads images, then `rclone copy out/rounds` uploads rounds. Images go first, so a round in the bucket never points at a missing image.
4. `rclone check --one-way` confirms that every file the run wrote is in the bucket.

`cmd/rotate` flags:

| Flag | Meaning |
| --- | --- |
| `-out <dir>` | Required. Where `images/` and `rounds/` are written. |
| `-existing <file>` | The output of `rclone lsf -R`. A missing file means an empty bucket. |
| `-through <n>` | The last round to freeze. Default: tomorrow's round, so a round is frozen about 12 hours before it goes live. |

Images are downloaded from the catalog's `imageUrl`, one at a time with a one-second pause, with the User-Agent `football-time-guessr-rotate/0.1 (https://github.com/subhaneetshrestha/football-time-guessr)`. A response that isn't a 200 with an image content type fails the run.

### Idempotent by design

- For each round from 1 to `-through`, a round already in `-existing` is skipped.
- An image already in `-existing`, or already downloaded in this run, is not downloaded again.
- Each file is written under a temporary name and renamed into place.
- A round file is written only after all its images are on disk. A failed download stops the run and leaves no file for that round.
- `rclone copy --ignore-existing` never overwrites what the bucket holds.

So a rerun, or a run after a crash, fills the gaps and changes nothing else. A first run freezes every round from 1 to tomorrow, so a missed day is filled by the next run.

## Set up once

Use two keys, so a leaked API key can't write.

1. **Create a private B2 bucket.** In the Backblaze console, **Buckets** > **Create a Bucket**. Keep files **Private**. Note its name.
2. **Create the write key** for the GitHub job: **Application Keys** > **Add a New Application Key**, restricted to that bucket, with read and write access. Copy the key ID and the application key. B2 shows the key once.
3. **Create the read key** for the API the same way, restricted to that bucket, with the capabilities `readFiles` and `shareFiles` only (`shareFiles` is what `b2_get_download_authorization` needs). Name it differently from the write key.
4. **Store the write key and the bucket name in GitHub:**

   ```sh
   gh secret set FTG_B2_KEY_ID --env production
   gh secret set FTG_B2_APPLICATION_KEY --env production
   gh variable set FTG_B2_BUCKET --body "<bucket name>"
   ```

   `gh secret set` prompts for the value, so it stays out of your shell history.
5. **Store the read key in Koyeb** as secrets, so it never goes through GitHub: in the Koyeb control panel, **Secrets** > **Create Secret**, named `b2-key-id` and `b2-application-key`. The deploy passes them to the service as `B2_KEY_ID` and `B2_APPLICATION_KEY`, and passes the `FTG_B2_BUCKET` variable as `B2_BUCKET`.
6. **Run the job once by hand:** **Actions** > **rotate** > **Run workflow**, or `gh workflow run rotate.yml`. Then redeploy the API (**api** > **Run workflow**) so it picks up the settings.

The job fails early with an `::error::` message if a secret or variable is empty.

### First upload makes the first day permanent

`rounds.FirstDay()` is the UTC day of round 1. After round 1 is in the bucket, never change it: every number maps to a date through it, and frozen rounds are stored by number.

### Pin and verify rclone

The job installs rclone `1.76.1` (`FTG_RCLONE_VERSION`; rclone reads every `RCLONE_*` variable as a flag, so the name must not start with `RCLONE_`) and checks the zip's SHA-256 against the release's `SHA256SUMS` before using it, the way the deploy job installs the Koyeb CLI. To upgrade, change the version and check that the job still passes.

## Downloads and caps

The free B2 account has a daily download allowance, and a request over it fails with a 403 `transaction_cap_exceeded`. Image downloads go from B2 to the player's browser, so the players' traffic counts against it. Caps reset daily at 12:00 AM GMT.

Check the allowance and your current usage in the Backblaze console under **Caps & Alerts**. The Backblaze pages I could read don't state the free daily download number, so this guide doesn't either. Read it in the console.

When the cap is hit, the API logs the error and serves the round from the catalog, with Wikimedia image URLs. Image URLs that were already signed stop working until the cap resets.

## Run it by hand

From `apps/api`, with the write key in the environment:

```sh
export RCLONE_CONFIG_B2_TYPE=b2 RCLONE_CONFIG_B2_ACCOUNT=<key id> RCLONE_CONFIG_B2_KEY=<application key>
rclone lsf -R b2:<bucket> > existing.txt
go run ./cmd/rotate -out out -existing existing.txt
rclone copy out/images b2:<bucket>/images --ignore-existing
rclone copy out/rounds b2:<bucket>/rounds --ignore-existing
```

To try `cmd/rotate` without a bucket, run `go run ./cmd/rotate -out out -through 3`. Add `-existing` with a listing of a previous `out` to see it do nothing.
