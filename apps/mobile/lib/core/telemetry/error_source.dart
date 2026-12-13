/// Where a reported error was caught. The values are the `source` property
/// in `docs/telemetry.md`.
enum ErrorSource {
  http('http'),
  flutterFramework('flutter_framework'),
  platformDispatcher('platform_dispatcher');

  const ErrorSource(this.value);

  final String value;
}
