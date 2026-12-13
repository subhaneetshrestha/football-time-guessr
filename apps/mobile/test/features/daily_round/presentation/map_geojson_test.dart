import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/map/map_geojson.dart';

const _pin = GeoPoint(lat: 0, lng: 179.5);
const _answer = GeoPoint(lat: 0, lng: -179.5);

List<dynamic> _features(Map<String, dynamic> collection) =>
    collection['features'] as List<dynamic>;

void main() {
  test('markers tag the pin and the answer, longitude first', () {
    final features = _features(markersGeoJson(pin: _pin, answer: _answer));

    expect(features, hasLength(2));
    expect(features[0]['properties']['kind'], 'pin');
    expect(features[0]['geometry']['coordinates'], [179.5, 0.0]);
    expect(features[1]['properties']['kind'], 'answer');
  });

  test('there are no markers before a pin is dropped', () {
    expect(_features(markersGeoJson()), isEmpty);
  });

  test('there is no line until both the pin and the answer are known', () {
    expect(_features(arcGeoJson(pin: _pin)), isEmpty);
    expect(_features(arcGeoJson(answer: _answer)), isEmpty);
  });

  test('a line across the antimeridian is two lines that meet its edges', () {
    final feature = _features(arcGeoJson(pin: _pin, answer: _answer)).single;
    final lines = feature['geometry']['coordinates'] as List<dynamic>;

    expect(feature['geometry']['type'], 'MultiLineString');
    expect(lines, hasLength(2));
    expect((lines.first as List).last[0], 180.0);
    expect((lines.last as List).first[0], -180.0);
  });
}
