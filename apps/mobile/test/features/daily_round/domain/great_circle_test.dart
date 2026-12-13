import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/great_circle.dart';

void main() {
  group('greatCircleArc', () {
    test('is one segment between the two points when it stays on the map', () {
      const from = GeoPoint(lat: 50.4333, lng: 30.5214);
      const to = GeoPoint(lat: 49.980858, lng: 36.261703);

      final arc = greatCircleArc(from, to);

      expect(arc, hasLength(1));
      expect(arc.single.first, from);
      expect(arc.single.last, to);
    });

    test('bows toward the pole between two far apart points', () {
      const from = GeoPoint(lat: 60, lng: -100);
      const to = GeoPoint(lat: 60, lng: 100);

      final arc = greatCircleArc(from, to).expand((s) => s);

      expect(
        arc.map((p) => p.lat).reduce((a, b) => a > b ? a : b),
        greaterThan(60),
      );
    });

    test('splits at the antimeridian and never jumps across the map', () {
      const from = GeoPoint(lat: -17.7, lng: 178.0);
      const to = GeoPoint(lat: -36.8, lng: -176.5);

      final arc = greatCircleArc(from, to);

      expect(arc, hasLength(2));
      expect(arc.first.first, from);
      expect(arc.last.last, to);
      expect(arc.first.last.lng, 180);
      expect(arc.last.first.lng, -180);
      expect(arc.first.last.lat, arc.last.first.lat);
      for (final segment in arc) {
        for (var i = 1; i < segment.length; i++) {
          expect((segment[i].lng - segment[i - 1].lng).abs(), lessThan(180));
        }
      }
    });

    test('splits going west across the antimeridian too', () {
      final arc = greatCircleArc(
        const GeoPoint(lat: 0, lng: -179.5),
        const GeoPoint(lat: 0, lng: 179.5),
      );

      expect(arc, hasLength(2));
      expect(arc.first.last.lng, -180);
      expect(arc.last.first.lng, 180);
    });

    test('draws a degenerate arc for the same point', () {
      const point = GeoPoint(lat: 10, lng: 10);

      expect(greatCircleArc(point, point), [
        [point, point],
      ]);
    });
  });

  group('normalizeLongitude', () {
    test('wraps a repeated world back into -180 up to 180', () {
      expect(normalizeLongitude(190), -170);
      expect(normalizeLongitude(-190), 170);
      expect(normalizeLongitude(540), -180);
      expect(normalizeLongitude(0), 0);
      expect(normalizeLongitude(179.5), 179.5);
      expect(normalizeLongitude(-720.25), closeTo(-0.25, 1e-9));
    });

    test('GeoPoint.wrapped keeps the latitude', () {
      final point = GeoPoint.wrapped(lat: 12, lng: 365);

      expect(point, const GeoPoint(lat: 12, lng: 5));
    });
  });
}
