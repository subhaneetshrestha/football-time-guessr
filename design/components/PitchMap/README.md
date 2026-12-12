# PitchMap

The world as a football pitch: mowing-stripe ocean, chalk-outlined land, the prime meridian as the halfway line and a centre circle off West Africa. Click or tap drops the player's pin; drag pans; wheel or +/− zooms.

- Guess = yellow-card pin with a ball; answer = orange corner flag. A dotted chalk line joins them on the result.
- Chalk border with a `pitch-deep` bottom edge; round zoom buttons; the hint is a tilted yellow sticker.
- `guess`, `answer`: `{ lat, lng }` or null. `onGuess(latlng)` fires on a click that isn't a drag.
- `locked` stops new pins (result view). `fit`: an array of points to zoom to (pass guess + answer on the result).
- `height` (px or CSS), `hint` (a short scoreboard-style label bottom-left), `showZoom`.
- Map data is Natural Earth 110m (public domain) baked into the bundle in an equirectangular 1000×500 frame; `FootyTimeGuessr.geo.project/unproject/distanceKm` use the same frame.
