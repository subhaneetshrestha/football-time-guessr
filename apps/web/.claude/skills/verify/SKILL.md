---
name: verify
description: Drive the real football-time-guessr Angular web app (apps/web) in a headless Edge browser to prove a page or interaction works. Launches an isolated `ng serve` and browser, clicks and types by accessible role and name, and captures ARIA snapshots and screenshots as evidence. Use after changing anything in apps/web, or when asked to verify, run, or screenshot the web app.
---

# Verify the web app (`apps/web`)

Users touch the web app in a browser, so prove changes by driving a real browser against a dev server. Unit tests and calling component methods are not proof.

Run every command from the repo root in `pwsh`:

```powershell
$V = 'apps/web/.claude/skills/verify/scripts/verify-web.ps1'   # lifecycle
$B = 'apps/web/.claude/skills/verify/scripts/browser.mjs'      # browser actions
```

It needs `pnpm install` done in `apps/web`, since the driver uses its `playwright-core` devDependency. It also needs Microsoft Edge installed. Playwright doesn't download a browser.

## Launch

```powershell
pwsh -NoProfile -File $V launch -RunId <id>
```

- Starts `ng serve --host 127.0.0.1` on a free port (`NG_CLI_ANALYTICS=false`).
- Starts headless Edge with a throwaway profile in `apps/web/.verify/runs/<id>/edge-profile` and its own CDP port.
- Waits up to 90 s until the page serves `<app-root>` and CDP answers, and fails if the first dev build logged `failed`.
- Prints `READY <baseUrl> ...` and `EVIDENCE <dir>`.
- The app has no backend calls, auth, or data yet, so no other setup is needed.

If launch fails, read `apps/web/.verify/runs/<id>/ng-serve.log` and `edge.err.log`, then run `stop` before retrying.

## Isolation

Each `-RunId` gets its own dev server port, Edge profile, CDP port, logs, and evidence directory, so runs can go side by side.

- `launch` refuses a `RunId` that already has state.
- Never drive a dev server or browser you didn't launch, such as a developer's `pnpm start` on `:4200` or their everyday Edge.

## Doctor

Run this first whenever something looks off. It changes nothing.

```powershell
pwsh -NoProfile -File $V doctor -RunId <id>
```

It checks:

- Both processes are the ones this run started (PID plus start time).
- Each owns its port.
- `GET /` returns `<app-root>`.
- The most recent dev build logged `complete`. `ng serve` rebuilds on file change, so a `failed` here means your last edit broke the build.
- CDP answers.

Exit code 1 means at least one `FAIL` line.

## Drive

Each command connects to the run's Edge, does one thing to the single open tab, and disconnects. State (current page, form input) persists between commands.

```powershell
node $B goto <path> --run <id>                                 # load route, wait for Angular render
node $B snapshot --run <id> --out <file>                       # ARIA snapshot (YAML) to stdout + file
node $B screenshot --run <id> --out <file>                     # full-page PNG
node $B click --run <id> --role <role> --name "<name>"         # exact accessible name
node $B fill --run <id> --role textbox --name "<label>" --value "<text>"
node $B url --run <id>
```

- `goto` prints `TITLE`, `URL`, and either `CONSOLE_ERRORS none` or one `CONSOLE_ERROR` line per error or uncaught exception during load. A console error counts as a failed proof unless the feature file says otherwise.
- Find handles by reading `snapshot` output, which lists roles and accessible names. Don't use CSS selectors, coordinates, or tab order. If an element you need has no accessible name, give it one in the app (a label or `aria-label`).
- Routes come from `src/app/app.routes.ts`.

Feature recipes are in [features/README.md](features/README.md).

## Evidence

- Proof lives in `apps/web/.verify/evidence/<id>/`. It's gitignored and `stop` never deletes it.
- Save `<feature>-<step>.aria.yml` and `<feature>-<step>.png` for the state before and after each user action, not just the final screen.
- `stop` adds `ng-serve.log` and the Edge logs.
- Prove a side effect (for example, an API call that saves data) through a second user-facing view or the API's own verify skill, not only by the UI's confirmation message.
- Don't add test-only routes, flags, or hooks to get a pass.

## Cleanup

```powershell
pwsh -NoProfile -File $V stop -RunId <id>
```

- Kills the Edge and `ng serve` process trees with `taskkill /T`, and only if each root PID's start time matches the one recorded at launch. Each root is a hidden `cmd.exe` wrapper that writes the logs. The wrappers start through ShellExecute so the servers inherit none of the caller's handles, which means piping or capturing `launch` output returns as soon as it prints `READY`.
- Copies the logs into the evidence directory.
- Deletes `apps/web/.verify/runs/<id>/`, including the Edge profile.

It never touches the evidence. Run it after every run, failed or not. Never kill `node` or `msedge` by name; that would take down the developer's own processes.
