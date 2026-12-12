import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/data/daily_round_parser.dart';
import 'package:football_time_guessr/features/daily_round/domain/date_precision.dart';
import 'package:football_time_guessr/features/daily_round/domain/difficulty.dart';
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
    expect(photo.datePrecision, DatePrecision.day);
    expect(photo.difficulty, Difficulty.easy);
    expect(photo.venueName, 'Metalist Stadium');
    expect(photo.location, const GeoPoint(lat: 49.980858, lng: 36.261703));
    expect(photo.attribution.artist, 'Ailura');
    expect(photo.attribution.license, 'CC BY-SA 3.0 AT');
  });

  test('maps every precision and difficulty name', () {
    for (final precision in DatePrecision.values) {
      for (final difficulty in Difficulty.values) {
        final json = contractExample();
        final photo = (json['photos']! as List).single as Map<String, Object?>;
        photo['datePrecision'] = precision.name;
        photo['difficulty'] = difficulty.name;

        final mapped = parseDailyRound(json).photos.single;

        expect(mapped.datePrecision, precision);
        expect(mapped.difficulty, difficulty);
      }
    }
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
    expectRejected(
      'unknown difficulty',
      (j) => photo(j)['difficulty'] = 'brutal',
    );
    expectRejected(
      'unknown precision',
      (j) => photo(j)['datePrecision'] = 'hour',
    );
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
