# Counter home screen

The home screen is still the Flutter starter: an app bar titled `Flutter Demo Home Page`, a count that starts at `0`, and a floating `Increment` button that adds one to the count. Replace this file when the real home screen lands.

## Sub-features

- `counter-render` shows the title, the prompt text, and a count of `0` on first launch.
- `counter-increment` raises the count by one per tap on `Increment`.

## How to get to it (user POV)

- Open the app. The home screen is the first and only screen.

## Driving it with verify-mobile.ps1

Preconditions:

- `verify-mobile.ps1 doctor -RunId <id>` reports all `OK`.
- `$V = 'apps/mobile/.claude/skills/verify/scripts/verify-mobile.ps1'` and `$ev = 'apps/mobile/.verify/evidence/<id>'` are set.

- **First screen.** Run `pwsh -NoProfile -File $V dump -RunId <id> -Out "$ev/counter-before.xml"`. The output lists `desc="Flutter Demo Home Page"`, `desc="You have pushed the button this many times:"`, `desc="0"`, and a clickable `android.widget.Button` with `desc="Increment"`.
- **Before screenshot.** Run `pwsh -NoProfile -File $V screenshot -RunId <id> -Out "$ev/counter-before.png"`. The image shows the purple app bar title and `0`.
- **Increment twice.** Run `pwsh -NoProfile -File $V tap -RunId <id> -Label Increment` two times. Each prints `TAPPED 'Increment'`.
- **After state.** Run `pwsh -NoProfile -File $V dump -RunId <id> -Out "$ev/counter-after.xml"`. The count node now reads `desc="2"`, and no node reads `desc="0"`.
- **Proof.** Run `pwsh -NoProfile -File $V screenshot -RunId <id> -Out "$ev/counter-after.png"`. The image shows `2`.

## Gotchas

- The count resets on app restart, because state lives only in the widget. Run `stop` and then `launch` before re-checking the starting `0`.
- Flutter puts text in `content-desc`, not `text`. `tap -Label` checks both.
- Tapping too fast may land before the previous frame settles. One tap per command call is reliable.
