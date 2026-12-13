import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'error_source.dart';
import 'http_error_details.dart';
import 'telemetry.dart';
import 'telemetry_event.dart';

/// Sends events and errors to PostHog. Build it with [PostHogTelemetry.start].
final class PostHogTelemetry implements Telemetry {
  PostHogTelemetry._(this._posthog);

  final Posthog _posthog;
  final _observer = PosthogObserver();

  /// Sets PostHog up (with SDK logging in debug builds) and registers `platform` as a super property, so every
  /// event carries it. The SDK's own error autocapture stays off: the app's
  /// error hooks report through [captureError] so each report has a `source`.
  static Future<PostHogTelemetry> start({
    required String key,
    required String host,
    required String platform,
  }) async {
    final config = PostHogConfig(key)
      ..host = host
      ..debug = kDebugMode;
    final posthog = Posthog();
    await posthog.setup(config);
    await posthog.register('platform', platform);
    return PostHogTelemetry._(posthog);
  }

  @override
  void track(TelemetryEvent event) {
    _posthog.capture(eventName: event.name, properties: event.properties);
  }

  @override
  void captureError(
    Object error,
    StackTrace stack,
    ErrorSource source, {
    HttpErrorDetails? http,
  }) {
    _posthog.captureException(
      error: error,
      stackTrace: stack,
      properties: {'source': source.value, ...?http?.properties},
    );
  }

  @override
  List<NavigatorObserver> get navigatorObservers => [_observer];
}
