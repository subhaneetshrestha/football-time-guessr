# Telemetry and error tracking

The web and mobile apps send product analytics and client errors to [PostHog](https://posthog.com). The Go API writes structured JSON logs to stdout, which Koyeb collects. This file is the contract between the two clients: both send the same event names with the same properties, so a single PostHog insight covers both platforms.

## Switching it on

Telemetry is off until a PostHog project key is configured. Without a key, both clients use a no-op implementation and send nothing. Tests and local development stay silent.

| App    | Key                                   | Host                                  |
| ------ | ------------------------------------- | ------------------------------------- |
| Web    | `apiKey` in `apps/web/src/app/core/telemetry/posthog-config.ts` | `apiHost` in the same file |
| Mobile | `--dart-define=POSTHOG_KEY=phc_...`   | `--dart-define=POSTHOG_HOST=https://eu.i.posthog.com` |

The web key is committed. Dev mode (`ng serve`, tests) ignores it, so only production builds send events. CI builds the release APK with the `POSTHOG_KEY` repository variable (**Settings > Secrets and variables > Actions > Variables**). A local `flutter run` sends nothing unless you pass the dart-define.

The project token (`phc_...`) is public by design. It can only send events, it can't read data, and every client ships it, so anyone can copy it from the live app. Never commit a personal API key (`phx_...`). That key can read and delete data.

### Limiting fake events

Since anyone can copy the token, filter bad events out in PostHog:

- Under **Settings > Product analytics**, make **Filter out internal and test users** drop web events whose `$host` isn't the production domain. Turn that filter on by default for new insights.
- Under **Settings > Web analytics**, keep bot filtering on.
- If spam still gets in, add a **Data pipelines** transformation that drops events whose `platform` isn't `web`, `android`, or `ios`, or whose name isn't in the events table below.
- If someone abuses the token, rotate it from the project settings and ship new builds.

## Privacy

The apps never call `identify`, so every user stays anonymous.

- **Web** runs in PostHog cookieless mode. It sets no cookie and writes nothing to `localStorage`, so it needs no consent banner. (The app itself keeps the numbers of finished rounds under `ftg.playedRounds` to mark them in the archive. That never leaves the browser and is not sent to PostHog.) PostHog counts unique visitors from a daily server-side hash, which makes counts exact within a day and approximate across days. Cookieless mode must also be switched on in the PostHog project settings (**Settings > Web analytics > Cookieless server hash mode**). Without that setting, PostHog drops the events.
- **Mobile** keeps an anonymous install ID on the device, so unique users are exact across days. The SDK is MIT licensed and doesn't use Google Play Services. F-Droid still lists the app with the "Tracking" anti-feature.

## Common properties

Every event carries the following super property, set once at startup:

| Property   | Values                       |
| ---------- | ---------------------------- |
| `platform` | `web`, `android`, `ios`      |

PostHog adds the rest automatically: `$referrer` and `$referring_domain` and UTM parameters (web only), `$geoip_country_name` and `$geoip_city_name` (both), `$os`, `$browser` or `$device_type`, and `$app_version` (mobile).

## Events

Event names are `snake_case`, written as `object_verb`. The emitter is the page component (web) or controller (mobile). The pure round logic (`round-state.ts`, `round_moves.dart`) emits nothing.

| Event                | When                                                       | Properties                                                     |
| -------------------- | ---------------------------------------------------------- | -------------------------------------------------------------- |
| `$pageview` / `$screen` | A route or screen is shown                              | automatic. The mobile home screen is named `root ('/')`        |
| `round_started`      | The daily round loaded and the first photo is on screen    | `round_date` (YYYY-MM-DD), `photo_count`                       |
| `round_load_failed`  | Loading the daily round failed                             | `reason`: `network` (no response), `server` (any HTTP error status), or `invalid_response` (the body failed to parse) |
| `round_load_retried` | The player tapped retry after a failed load                | none                                                           |
| `guess_locked_in`    | The player locked in a guess                               | `round_date`, `photo_index` (0-based), `seconds_left` (integer) |
| `guess_timed_out`    | The timer ran out before the player locked in              | `round_date`, `photo_index`, `had_pin` (boolean)               |
| `photo_zoomed`       | The player opened the photo zoom or full-screen view       | `round_date`, `photo_index`                                    |
| `attribution_opened` | The player opened a photo's source link                    | `round_date`, `photo_index`                                    |
| `round_completed`    | Full time: every photo has been guessed or timed out       | `round_date`, `locked_in_count`, `timed_out_count`             |

Pin drops and year-slider moves aren't tracked. They fire many times per guess, and `guess_locked_in` already shows that the player used both.

To add an event, add a row here first, then add it to both clients' typed event lists.

## Errors

Both clients report errors as PostHog `$exception` events through the SDK's exception capture, which keeps the stack trace. Each carries a `source` property naming where it was caught:

| `source`              | App    | Caught by                                                      |
| --------------------- | ------ | -------------------------------------------------------------- |
| `angular`             | Web    | the app's `ErrorHandler` (uncaught errors and promise rejections) |
| `http`                | Both   | a failed API call; adds `method`, `path`, `status`, `request_id`. `status` and `request_id` are missing when the server never answered |
| `flutter_framework`   | Mobile | `FlutterError.onError` (build, layout, and paint errors)       |
| `platform_dispatcher` | Mobile | `PlatformDispatcher.instance.onError` (uncaught async errors)  |

The API sets an `X-Request-Id` header on every response. Clients copy it into `request_id`, so you can search the Koyeb logs for the matching server line.

### Readable stack traces

- **Mobile** release builds aren't obfuscated, so Dart stack traces already show function names. Keep it that way. If you add `--obfuscate`, you must also upload the `--split-debug-info` symbols to PostHog.
- **Web** production bundles are minified. To see TypeScript file and line numbers, upload source maps for each deployed build with the PostHog CLI. The web app has no deploy pipeline yet, so this step isn't wired up. Add it to the deploy job once one exists:

  ```sh
  pnpm build
  posthog-cli sourcemap inject --directory dist/web/browser
  posthog-cli sourcemap upload --directory dist/web/browser   # needs POSTHOG_CLI_TOKEN and POSTHOG_CLI_ENV_ID
  # then delete the *.map files before publishing
  ```

## API logs

The API logs one JSON line per request to stdout. Koyeb shows these lines in the service's log view.

```json
{"time":"...","level":"INFO","msg":"request","request_id":"9f2c...","method":"GET","route":"GET /rounds/daily","path":"/rounds/daily","status":200,"duration_ms":3,"bytes":5120}
```

- Requests with a 5xx status log at `ERROR`, 4xx at `WARN`, and the rest at `INFO`. Koyeb's `/healthz` probe logs at `DEBUG`, so it stays out of the log by default.
- A panic in a handler is recovered and logged at `ERROR` with `request_id` and the goroutine stack. The client gets a 500 response.
- Errors logged inside handlers carry the same `request_id` and a `source` (file:line).
- `LOG_LEVEL` (`debug`, `info`, `warn`, `error`; default `info`) sets the minimum level. `LOG_FORMAT=text` switches to human-readable lines for local development.

## Dashboard

PostHog stores the data and draws the charts, so the dashboard lives in PostHog, not in this repository. Once the project exists, create a dashboard named **Football Time Guessr** with these insights:

| Insight                     | Type   | Definition                                                              |
| --------------------------- | ------ | ----------------------------------------------------------------------- |
| Daily unique visitors       | Trends | `$pageview` or `$screen`, unique users, daily, broken down by `platform` |
| What players do most        | Trends | all custom events above, total count, last 30 days, bar chart            |
| Where visitors come from    | Trends | `$pageview`, unique users, broken down by `$referring_domain`            |
| Visitors by country         | Trends | `$pageview` or `$screen`, unique users, broken down by `$geoip_country_name`, world map |
| Round funnel                | Funnel | `round_started` → `guess_locked_in` → `round_completed`                  |
| Timeouts per photo          | Trends | `guess_timed_out`, broken down by `photo_index`                          |
| Load failures               | Trends | `round_load_failed`, broken down by `reason`                             |
| Errors                      | Error tracking | the built-in Error tracking view, filtered by `source`           |

Opening `/` redirects to `/daily-round`, so a web visit that starts at `/` records two `$pageview`s. Count unique users, not pageviews, or filter on the `/daily-round` path.

PostHog's built-in **Web analytics** page already shows visitors, top pages, referrers, UTM sources, countries, and devices for the web app, with no setup.

Mobile users can't be traced to an acquisition source such as a store listing or campaign, only to a country. Tracking install sources would need the Play Install Referrer library, which is proprietary and conflicts with the F-Droid rule.
