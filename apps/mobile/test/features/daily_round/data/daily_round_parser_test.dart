import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/data/daily_round_parser.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';

import '../../../support/contract_example.dart';

void main() {
  test('maps the contract example to a domain round', () {
    final round = parseDailyRound(contractExample());

    expect(round.date, '2026-12-12');
    expect(round.startYear, 1872);
    expect(round.endYear, 2026);
    final photo = round.photos.single;
    expect(photo.id, 'Q3265412');
    expect(photo.year, 2012);
    expect(photo.venueName, 'Metalist Stadium');
    expect(photo.location, const GeoPoint(lat: 49.980858, lng: 36.261703));
    expect(photo.attribution.artist, 'Ailura');
    expect(photo.attribution.license, 'CC BY-SA 3.0 AT');
  });

  test('ignores contract fields the app does not read', () {
    final json = contractExample();
    final photo = (json['photos']! as List).single as Map<String, Object?>;
    photo['difficulty'] = 'brutal';
    photo['datePrecision'] = 'hour';

    expect(() => parseDailyRound(json), returnsNormally);
  });

  test('keeps http and https source pages and drops other schemes', () {
    Uri? sourceUrl(String value) {
      final json = contractExample();
      final photo = (json['photos']! as List).single as Map<String, Object?>;
      (photo['attribution']! as Map<String, Object?>)['sourceUrl'] = value;
      return parseDailyRound(json).photos.single.attribution.sourceUrl;
    }

    expect(
      sourceUrl('https://example.test/a'),
      Uri.parse('https://example.test/a'),
    );
    expect(
      sourceUrl('http://example.test/a'),
      Uri.parse('http://example.test/a'),
    );
    expect(sourceUrl('intent://evil'), isNull);
    expect(sourceUrl('javascript:alert(1)'), isNull);
    expect(sourceUrl('not a url'), isNull);
  });

  test('accepts whole-number coordinates', () {
    final json = contractExample();
    final photo = (json['photos']! as List).single as Map<String, Object?>;
    photo['location'] = {'lat': 50, 'lng': 36, 'name': 'Somewhere'};

    final mapped = parseDailyRound(json).photos.single;

    expect(mapped.location, const GeoPoint(lat: 50, lng: 36));
  });

  group('rejects a malformed payload', () {
    void expectRejected(
      String name,
      void Function(Map<String, Object?>) break_,
    ) {
      test(name, () {
        final json = contractExample();
        break_(json);
        expect(() => parseDailyRound(json), throwsFormatException);
      });
    }

    Map<String, Object?> photo(Map<String, Object?> json) =>
        (json['photos']! as List).single as Map<String, Object?>;

    expectRejected('missing timeline', (j) => j.remove('timeline'));
    expectRejected('bad takenAt', (j) => photo(j)['takenAt'] = 'last tuesday');
    expectRejected(
      'string latitude',
      (j) => photo(j)['location'] = {'lat': 'x', 'lng': 1, 'name': 'n'},
    );
    expectRejected('no photos', (j) => j['photos'] = <Object?>[]);
    expectRejected(
      'timeline reversed',
      (j) => j['timeline'] = {'startYear': 2030, 'endYear': 2026},
    );
    expectRejected('photo is not an object', (j) => j['photos'] = ['nope']);
  });

  test('rejects a payload that is not an object', () {
    expect(() => parseDailyRound([1, 2]), throwsFormatException);
  });
}
