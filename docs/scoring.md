# Scoring

Each photo is worth up to 1,000 points: 500 for where it was taken and 500 for when. A round of 10 photos is worth up to 10,000. Web and mobile score on the device with the same formula, so a guess gets the same points on both. The API is not involved.

## Formula

```text
d  = great-circle distance in km between the pin and the venue (haversine, R = 6371 km)
Δy = |guessed year − year of takenAt|

location = round(500 × 2^(−max(0, d − 0.5) / 250))
time     = round(500 × 2^(−Δy / 2))
photo    = location + time
```

- **Location** halves every 250 km. A pin within 0.5 km of the venue (inside the stadium) gets the full 500.
- **Time** halves every 2 years. Only the exact year gets the full 500.
- Each part is rounded to the nearest whole point on its own, then the two are added. Round half away from zero (`Math.round` in JavaScript and Dart both do this for positive numbers).

### Edge cases

| Situation | Location | Time |
| --- | --- | --- |
| Locked in | scored | scored |
| Timed out with a pin on the map | scored | scored |
| Timed out with no pin | 0 | scored on the year the slider showed |

A timed-out guess is scored on what was on the board when the whistle went. An untouched slider sits at the middle of the timeline (1949 for a 1872 to 2026 timeline), which almost never scores.

## Why these constants

The constants come from `apps/api/internal/rounds/catalog.json` (854 photos), not from feel. Measured on that catalog:

- 61% of venues are in Europe, and the median distance between two venues is about 5,200 km. A wide scale would pay out for a pin dropped on Europe every time.
- Years cluster on recent football. The median photo is from 2013, and half the photos are within 7 years of it, so a slow time decay would pay out for always guessing "about 2015".

The best fixed guess over the whole catalog (one pin near Brussels, always the year 2016 or 2018) averages about 62 location points and 120 time points, or about 180 of 1,000 per photo. A player has to read the photo to beat that.

## Test vectors

Implementations must reproduce these exactly.

| Distance (km) | Location points |
| ---: | ---: |
| 0 | 500 |
| 0.5 | 500 |
| 1 | 499 |
| 5 | 494 |
| 25 | 467 |
| 100 | 379 |
| 250 | 250 |
| 500 | 125 |
| 1000 | 31 |
| 2000 | 2 |
| 5000 | 0 |

| Year gap | Time points |
| ---: | ---: |
| 0 | 500 |
| 1 | 354 |
| 2 | 250 |
| 3 | 177 |
| 5 | 88 |
| 10 | 16 |
| 20 | 0 |

| Pin | Venue | Distance (km) | Location points |
| --- | --- | ---: | ---: |
| 50.4333, 30.5214 (Kyiv) | 49.980858, 36.261703 (Metalist Stadium, Kharkiv) | 411.497 | 160 |
| 51.556, −0.2796 (Wembley) | 49.980858, 36.261703 | 2548.903 | 0 |
| 0, 179.5 | 0, −179.5 | 111.195 | 368 |

The last row crosses the antimeridian: distance must come from haversine, never from a flat difference of longitudes.
