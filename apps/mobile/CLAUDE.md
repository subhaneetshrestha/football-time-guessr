# CLAUDE.md - Dart & Flutter Architecture & Standards

This file adds Flutter rules on top of the repo-root `CLAUDE.md`. Run every command from `apps/mobile`. `flutter` and `dart` live in `~/scoop/apps/flutter/current/bin`; a shell opened before the Flutter install may not have them on `PATH`.

## Core Commands

- **Analyze:** `flutter analyze`. It must pass with zero errors, warnings, or infos before you finish any task.
- **Format:** `dart format .` (check without writing: `dart format --output=none --set-exit-if-changed .`)
- **Test:** `flutter test` (one test: `flutter test test/widget_test.dart --plain-name "<name>"`)
- **Codegen (if applicable):** `dart run build_runner build --delete-conflicting-outputs`. Not applicable yet, because `build_runner` isn't a dependency.
- **Prove it on a device:** use the `verify` skill in `.claude/skills/verify/`. It builds the APK and drives it on a private Android emulator by accessibility label.

## Current State

- `lib/main.dart` is still the `flutter create` counter template. It breaks several rules below (two public classes in one file, a hardcoded `Colors.deepPurple`, hardcoded strings). Replace it as part of the first real feature rather than refactoring it on its own.
- No state-management package is chosen yet (Riverpod, Bloc, or plain `ChangeNotifier`/`ValueNotifier` view models). Picking one adds a dependency, so ask first.
- Localization isn't set up (no `flutter_localizations` or `l10n.yaml`). Set it up before the first user-facing string lands, so strings never get hardcoded.

## Architecture & Directory Structure

Follow a strict **Feature-First** clean architecture. Keep features isolated; shared logic belongs in `core/`.

```text
lib/
├── core/               # App-wide utilities, theme, routing, network client, base widgets
└── features/
    └── <feature_name>/
        ├── data/       # Repositories, DTOs, data sources (API/local DB)
        ├── domain/     # Pure Dart models/entities, repository interfaces, use cases
        └── presentation/
            ├── controllers/ # State management (Riverpod/Bloc/ViewModels)
            ├── screens/     # Full-page scaffolds
            └── widgets/     # Feature-specific, reusable UI components
```

- **Strict Layering:** `presentation` never imports `data` directly. `domain` contains zero Flutter UI imports (`package:flutter/...`).
- The Go API in `apps/api` is the only backend. DTOs in `data/` mirror its JSON contract. Map them to domain entities there, never in widgets.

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
