# Mobile app verification map

This directory is the maintained source for verifying the user-facing behavior of the football-time-guessr Flutter app on Android. Read this index before driving the app, then use the matching feature file as the recipe.

## Baseline preconditions

- An instance launched by `verify-mobile.ps1 launch -RunId <id>`, with `doctor -RunId <id>` all `OK`.
- The app is freshly installed and in the foreground on its first screen.
- The app calls only `GET /rounds/daily` on the Go API. It has no accounts or stored data.
- Never drive a device or emulator this run did not launch.

## Driving conventions

- Run every action through `verify-mobile.ps1 <action> -RunId <id>`.
- Target controls by exact `text` or `content-desc` taken from `dump` output.
- Treat labels in recipes as literal.

## Proof and skip reporting

- UI proof is a `dump -Out` XML and a `screenshot` before and after each user action.
- Save artifacts to `apps/mobile/.verify/evidence/<id>/` with the feature ID in the file name.
- Report an unreachable path with the attempted command and the unmet precondition. Do not report it as verified through a different path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the behavior a user sees. It then uses exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with verify-mobile.ps1`, and `Gotchas`.

## Features

- [Daily round](./daily-round.md) covers the home screen: photo, pin and year guess, reveal, and full time.
