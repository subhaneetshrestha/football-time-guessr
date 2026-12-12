# Styleguide

The styleguide is what a user sees at the site root. It previews the design tokens: colour swatches by group, the nine type styles, radius and shadow samples, and a `Dark mode` toggle that switches the whole page theme.

## Sub-features

- `styleguide-render` shows the `Football Time Guessr` heading with no console errors.
- `styleguide-theme` toggles `data-theme` on `<html>` between `light` and `dark`.

## How to get to it (user POV)

- Open the site root, `/`.

## Driving it with browser.mjs

Preconditions:

- `verify-web.ps1 doctor -RunId <id>` reports all `OK`.
- `$B = 'apps/web/.claude/skills/verify/scripts/browser.mjs'` and `$ev = 'apps/web/.verify/evidence/<id>'` are set.

- **Open the page.** Run `node $B goto / --run <id>`. It prints `TITLE Football Time Guessr` and `CONSOLE_ERRORS none`.
- **Check the content.** Run `node $B snapshot --run <id> --out "$ev/styleguide.aria.yml"`. It has the headings `Colour`, `Type` and `Radius and shadow`.
- **Switch theme.** Run `node $B click --run <id> --role button --name "Dark mode"`, then a screenshot to `"$ev/styleguide-dark.png"`.

## Gotchas

- In Git Bash, pass `/` with `MSYS_NO_PATHCONV=1` or it becomes a Windows path and `goto` times out. PowerShell has no such problem.
- The first load after `launch` can race the dev server's dependency optimizer. Retry `goto` once.
- Fonts come from Google Fonts, so they need internet access.
