import '../../../domain/geo_point.dart';
import '../../../domain/great_circle.dart';

/// Names that tie the GeoJSON this file writes to the layers that draw it.
abstract final class MapIds {
  static const markersSource = 'ftg-markers';
  static const arcSource = 'ftg-arc';
  static const markersLayer = 'ftg-markers-layer';
  static const arcLayer = 'ftg-arc-layer';
  static const kindProperty = 'kind';
  static const pinKind = 'pin';
  static const answerKind = 'answer';
}

Map<String, dynamic> _collection(List<Map<String, dynamic>> features) => {
  'type': 'FeatureCollection',
  'features': features,
};

List<double> _position(GeoPoint point) => [point.lng, point.lat];

Map<String, dynamic> _marker(GeoPoint point, String kind) => {
  'type': 'Feature',
  'properties': {MapIds.kindProperty: kind},
  'geometry': {'type': 'Point', 'coordinates': _position(point)},
};

/// The pin and the answer as GeoJSON points, each tagged with its kind.
Map<String, dynamic> markersGeoJson({GeoPoint? pin, GeoPoint? answer}) =>
    _collection([
      if (pin != null) _marker(pin, MapIds.pinKind),
      if (answer != null) _marker(answer, MapIds.answerKind),
    ]);

/// The line from the pin to the answer, empty until both are known. A path
/// across the antimeridian becomes a MultiLineString.
Map<String, dynamic> arcGeoJson({GeoPoint? pin, GeoPoint? answer}) {
  if (pin == null || answer == null) return _collection(const []);
  final segments = greatCircleArc(pin, answer);
  return _collection([
    {
      'type': 'Feature',
      'properties': const <String, dynamic>{},
      'geometry': {
        'type': 'MultiLineString',
        'coordinates': [
          for (final segment in segments) segment.map(_position).toList(),
        ],
      },
    },
  ]);
}
