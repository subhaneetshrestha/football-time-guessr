import 'dart:math' as math;

import 'geo_point.dart';

const _antimeridian = 180.0;
const _fullTurn = 360.0;

/// How many pieces the arc is cut into. Enough to look curved at world zoom.
const arcSteps = 64;

/// Angle (radians, about 6 m) under which two points count as the same, or as
/// opposite ends of the globe.
const _degenerate = 1e-6;

/// The shortest path from [from] to [to] over the globe, as polylines a flat
/// map can draw. A path that crosses the antimeridian is split in two there,
/// the first ending at longitude 180 or -180 and the next starting on the other
/// side, so no segment jumps across the whole map.
List<List<GeoPoint>> greatCircleArc(GeoPoint from, GeoPoint to) {
  final a = _Vector.of(from);
  final b = _Vector.of(to);
  final omega = math.acos(a.dot(b).clamp(-1.0, 1.0));
  // Same point or opposite points: there is no single arc to draw.
  if (omega < _degenerate || math.pi - omega < _degenerate) {
    return [
      [from, to],
    ];
  }
  final points = [
    for (var i = 0; i <= arcSteps; i++)
      _Vector.slerp(a, b, omega, i / arcSteps).toGeoPoint(),
  ];
  return _splitAtAntimeridian([from, ...points.sublist(1, arcSteps), to]);
}

List<List<GeoPoint>> _splitAtAntimeridian(List<GeoPoint> points) {
  final segments = <List<GeoPoint>>[
    [points.first],
  ];
  for (var i = 1; i < points.length; i++) {
    final prev = points[i - 1];
    final next = points[i];
    if ((next.lng - prev.lng).abs() > _antimeridian) {
      final edge = prev.lng > 0 ? _antimeridian : -_antimeridian;
      final nextLng = next.lng + (prev.lng > 0 ? _fullTurn : -_fullTurn);
      final t = (edge - prev.lng) / (nextLng - prev.lng);
      final lat = prev.lat + t * (next.lat - prev.lat);
      segments.last.add(GeoPoint(lat: lat, lng: edge));
      segments.add([GeoPoint(lat: lat, lng: -edge)]);
    }
    segments.last.add(next);
  }
  return segments;
}

class _Vector {
  const _Vector(this.x, this.y, this.z);

  factory _Vector.of(GeoPoint point) {
    final lat = point.lat * math.pi / 180;
    final lng = point.lng * math.pi / 180;
    return _Vector(
      math.cos(lat) * math.cos(lng),
      math.cos(lat) * math.sin(lng),
      math.sin(lat),
    );
  }

  /// The point [t] of the way from [a] to [b] along their arc of angle [omega].
  factory _Vector.slerp(_Vector a, _Vector b, double omega, double t) {
    final sinOmega = math.sin(omega);
    final wa = math.sin((1 - t) * omega) / sinOmega;
    final wb = math.sin(t * omega) / sinOmega;
    return _Vector(
      wa * a.x + wb * b.x,
      wa * a.y + wb * b.y,
      wa * a.z + wb * b.z,
    );
  }

  final double x;
  final double y;
  final double z;

  double dot(_Vector other) => x * other.x + y * other.y + z * other.z;

  GeoPoint toGeoPoint() => GeoPoint(
    lat: math.asin(z.clamp(-1.0, 1.0)) * 180 / math.pi,
    lng: math.atan2(y, x) * 180 / math.pi,
  );
}
