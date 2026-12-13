import 'package:flutter/foundation.dart';

/// Where the Go API lives. Override with `--dart-define=API_BASE_URL=...`.
///
/// Release builds default to the production API. Debug and profile builds
/// default to the host machine as seen from the Android emulator; on an iOS
/// simulator pass `--dart-define=API_BASE_URL=http://localhost:8080`.
abstract final class ApiConfig {
  static const productionUrl =
      'https://football-time-guessr-hyzii-938b057e.cloud.mistral.run';
  static const _localUrl = 'http://10.0.2.2:8080';

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kReleaseMode ? productionUrl : _localUrl,
  );
}
