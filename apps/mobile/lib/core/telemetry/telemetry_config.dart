/// Where product analytics go. Set with
/// `--dart-define=POSTHOG_KEY=phc_...` and optionally
/// `--dart-define=POSTHOG_HOST=...`. Without a key nothing is sent.
abstract final class TelemetryConfig {
  static const key = String.fromEnvironment('POSTHOG_KEY');
  static const host = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://eu.i.posthog.com',
  );
}
