import 'package:flutter/widgets.dart';

import 'error_source.dart';
import 'http_error_details.dart';
import 'telemetry_event.dart';

/// Product analytics and error reports. See `docs/telemetry.md`. Nothing here
/// identifies the player.
abstract interface class Telemetry {
  void track(TelemetryEvent event);

  /// Reports [error] with its [stack] as an exception tagged with [source].
  /// An `http` report passes the failed call's [http] details.
  void captureError(
    Object error,
    StackTrace stack,
    ErrorSource source, {
    HttpErrorDetails? http,
  });

  /// Observers the app's navigator must carry, such as the screen tracker.
  List<NavigatorObserver> get navigatorObservers;
}

/// Sends nothing. Used when no PostHog key is configured.
final class NoopTelemetry implements Telemetry {
  const NoopTelemetry();

  @override
  void track(TelemetryEvent event) {}

  @override
  void captureError(
    Object error,
    StackTrace stack,
    ErrorSource source, {
    HttpErrorDetails? http,
  }) {}

  @override
  List<NavigatorObserver> get navigatorObservers => const [];
}
