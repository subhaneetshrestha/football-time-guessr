# Daily round

The daily round is 10 football photos that everyone gets on the same UTC day. The player guesses where each photo was taken (a pin on a world map) and when (a year on a time scale).

## Endpoint

`GET /rounds/daily` returns the round for the current UTC date. It sends `Access-Control-Allow-Origin: *`, because the data is public and read-only.

```json
{
  "date": "2026-12-12",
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
| `date` | The UTC day the round belongs to. The same date always gives the same round. |
| `timeline.startYear` | Year of the oldest photo in the whole catalog, not just this round. |
| `timeline.endYear` | Year of `date`. |
| `photos` | Exactly 10, ordered from easiest to hardest: 4 `easy`, 2 `medium`, 3 `tricky`, 1 `hard`. |
| `takenAt` | ISO date `YYYY-MM-DD`. When `datePrecision` is `month` the day is `01`; when it is `year` the month and day are `01`. |
| `datePrecision` | `day`, `month` or `year`. |
| `title`, `description` | They name the match, so they give the answer away. Show them only after the guess is locked in. |
| `location` | The venue's coordinates, in decimal degrees. `name` is the venue, sometimes a city. |
| `attribution` | Required by the image licences (CC BY-SA and others). Show it with the photo. `artist` is plain text. |

## Data source and difficulty

`go run ./cmd/harvest` builds `internal/rounds/catalog.json`, which the API embeds. Nothing calls Wikimedia at request time.

1. Wikidata: football match items (`P31` = `Q17315159` or `Q1366722`) with an image (`P18`), a date (`P585`, precision year or finer) and a location (`P276`) that has coordinates (`P625`).
2. Commons: thumbnail URL, upload time, artist, licence and the file's own date. A photo whose file date names a different year from the match is dropped, because it was not taken at that match.
3. Wikimedia media requests: monthly `user` requests for the file, summed from January 2015 (when the data starts) up to, but not including, the month the harvest runs in. The catalog records that end date as `viewsUntil`, so `catalog.json` is an object with `viewsUntil` and `photos`.

Popularity is `views / years visible`. Years visible run from the later of the file's upload time and 2015-01-01 to the catalog's `viewsUntil`, with a minimum of one month. View counts are frozen at harvest, so popularity ignores the round date and a photo keeps its band from one day to the next. The date the photo was taken plays no part, so a 1902 photo and a 2019 photo with the same views per visible year rank together. The catalog is split into four equal-size bands by popularity: `easy` is the most popular quarter and `hard` the least popular. The round draws 4, 2, 3 and 1 photos from the bands with a random generator seeded by `date`.

A date gives the same round only for a given catalog build. A new catalog changes the bands and the photos in them, so the same date can then give a different round. Deploy a new catalog at UTC midnight, when the day changes, so that no one's round changes during the day.
