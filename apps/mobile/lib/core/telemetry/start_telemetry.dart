import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import 'error_source.dart';
import 'posthog_telemetry.dart';
import 'telemetry.dart';
import 'telemetry_config.dart';

/// Starts PostHog when a key is configured, otherwise returns [NoopTelemetry]
/// without initialising PostHog. Then routes uncaught errors to the result.
Future<Telemetry> startTelemetry({
  String key = TelemetryConfig.key,
  String host = TelemetryConfig.host,
}) async {
  final Telemetry telemetry = key.isEmpty
      ? const NoopTelemetry()
      : await PostHogTelemetry.start(
          key: key,
          host: host,
          platform: Platform.isIOS ? 'ios' : 'android',
        );
  reportUncaughtErrors(telemetry);
  return telemetry;
}

/// Reports framework and uncaught async errors to [telemetry]. Framework
/// errors still reach the console in debug builds.
void reportUncaughtErrors(Telemetry telemetry) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    telemetry.captureError(
      details.exception,
      details.stack ?? StackTrace.current,
      ErrorSource.flutterFramework,
    );
    (previous ?? FlutterError.presentError)(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.captureError(error, stack, ErrorSource.platformDispatcher);
    return false;
  };
}
