import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/map_projection.dart';

void main() {
  const size = Size(1000, 500);

  test('the centre of the map is 0, 0', () {
    expect(
      MapProjection.toGeo(const Offset(500, 250), size),
      const GeoPoint(lat: 0, lng: 0),
    );
  });

  test('the corners are the extremes', () {
    expect(
      MapProjection.toGeo(Offset.zero, size),
      const GeoPoint(lat: 90, lng: -180),
    );
    expect(
      MapProjection.toGeo(const Offset(1000, 500), size),
      const GeoPoint(lat: -90, lng: 180),
    );
  });

  test('a tap converts to latitude and longitude', () {
    final point = MapProjection.toGeo(const Offset(750, 125), size);

    expect(point.lng, 90);
    expect(point.lat, 45);
  });

  test('taps outside the frame clamp to its edge', () {
    final point = MapProjection.toGeo(const Offset(-40, 900), size);

    expect(point, const GeoPoint(lat: -90, lng: -180));
  });

  test('a point maps to the tap that produced it', () {
    const point = GeoPoint(lat: 49.980858, lng: 36.261703);

    final back = MapProjection.toGeo(MapProjection.toOffset(point, size), size);

    expect(back.lat, closeTo(point.lat, 1e-9));
    expect(back.lng, closeTo(point.lng, 1e-9));
  });
}
