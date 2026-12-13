import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/guess_duration.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/pump_app.dart';

const _venue1 = GeoPoint(lat: 10, lng: 20);
const _venue2 = GeoPoint(lat: 20, lng: 40);
const _farAway = GeoPoint(lat: -40, lng: -100);

Future<void> _stepYears(WidgetTester tester, int years) async {
  for (var i = 0; i < years; i++) {
    await tester.tap(find.byTooltip('One year later'));
    await tester.pump();
  }
}

void main() {
  testWidgets('the reveal card shows how the guess scored', (tester) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    map.args!.onTap!(_venue1);
    await tester.pump();

    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    // Venue 1 was shot in 2001 and the slider sat on 1949.
    expect(find.text('0 km off'), findsOneWidget);
    expect(find.text('52 years off'), findsOneWidget);
    expect(find.text('Location: 500'), findsOneWidget);
    expect(find.text('Year: 0'), findsOneWidget);
    expect(find.text('This photo: 500 points'), findsOneWidget);
    expect(find.text('Round total: 500'), findsOneWidget);
  });

  testWidgets('an exact year reads as such', (tester) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    map.args!.onTap!(_venue1);
    await _stepYears(tester, 2001 - 1949);

    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    expect(find.text('Exact year'), findsOneWidget);
    expect(find.text('This photo: 1000 points'), findsOneWidget);
  });

  testWidgets('timing out with no pin scores the year and no location', (
    tester,
  ) async {
    final clock = TestClock();
    await pumpRound(tester, clock: clock.call);
    await _stepYears(tester, 2001 - 1949);

    clock.advance(guessDuration);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('No pin'), findsOneWidget);
    expect(find.text('Exact year'), findsOneWidget);
    expect(find.text('Location: 0'), findsOneWidget);
    expect(find.text('This photo: 500 points'), findsOneWidget);
  });

  testWidgets('the round total runs across photos into full time', (
    tester,
  ) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);

    map.args!.onTap!(_venue1);
    await tester.pump();
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();
    await tester.tap(find.text('Next photo'));
    await tester.pump();

    map.args!.onTap!(_venue2);
    await tester.pump();
    await tester.tap(find.text('Lock in guess'));
    await tester.pump();
    expect(find.text('Round total: 1000'), findsOneWidget);
    await tester.tap(find.text('Blow the final whistle'));
    await tester.pump();

    expect(find.text('1,000 out of 2,000 points'), findsOneWidget);
    expect(find.text('Photo 1: 500'), findsOneWidget);
    expect(find.text('Photo 2: 500'), findsOneWidget);
  });

  testWidgets('a far pin earns no location points at full time', (
    tester,
  ) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);

    for (var photo = 0; photo < 2; photo++) {
      map.args!.onTap!(_farAway);
      await tester.pump();
      await tester.tap(find.text('Lock in guess'));
      await tester.pump();
      await tester.tap(
        find.text(photo == 0 ? 'Next photo' : 'Blow the final whistle'),
      );
      await tester.pump();
    }

    expect(find.text('0 out of 2,000 points'), findsOneWidget);
  });
}
