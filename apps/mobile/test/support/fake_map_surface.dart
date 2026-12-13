import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/map/map_surface.dart';

/// Stands in for MapLibre, which is a platform view and cannot run in a widget
/// test. It records the latest [MapSurfaceArgs], so a test can tap the map or
/// make it fail to load by calling them.
class FakeMapSurface {
  MapSurfaceArgs? args;

  Widget build(BuildContext context, MapSurfaceArgs args) {
    this.args = args;
    return const SizedBox.expand();
  }

  /// Taps the map at [point], as a finger on the real map would.
  Future<void> tap(WidgetTester tester, [GeoPoint point = _anywhere]) async {
    args!.onTap!(point);
    await tester.pump();
  }

  static const _anywhere = GeoPoint(lat: 1, lng: 2);
}
