import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/photo_viewer.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/fake_telemetry.dart';
import '../../../support/pump_app.dart';

List<String> _names(FakeTelemetry telemetry) =>
    telemetry.events.map((e) => e.name).toList();

void main() {
  testWidgets('opening the round reports round_started', (tester) async {
    final telemetry = FakeTelemetry();

    await pumpRound(tester, telemetry: telemetry);

    expect(_names(telemetry), ['round_started']);
  });

  testWidgets('zooming the photo reports photo_zoomed once', (tester) async {
    final telemetry = FakeTelemetry();
    await pumpRound(tester, telemetry: telemetry);
    final at = tester.getCenter(find.byType(PhotoViewer).first);

    for (var i = 0; i < 2; i++) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(at);
      await tester.pump(kDoubleTapTimeout);
    }

    expect(_names(telemetry), ['round_started', 'photo_zoomed']);
  });

  testWidgets('opening full screen reports photo_zoomed', (tester) async {
    final telemetry = FakeTelemetry();
    await pumpRound(tester, telemetry: telemetry);

    await tester.tap(find.text('Full screen'));
    await tester.pump();

    expect(_names(telemetry), ['round_started', 'photo_zoomed']);
  });

  testWidgets('tapping Lock in reports guess_locked_in', (tester) async {
    final telemetry = FakeTelemetry();
    final map = FakeMapSurface();
    await pumpRound(tester, telemetry: telemetry, map: map);

    await map.tap(tester);
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    expect(_names(telemetry), ['round_started', 'guess_locked_in']);
  });
}
