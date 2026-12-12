# Football Time Guessr

Monorepo for the Football Time Guessr web app, mobile app, and backend API.

## Layout

| Path          | What                     | Stack                                |
| ------------- | ------------------------ | ------------------------------------ |
| `apps/web`    | Web frontend             | Angular 22, pnpm, SCSS, Vitest       |
| `apps/mobile` | Mobile app               | Flutter (Dart)                       |
| `apps/api`    | Backend HTTP API         | Go (standard library `net/http`)     |

Each app is self-contained, with its own dependency manifest and lockfile. Run commands from inside the app's directory.

## Prerequisites

- Node.js 26+ and pnpm 12+ (Node 25+ no longer bundles Corepack; install pnpm with `npm install -g pnpm`)
- Go 1.27+, golangci-lint v2, goimports
- Flutter SDK (stable channel)

## Web (`apps/web`)

```sh
cd apps/web
pnpm install
pnpm start          # dev server at http://localhost:4200
pnpm build          # production build to dist/web
pnpm test           # unit tests (Vitest)
```

## API (`apps/api`)

```sh
cd apps/api
go run ./cmd/api    # listens on :8080 (override with PORT; set HOST=127.0.0.1 for loopback only)
go test ./...
```

Health check: `GET http://localhost:8080/healthz` returns `{"status":"ok"}`.

The module path is `football-time-guessr/api`. To publish it under a repository path, change the `module` line in `go.mod` and update the imports.

## Mobile (`apps/mobile`)

```sh
cd apps/mobile
flutter pub get
flutter run         # pick a connected device or emulator
flutter test
flutter analyze
```

## License

[MIT](LICENSE)
