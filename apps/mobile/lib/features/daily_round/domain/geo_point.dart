import 'dart:math' as math;

/// A place on Earth in decimal degrees.
class GeoPoint {
  const GeoPoint({required this.lat, required this.lng});

  /// Mean Earth radius the great-circle distance is measured on.
  static const earthRadiusKm = 6371.0;

  /// A point on the map at [lat], [lng], where [lng] may be past the
  /// antimeridian after the world repeats: it is wrapped into -180 up to 180.
  factory GeoPoint.wrapped({required double lat, required double lng}) =>
      GeoPoint(lat: lat, lng: normalizeLongitude(lng));

  final double lat;
  final double lng;

  /// Great-circle distance to [other] in kilometres (haversine). Longitudes
  /// are never subtracted flat, so a pair across the antimeridian is close.
  double distanceKmTo(GeoPoint other) {
    final dLat = _radians(other.lat - lat);
    final dLng = _radians(other.lng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_radians(lat)) *
            math.cos(_radians(other.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadiusKm * math.asin(math.sqrt(a.clamp(0.0, 1.0)));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

/// [lng] wrapped into the half-open range -180 up to 180.
double normalizeLongitude(double lng) => ((lng + 180) % 360 + 360) % 360 - 180;
