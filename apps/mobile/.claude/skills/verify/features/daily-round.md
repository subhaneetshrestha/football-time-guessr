# Daily round

The app opens on the daily round: 10 football photos from the API. For each photo the player drops a pin on a placeholder pitch map and picks a year, locks the guess in, and then sees the answer (year, venue, title, description) with the orange answer marker beside the yellow pin. The credit under each photo is plain text while guessing and links its licence to the source page once the answer shows. After photo 10 the app shows "Full time".

## Sub-features

- `round-load` fetches `GET /rounds/daily` on launch and shows the first photo with its credit.
- `round-credit` opens the photo's source page in the browser from the underlined licence link.
- `round-guess` drops a pin (tap the map) and moves the year with the `One year earlier` / `One year later` steppers.
- `round-reveal` locks the guess in and shows the answer. The title and description appear only here.
- `round-advance` moves to the next photo, and, after the tenth, to the `Full time` screen through the `Blow the final whistle` button.
- `round-failure` shows a message and a `Try again` button when the API is unreachable or sends bad data.

## How to get to it (user POV)

- Open the app. The daily round is the first and only screen.

## Driving it with verify-mobile.ps1

Preconditions:

- A server answering `GET /rounds/daily` that the emulator can reach. The default `http://10.0.2.2:8080` is the host's port 8080. `launch` builds with that default and cannot pass `--dart-define`. To use another port or a stub, build first with `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:<port>` from `apps/mobile`, then `launch -SkipBuild`.
- `$V`, `$ev` and `-RunId` set as in the verify skill.

- **First photo.** `dump` lists `desc="Round progress, photo 1 of 10"`, `desc="Football photo 1"`, the credit as `desc="Photo by <artist> · "` beside a `Button` `desc="Licence <licence>. Opens the photo's source page."`, the map button `desc="World map. Tap to drop your pin."`, and `desc="Lock in guess"`, disabled until a pin is down. No node mentions the match title.
- **Guess.** `tap -Label "World map. Tap to drop your pin."` drops a pin at the map centre. `tap -Label "One year later"` or `"One year earlier"` moves the year. `Lock in guess` becomes enabled.
- **Reveal.** `tap -Label "Lock in guess"`. `dump` now lists a node with `The answer`, `<year> at <venue>`, the title and the description, and a `Next photo` button. If the 40 s timer ran out first, the node starts `Time's up` instead. The map node reads `World map with your pin and the answer.` and the screen scrolls itself to the answer.
- **Advance.** `tap -Label "Next photo"`. The header reads `photo 2 of 10` and the title is gone. On photo 10 the button reads `Blow the final whistle`; tapping it shows the `Full time` screen.
- **Licence link.** Only after the reveal or time-out (while guessing the credit is plain text, so no Licence node exists), `tap -Label "Licence <licence>. Opens the photo's source page."` opens Chrome. After `stop`, `$ev/logcat.txt` shows `START u0 {act=android.intent.action.VIEW dat=https://commons.wikimedia.org/...}` and `dump` lists `[com.android.chrome]` nodes. On photo 1 the reveal scroll can leave the link under the app bar, where `tap` would hit the bar; check its `center` y against the app bar's bottom first.

## Gotchas

- While the countdown animates, `uiautomator dump` can return no app nodes, so `tap` during guessing may fail. In one run, a dump taken right after `Next photo` came back already showing `Time's up`. Drive guessing steps quickly after launch, and check anything else on the reveal screen, which does not animate.
- Photo URLs load from Wikimedia, so the emulator needs internet. Wikimedia accepted the default Dart user agent when checked.
- The map is one tap target. Tapping it always places the pin at its centre, so a different pin position needs a coordinate tap, which this skill forbids. Pin placement away from the centre is covered by the `MapProjection` unit tests.
- Debug builds allow cleartext HTTP; release builds do not, so a release APK needs an `https` API URL.
