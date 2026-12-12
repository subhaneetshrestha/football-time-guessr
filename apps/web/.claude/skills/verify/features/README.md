# Web app verification map

This directory is the maintained source for verifying the user-facing behavior of the football-time-guessr web app. Read this index before driving the app, then use the matching feature file as the recipe.

## Baseline preconditions

- An instance launched by `verify-web.ps1 launch -RunId <id>`, with `doctor -RunId <id>` all `OK`.
- The browser tab starts at `about:blank`. Each recipe begins with `goto`.
- The app has no backend calls, accounts, or stored data yet.
- Never drive an instance this run did not launch.

## Driving conventions

- Run every browser action through `node apps/web/.claude/skills/verify/scripts/browser.mjs <command> --run <id>`.
- Target elements by ARIA role and exact accessible name, taken from `snapshot` output.
- Treat routes, roles, and names in recipes as literal.

## Proof and skip reporting

- UI proof is an ARIA snapshot and a screenshot of the state after each user action, plus `CONSOLE_ERRORS none` from `goto`.
- Save artifacts to `apps/web/.verify/evidence/<id>/` with the feature ID in the file name.
- Report an unreachable path with the attempted command and the unmet precondition. Do not report it as verified through a different path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the behavior a user sees. It then uses exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with browser.mjs`, and `Gotchas`.

## Features

- [Landing page](./landing.md) covers the root route rendering, its heading, and its outbound resource links.
