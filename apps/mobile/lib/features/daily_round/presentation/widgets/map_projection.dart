import 'dart:ui';

import '../../domain/geo_point.dart';

/// Equirectangular world frame: x is longitude -180..180, y is latitude 90..-90.
abstract final class MapProjection {
  static const aspectRatio = 2.0;
  static const _maxLat = 90.0;
  static const _maxLng = 180.0;

  /// The place under a tap at [position] inside a map of [size].
  /// Taps outside the frame clamp to its edge.
  static GeoPoint toGeo(Offset position, Size size) {
    final x = (position.dx / size.width).clamp(0.0, 1.0);
    final y = (position.dy / size.height).clamp(0.0, 1.0);
    return GeoPoint(
      lat: _maxLat - y * 2 * _maxLat,
      lng: x * 2 * _maxLng - _maxLng,
    );
  }

  /// Where [point] sits inside a map of [size].
  static Offset toOffset(GeoPoint point, Size size) {
    return Offset(
      (point.lng + _maxLng) / (2 * _maxLng) * size.width,
      (_maxLat - point.lat) / (2 * _maxLat) * size.height,
    );
  }
}
