# CLAUDE.md - Dart & Flutter Architecture & Standards

This file adds Flutter rules on top of the repo-root `CLAUDE.md`. Run every command from `apps/mobile`. `flutter` and `dart` live in `~/scoop/apps/flutter/current/bin`; a shell opened before the Flutter install may not have them on `PATH`.

## Core Commands

- **Analyze:** `flutter analyze`. It must pass with zero errors, warnings, or infos before you finish any task.
- **Format:** `dart format .` (check without writing: `dart format --output=none --set-exit-if-changed .`)
- **Test:** `flutter test` (one test: `flutter test test/widget_test.dart --plain-name "<name>"`)
- **Codegen (if applicable):** `dart run build_runner build --delete-conflicting-outputs`. Not applicable yet, because `build_runner` isn't a dependency.
- **Prove it on a device:** use the `verify` skill in `.claude/skills/verify/`. It builds the APK and drives it on a private Android emulator by accessibility label.

## Current State

- The home screen is the daily round (`lib/features/daily_round`). State management is a plain `ChangeNotifier` controller with sealed states, and HTTP is `dart:io`. Adding a state or HTTP package needs asking first.
- Strings live in `lib/l10n/app_en.arb`; `flutter gen-l10n` (or any `flutter` build) regenerates `lib/l10n/app_localizations*.dart`, which are committed.
- The API base URL comes from `--dart-define=API_BASE_URL`. Release builds default to the production API (`ApiConfig.productionUrl`). Debug and profile builds default to `http://10.0.2.2:8080`, which only works on the Android emulator (it is the emulator's alias for the host). On an iOS simulator pass `--dart-define=API_BASE_URL=http://localhost:8080`; on a physical phone pass the production URL or your machine's LAN address. Cleartext HTTP is allowed only in the debug manifest.
- Analytics and error reports go to PostHog through `posthog_flutter`, behind the `Telemetry` interface in `lib/core/telemetry`. The event names, properties, and error `source` values are the contract in `docs/telemetry.md` at the repo root: change it there first. `--dart-define=POSTHOG_KEY=phc_...` switches it on, `--dart-define=POSTHOG_HOST` overrides the default `https://eu.i.posthog.com`, and with no key the app uses `NoopTelemetry` and never starts PostHog. Controllers emit events, never `round_moves.dart`; never call `identify`, enable session replay, or build with `--obfuscate` (unless the debug symbols are uploaded to PostHog). PostHog's native auto-start is disabled in `AndroidManifest.xml` and `Info.plist`; keep it that way.

## Versioning & Releases

- The version lives only in `pubspec.yaml` as `version: <name>+<code>`, for example `0.0.1+1`. The name becomes Android `versionName` and the number after `+` becomes `versionCode`.
- The current line is `0.0.x`. Bump minor or major only when the user says so.
- For any release, also raise `versionCode` by one; Android and F-Droid refuse updates whose code doesn't increase. Add `fastlane/metadata/android/en-US/changelogs/<versionCode>.txt` (500 characters max) in the same change.
- `.github/workflows/mobile.yml` behaves as follows:
  - **Pull requests:** runs format, analyze and tests.
  - **Merges to `main` that touch `apps/mobile`:** also builds a release APK signed with the release key from the repo secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). It uploads the APK as a workflow artifact.
  - **New version:** when no `v<name>` release exists yet, it publishes a GitHub Release with the APK and its `.sha256`. Merges that don't change the version only produce the artifact.
- Release signing reads `android/key.properties` (gitignored, written by CI). Without it, local release builds fall back to the debug key; never ship those. The original key lives outside the repo in `~/.android-release-keys/football-time-guessr/`.
- F-Droid compatibility:
  - Keep every dependency FOSS: no Firebase, Google Play Services, or other proprietary SDKs.
  - Keep `dependenciesInfo` disabled in `android/app/build.gradle.kts`.
  - Keep the store listing in `fastlane/metadata/android/en-US/`.
  - CI pins Flutter (`FLUTTER_VERSION`). Bump it together with the local SDK.

## Architecture & Directory Structure

Follow a strict **Feature-First** clean architecture. Keep features isolated; shared logic belongs in `core/`.

```text
lib/
├── core/               # App-wide utilities, theme, routing, network client, base widgets
└── features/
    └── <feature_name>/
        ├── data/       # Repositories, JSON parsers, data sources (API/local DB)
        ├── domain/     # Pure Dart models/entities, repository interfaces, use cases
        └── presentation/
            ├── controllers/ # State management (Riverpod/Bloc/ViewModels)
            ├── screens/     # Full-page scaffolds
            └── widgets/     # Feature-specific, reusable UI components
```

- **Strict Layering:** `presentation` never imports `data` directly. `domain` contains zero Flutter UI imports (`package:flutter/...`).
- The Go API in `apps/api` is the only backend. Parsers in `data/` turn its JSON contract into domain entities, never in widgets.

## Tight-Knit Code Rules

- **File & Widget Size:** Keep files under 250 lines. Extract private sub-widgets into separate small `StatelessWidget` classes rather than helper methods (`Widget _buildHeader()`), so Flutter's element tree can optimize rebuilds.
- **Single Responsibility:** One public class per file, except tightly coupled sealed states and events.
- **Immutability:** Mark all models, states, and widget fields `final`. Use `const` constructors wherever possible.
- **No Magic Values:** Never hardcode colors, spacing, padding, or strings in widgets. Pull them from `Theme.of(context)` and design tokens in `core/`, and strings from localization files.

## Dart & Flutter Best Practices

- **Exhaustive Pattern Matching:** Use Dart 3 `sealed` classes and `switch` expressions for UI states (for example `Loading`, `Success`, `Error`) and result types. Avoid nullable flags like `isLoading` + `errorMessage` + `data` in the same state class.
- **Error Handling:** Don't swallow exceptions with empty `catch` blocks. Catch specific exceptions in the `data` layer and map them to domain `Failure` types.
- **Async Safety:** Always check `if (!context.mounted) return;` before using `BuildContext` after an `await` gap. Dispose every `TextEditingController`, `ScrollController`, and `StreamSubscription` in `dispose()`.
- **Composition over Inheritance:** Prefer composing small widgets over deep widget trees or custom base widget classes.
- **Performance:** Use `ListView.builder` / `SliverList` for dynamic lists. Avoid expensive work or object instantiation inside `build()`.
- **Accessibility handles:** Give every tappable control a label (visible text, `tooltip`, or `Semantics(label: ...)`). The verify skill and screen readers both find controls through it.

## Workflow & Verification

1. **Plan First:** For multi-file changes, briefly outline the files to create or modify before writing code.
2. **Self-Verify:** After editing, run `dart format .` and `flutter analyze`, and fix all lints immediately. Run `flutter test`, and use the verify skill for UI changes.
3. **Minimal Diffs:** Don't refactor unrelated code. Don't add unrequested dependencies to `pubspec.yaml` without asking.
