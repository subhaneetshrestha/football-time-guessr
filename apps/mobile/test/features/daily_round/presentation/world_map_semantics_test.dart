import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/map/map_camera.dart';

import '../../../support/fake_map_surface.dart';
import '../../../support/pump_app.dart';

void main() {
  testWidgets('a screen reader double-tap on the map drops the pin', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    final lockIn = find.bySemanticsLabel('Lock in guess');

    expect(tester.getSemantics(lockIn), isSemantics(isEnabled: false));
    expect(
      tester.getSemantics(find.bySemanticsLabel(mapLabel)),
      isSemantics(isButton: true, hasTapAction: true),
    );

    tester.semantics.tap(find.semantics.byLabel(mapLabel));
    await tester.pump();

    expect(map.args?.pin, MapCamera.worldCenter);
    expect(
      find.text('No pin yet. Tap the pitch to drop one, then lock in.'),
      findsNothing,
    );
    expect(
      tester.getSemantics(lockIn),
      isSemantics(isEnabled: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('the double-tap drops the pin where the camera rests', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    const resting = GeoPoint(lat: 51.5, lng: -0.1);

    map.args!.onCenterChanged(resting);
    tester.semantics.tap(find.semantics.byLabel(mapLabel));
    await tester.pump();

    expect(map.args?.pin, resting);
    semantics.dispose();
  });

  testWidgets('a tap on the map drops and then moves the pin', (tester) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);

    map.args!.onTap!(const GeoPoint(lat: 1, lng: 2));
    await tester.pump();
    map.args!.onTap!(const GeoPoint(lat: 3, lng: 4));
    await tester.pump();

    expect(map.args?.pin, const GeoPoint(lat: 3, lng: 4));
    expect(find.text('Tap the map to drop a pin'), findsNothing);
  });

  testWidgets('a map that fails to load says so and still takes a pin', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    expect(find.text('Tap the map to drop a pin'), findsOneWidget);

    map.args!.onLoadFailed();
    await tester.pump();

    expect(
      find.text("The map didn't load. Check your connection."),
      findsOneWidget,
    );
    tester.semantics.tap(find.semantics.byLabel(mapLabel));
    await tester.pump();
    expect(map.args?.pin, MapCamera.worldCenter);

    map.args!.onLoaded();
    await tester.pump();
    expect(find.textContaining("didn't load"), findsNothing);
    semantics.dispose();
  });

  testWidgets('the credit for the map data is always on screen', (
    tester,
  ) async {
    await pumpRound(tester);

    expect(
      find.text('OpenFreeMap © OpenMapTiles Data from OpenStreetMap'),
      findsOneWidget,
    );
  });

  testWidgets('locking in hands the answer to the map and ends taps', (
    tester,
  ) async {
    final map = FakeMapSurface();
    await pumpRound(tester, map: map);
    map.args!.onTap!(const GeoPoint(lat: 1, lng: 2));
    await tester.pump();

    await tester.tap(find.text('Lock in guess'));
    await tester.pump();

    expect(map.args?.answer, const GeoPoint(lat: 10, lng: 20));
    expect(map.args?.pin, const GeoPoint(lat: 1, lng: 2));
    expect(map.args?.onTap, isNull);
  });
}
