# Daily round

The daily round is 10 football photos that everyone gets on the same UTC day. Each day has a number, and players can replay any past day. The player guesses where each photo was taken (a pin on a world map) and when (a year on a time scale).

## Endpoints

All three endpoints send `Access-Control-Allow-Origin: *`, because the data is public and read-only.

| Endpoint | Returns |
| --- | --- |
| `GET /rounds/daily` | The round for the current UTC date. |
| `GET /rounds/archive` | The past rounds, newest first. |
| `GET /rounds/{number}` | One past round, in the same shape as `/rounds/daily`. |

### `GET /rounds/daily`

```json
{
  "date": "2026-12-14",
  "number": 1,
  "timeline": { "startYear": 1872, "endYear": 2026 },
  "photos": [
    {
      "id": "Q3265412",
      "imageUrl": "https://upload.wikimedia.org/wikipedia/commons/thumb/…/1280px-….jpg",
      "takenAt": "2012-06-13",
      "datePrecision": "day",
      "title": "2012 UEFA European Championship Match 12, Netherlands v Germany",
      "description": "association football match at Metalist Stadium during 2012 UEFA European Championship with score 1:2",
      "location": { "lat": 49.980858, "lng": 36.261703, "name": "Metalist Stadium" },
      "difficulty": "easy",
      "attribution": {
        "artist": "Ailura",
        "license": "CC BY-SA 3.0 AT",
        "sourceUrl": "https://commons.wikimedia.org/wiki/File:…"
      }
    }
  ]
}
```

| Field | Meaning |
| --- | --- |
| `date` | The UTC day the round belongs to. |
| `number` | The round's place in the archive. Round 1 is played on `2026-12-14`. |
| `timeline.startYear` | Year of the oldest photo in the whole catalog, not just this round. |
| `timeline.endYear` | Year of `date`. |
| `photos` | Exactly 10, ordered from easiest to hardest: 4 `easy`, 2 `medium`, 3 `tricky`, 1 `hard`. |
| `imageUrl` | A Wikimedia thumbnail of at most 1280 px. For a frozen round it is a signed URL for the archive's copy instead. The signature lasts at least a day, so load the images when you load the round. |
| `takenAt` | ISO date `YYYY-MM-DD`. When `datePrecision` is `month` the day is `01`; when it is `year` the month and day are `01`. |
| `datePrecision` | `day`, `month` or `year`. |
| `title`, `description` | They name the match, so they give the answer away. Show them only after the guess is locked in. |
| `location` | The venue's coordinates, in decimal degrees. `name` is the venue, sometimes a city. |
| `attribution` | Required by the image licences (CC BY-SA and others). Show it with the photo. `artist` is plain text. |

### `GET /rounds/archive`

Lists every round before today, newest first. The list is empty (`[]`, not `null`) until round 2 starts.

```json
{ "rounds": [ { "number": 2, "date": "2026-12-15" }, { "number": 1, "date": "2026-12-14" } ] }
```

### `GET /rounds/{number}`

Serves round `number` when `1 <= number < today's number`. Today's round comes only from `/rounds/daily`, and future rounds are never served.

| Status | When | Body |
| --- | --- | --- |
| 200 | The round is in the past. | The round, as for `/rounds/daily`. |
| 400 | `number` is not an integer. | `{"error":"invalid round number"}` |
| 404 | `number` is below 1, today, or in the future. | `{"error":"round not found"}` |

## Numbering

`rounds.FirstDay` is the UTC day of round 1 (`2026-12-14`). Round `n` is played on day `FirstDay + n - 1`, and the number of a date is its whole UTC days since `FirstDay`, plus 1. `FirstDay` becomes permanent once round 1 is uploaded to the archive.

## Picking a round

A round is a pure function of the catalog and its number. Nothing is stored in the database. Each round is also frozen into the archive bucket (see [Round archive](archive.md)), and the API serves the frozen copy when it has one.

Each band is dealt in cycles. A cycle shuffles the band with a seeded generator (seed: band index and cycle number) and hands out consecutive slices, one slice per round. A band of `S` photos with draw count `k` gives `S / k` rounds per cycle. The `S mod k` photos left over in each shuffle are dropped, so a round never straddles two shuffles. Round `n` uses cycle `(n-1) / (S/k)` and slice `(n-1) mod (S/k)`.

No photo repeats within a band's cycle. The photos of one cycle's last round move to the end of the next cycle's shuffle, so two consecutive days never share a photo. That move must use the last round as actually played, which was itself moved. The picker therefore replays the cycles from cycle 0 in order, which costs one shuffle per past cycle.

For the embedded catalog of 854 photos:

| Band | Photos | Draw `k` | Rounds per cycle | Dropped per cycle |
| --- | --- | --- | --- | --- |
| `easy` | 213 | 4 | 53 | 1 |
| `medium` | 214 | 2 | 107 | 0 |
| `tricky` | 213 | 3 | 71 | 0 |
| `hard` | 214 | 1 | 214 | 0 |

So an `easy` photo comes back after at least 53 days, and a `hard` photo after at least 214.

### A catalog rebuild restarts every cycle

The cycles depend on the band contents. After `go run ./cmd/harvest`, the bands and the shuffles change, so every cycle starts again, photos can come back early, and the computed round for a date changes. Computing rounds from the catalog therefore does not keep the past stable. The [round archive](archive.md) does: a round frozen before the rebuild keeps its photos. Only rounds that were never frozen change.

## Data source and difficulty

`go run ./cmd/harvest` builds `internal/rounds/catalog.json`, which the API embeds. Nothing calls Wikimedia at request time, except that a browser loads the photos from the URLs in the response: the archive's copies when the round is frozen, Wikimedia's thumbnails otherwise.

1. Wikidata: football match items (`P31` = `Q17315159` or `Q1366722`) with an image (`P18`), a date (`P585`, precision year or finer) and a location (`P276`) that has coordinates (`P625`).
2. Commons: thumbnail URL, upload time, artist, licence and the file's own date. A photo whose file date names a different year from the match is dropped, because it was not taken at that match.
3. Wikimedia media requests: monthly `user` requests for the file, summed from January 2015 (when the data starts) up to, but not including, the month the harvest runs in. The catalog records that end date as `viewsUntil`, so `catalog.json` is an object with `viewsUntil` and `photos`.

Popularity is `views / years visible`. Years visible run from the later of the file's upload time and 2015-01-01 to the catalog's `viewsUntil`, with a minimum of one month. View counts are frozen at harvest, so popularity ignores the round date and a photo keeps its band from one day to the next. The date the photo was taken plays no part, so a 1902 photo and a 2019 photo with the same views per visible year rank together. The catalog is split into four equal-size bands by popularity: `easy` is the most popular quarter and `hard` the least popular. The round draws 4, 2, 3 and 1 photos from the bands, as described under Picking a round.

A number gives the same round only for a given catalog build, unless the round is frozen. A new catalog changes the bands and the photos in them, so the same number can then give a different round. Deploy a new catalog at UTC midnight, when the day changes, so that no one's round changes during the day.
