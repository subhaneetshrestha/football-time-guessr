/// Where the Go API lives. Override with `--dart-define=API_BASE_URL=...`.
/// The default reaches the host machine from the Android emulator.
abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
