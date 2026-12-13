import 'dart:ui' show ErrorCallback, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/core/telemetry/error_source.dart';
import 'package:football_time_guessr/core/telemetry/start_telemetry.dart';
import 'package:football_time_guessr/core/telemetry/telemetry.dart';

import '../../support/fake_telemetry.dart';

void main() {
  late FlutterExceptionHandler? savedFlutterHook;
  late ErrorCallback? savedDispatcherHook;

  setUp(() {
    savedFlutterHook = FlutterError.onError;
    savedDispatcherHook = PlatformDispatcher.instance.onError;
  });

  tearDown(() {
    FlutterError.onError = savedFlutterHook;
    PlatformDispatcher.instance.onError = savedDispatcherHook;
  });

  test('without a key telemetry is a no-op and PostHog never starts', () async {
    final telemetry = await startTelemetry(key: '');

    expect(telemetry, isA<NoopTelemetry>());
  });

  test('framework errors are reported and still presented', () {
    final telemetry = FakeTelemetry();
    final presented = <FlutterErrorDetails>[];
    FlutterError.onError = presented.add;
    reportUncaughtErrors(telemetry);

    FlutterError.onError!(FlutterErrorDetails(exception: StateError('boom')));

    expect(telemetry.errors.single.source, ErrorSource.flutterFramework);
    expect(telemetry.errors.single.error, isA<StateError>());
    expect(presented, hasLength(1));
  });

  test('uncaught async errors are reported', () {
    final telemetry = FakeTelemetry();
    reportUncaughtErrors(telemetry);

    PlatformDispatcher.instance.onError!(StateError('late'), StackTrace.empty);

    expect(telemetry.errors.single.source, ErrorSource.platformDispatcher);
  });
}
