# Web app (Angular)

This file adds Angular-specific rules on top of the repo-root `CLAUDE.md`. Run every command from `apps/web`.

## Project Context

Tech: Angular (v20+, currently 22), TypeScript (strict), RxJS, SCSS. Tailwind CSS is the planned styling approach but is not installed yet; until it is, use component SCSS.

## Commands

The package manager is pnpm (`packageManager` in `package.json`); don't use npm.

- Build: `pnpm build`
- Test all: `pnpm test --watch=false`
- Test single file: `pnpm exec ng test --include=src/app/path/to/file.spec.ts --watch=false`
- Format: `pnpm exec prettier --check .`
- Lint: not configured yet (no ESLint). Don't invent a `lint` script.

## Architecture & Folders

- `src/app/core/`: singleton services, guards, HTTP interceptors.
- `src/app/features/`: feature-sliced domains. Only route-level components are smart; everything below a route takes inputs and emits outputs.
- `src/app/shared/`: dumb, reusable UI components, pipes, and directives.

These folders don't exist yet. Create them as the first code lands in each.

## Declarative coding (always)

Describe what the UI is in terms of state, not the steps to update it.

- Derive values with `computed()` rather than copying them into another signal and keeping the copy in sync.
- Use `linkedSignal()` for state that resets when its source changes, instead of an `effect()` that writes to a signal.
- Keep `effect()` for side effects that leave Angular (logging, storage, third-party DOM APIs). Never use it to set other signals.
- Load data with `resource()` / `rxResource()` / `toSignal()` and render its state, rather than subscribing and assigning fields.
- Compose RxJS streams with operators. Don't nest subscribes or push into subjects imperatively.
- Templates bind to signals and `computed()` values. Keep logic out of templates and method calls out of bindings.
- Don't touch the DOM directly (`document`, `ElementRef.nativeElement`) when a binding, `host` metadata, or a directive can express it.

## Angular Conventions (Strict)

- **Components:** Always standalone. Omit `standalone: true` (it's the default). Always set `changeDetection: ChangeDetectionStrategy.OnPush`.
- **Reactivity & State:** Use Signals (`signal()`, `computed()`, `effect()`, `linkedSignal()`) for local and shared state. Avoid `BehaviorSubject` for synchronous state.
- **Inputs/Outputs:** Use signal-based `input()`, `input.required()`, and `output()` instead of the `@Input()` and `@Output()` decorators.
- **Templates:** Use built-in control flow (`@if`, `@for`, `@switch`) instead of structural directives (`*ngIf`, `*ngFor`). Always give `@for` a unique `track` expression.
- **Dependency Injection:** Use the `inject()` function instead of constructor parameter injection.
- **Async & HTTP:** Use `resource()` / `rxResource()` or `toSignal()` to bridge Observables to templates. Never subscribe manually inside a component without `takeUntilDestroyed()`.
- **Forms:** Prefer strongly typed Reactive Forms (`FormGroup`, `FormControl`).
- **Zoneless:** The app runs without zone.js. Signals and the async primitives above drive change detection, so don't rely on zone-triggered updates such as mutating fields inside `setTimeout`.

## Verifying changes

Prove UI changes in a real browser with the `verify` skill in `.claude/skills/verify/`. Unit tests alone don't count as proof.
