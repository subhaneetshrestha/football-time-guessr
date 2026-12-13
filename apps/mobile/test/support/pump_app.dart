import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/app.dart';
import 'package:football_time_guessr/core/clock.dart';
import 'package:football_time_guessr/features/reminders/presentation/controllers/reminder_controller.dart';
import 'package:football_time_guessr/core/telemetry/telemetry.dart';

import 'fake_map_surface.dart';
import 'fake_reminders.dart';
import 'fake_round.dart';

const mapLabel = 'World map. Tap to drop your pin.';

/// A clock a test can move.
class TestClock {
  DateTime now = DateTime(2026, 12, 12, 12);

  DateTime call() => now;

  void advance(Duration by) => now = now.add(by);
}

/// Opens the app on [fakeRound] at a phone-sized screen. A test with a [clock]
/// moves time by advancing it and then pumping, which lets the ticker notice.
Future<void> pumpRound(
  WidgetTester tester, {
  Clock? clock,
  FakeMapSurface? map,
  ReminderController? reminders,
  Telemetry telemetry = const NoopTelemetry(),
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    FootballTimeGuessrApp(
      repository: FakeRepository([fakeRound]),
      reminders: reminders ?? fakeReminderController(),
      mapSurfaceBuilder: (map ?? FakeMapSurface()).build,
      clock: clock ?? DateTime.now,
      telemetry: telemetry,
    ),
  );
  await tester.pump();
}
