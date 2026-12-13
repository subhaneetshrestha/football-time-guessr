import 'package:flutter/widgets.dart';
import 'package:football_time_guessr/core/telemetry/error_source.dart';
import 'package:football_time_guessr/core/telemetry/http_error_details.dart';
import 'package:football_time_guessr/core/telemetry/telemetry.dart';
import 'package:football_time_guessr/core/telemetry/telemetry_event.dart';

/// One call to [FakeTelemetry.captureError].
typedef CapturedError = ({
  Object error,
  ErrorSource source,
  HttpErrorDetails? http,
});

/// Remembers what was reported, in order.
class FakeTelemetry implements Telemetry {
  final events = <TelemetryEvent>[];
  final errors = <CapturedError>[];

  /// Each event so far as its properties plus an `event` name.
  List<Map<String, Object>> get tracked => [
    for (final event in events) {'event': event.name, ...event.properties},
  ];

  @override
  void track(TelemetryEvent event) => events.add(event);

  @override
  void captureError(
    Object error,
    StackTrace stack,
    ErrorSource source, {
    HttpErrorDetails? http,
  }) => errors.add((error: error, source: source, http: http));

  @override
  List<NavigatorObserver> get navigatorObservers => const [];
}
