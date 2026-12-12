---
name: verify
description: Drive the real football-time-guessr Flutter app (apps/mobile) on a private Android emulator to prove a screen or interaction works. Builds the debug APK, boots an isolated read-only emulator, taps by accessibility label, and captures UI dumps and screenshots as evidence. Use after changing anything in apps/mobile, or when asked to verify, run, or screenshot the mobile app.
---

# Verify the mobile app (`apps/mobile`)

Users touch the mobile app on a phone, so prove changes on a real Android build running in an emulator. `flutter test` widget tests are not proof. iOS can't be verified on this Windows machine.

Run every command from the repo root in `pwsh`:

```powershell
$V = 'apps/mobile/.claude/skills/verify/scripts/verify-mobile.ps1'
```

The script uses three tools:

- The Android SDK, from `ANDROID_HOME` or `%LOCALAPPDATA%\Android\Sdk`, with `platform-tools` and `emulator`.
- The AVD `atomic36` (API 36, x86_64). Pass `-Avd <name>` to use another.
- Flutter, from `PATH` or `~/scoop/apps/flutter/current`.

The Android build needs NDK `28.2.13676358`, the version Flutter pins. If the build fails with "did not install NDK", install it with `sdkmanager "ndk/28.2.13676358"`. Gradle's own automatic install breaks with the newer Android CLI, which uses `ndk/` package names instead of `ndk;`.

## Launch

```powershell
pwsh -NoProfile -File $V launch -RunId <id>            # add -SkipBuild to reuse the last APK
```

Launch does the following:

1. Runs `flutter build apk --debug`, logging to `apps/mobile/.verify/runs/<id>/build.log`. A cold Gradle build takes several minutes; later builds take well under a minute.
2. Boots a private emulator instance with `-read-only -no-window -no-audio -no-snapshot-save` on a free even console port, so its serial is `emulator-<port>`.
3. Waits up to 300 s for `sys.boot_completed`.
4. Installs the APK and clears logcat.
5. Starts `com.footballtimeguessr.football_time_guessr/.MainActivity`.
6. Waits until the app is the foreground activity and its widgets appear in the accessibility tree.

It prints `READY <serial> ...` and `EVIDENCE <dir>`. The app reads the daily round from the API at `http://10.0.2.2:8080` by default; see [features/daily-round.md](features/daily-round.md) for pointing it at another port.

If launch fails, read `build.log` and `emulator.err.log` in the run dir, then run `stop` before retrying.

## Isolation

- `-read-only` lets this run share the AVD with any emulator you already have open, without saving changes to it.
- Each `-RunId` gets its own emulator serial, logs, and evidence directory.
- `launch` refuses a `RunId` that already has state.
- Never drive a device or emulator you didn't launch. Always pass `-RunId`, which resolves the run's own serial, and never use a bare `adb` that might pick the developer's phone.

## Doctor

Run this first whenever something looks off. It changes nothing.

```powershell
pwsh -NoProfile -File $V doctor -RunId <id>
```

It checks:

- The emulator PID is the one this run started (PID plus start time).
- adb sees the serial as a `device`.
- Android has finished booting.
- The package is installed and is the foreground activity.
- The APK is newer than every file under `lib/`, `android/` and `pubspec.yaml`.

Exit code 1 means at least one `FAIL` line. On a stale-APK `FAIL`, run `stop`, then `launch` again without `-SkipBuild`.

## Drive

Flutter exposes its semantics tree to Android accessibility. Text widgets and tooltips appear as `content-desc` on `android.view.View` and `android.widget.Button` nodes.

The script dumps with `uiautomator dump --windows`. A plain `uiautomator dump` fails on a freshly started Flutter app with `ERROR: null root node returned by UiTestAutomationBridge`, because it reads only the active window's root, and Flutter reports that as null until something has switched its semantics tree on. `--windows` walks every window, so it also returns status-bar and system nodes. `dump` prefixes those with `[<package>]`, so anything without a prefix belongs to the app. A system dialog (such as a permission prompt) shows up the same way, under its own package.

```powershell
pwsh -NoProfile -File $V dump -RunId <id> [-Out <file.xml>]   # list labelled nodes; -Out saves raw XML
pwsh -NoProfile -File $V tap -RunId <id> -Label "<text or content-desc>"
pwsh -NoProfile -File $V type -RunId <id> -Text "<text>"      # into the focused field
pwsh -NoProfile -File $V back -RunId <id>
pwsh -NoProfile -File $V screenshot -RunId <id> -Out <file.png>
```

- `tap` matches `text` or `content-desc` exactly and refuses when zero or several nodes match.
- Take labels from `dump`. Never tap by coordinates you worked out yourself.
- If a control has no label, give it one in the app (`tooltip`, `Semantics(label: ...)`, or visible text) rather than tapping blind.

Feature recipes are in [features/README.md](features/README.md).

## Evidence

- Proof lives in `apps/mobile/.verify/evidence/<id>/`. It's gitignored and `stop` never deletes it.
- For each user action, save a `dump -Out` XML and a `screenshot` before and after, named `<feature>-<step>`.
- `stop` adds `logcat.txt` (the whole device log, saved before shutdown), `build.log` and the emulator logs.
- When a feature calls the API, prove the side effect with the API's own verify skill (`apps/api/.claude/skills/verify`) as well.
- Don't add debug-only screens or flags to get a pass.

## Cleanup

```powershell
pwsh -NoProfile -File $V stop -RunId <id>
```

`stop` does three things:

- Saves logcat, then sends `adb emu kill` to this run's emulator and waits for its whole process tree (wrapper, emulator, qemu) to exit. If the emulator hangs, it falls back to `taskkill /T`, but only on the root PID whose start time matches launch. The root is a hidden `cmd.exe` wrapper that writes the emulator logs. The wrapper starts through ShellExecute so the emulator inherits none of the caller's handles, which means piping or capturing `launch` output returns as soon as it prints `READY`.
- Copies the logs into the evidence directory.
- Deletes the run dir.

It never touches the evidence or other emulators. Run it after every run, failed or not. Never kill `emulator` or `qemu` by name.
