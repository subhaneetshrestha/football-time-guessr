import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/score.dart';

const _kyiv = GeoPoint(lat: 50.4333, lng: 30.5214);
const _wembley = GeoPoint(lat: 51.556, lng: -0.2796);
const _metalist = GeoPoint(lat: 49.980858, lng: 36.261703);

void main() {
  group('location points', () {
    const vectors = [
      (0.0, 500),
      (0.5, 500),
      (1.0, 499),
      (5.0, 494),
      (25.0, 467),
      (100.0, 379),
      (250.0, 250),
      (500.0, 125),
      (1000.0, 31),
      (2000.0, 2),
      (5000.0, 0),
    ];
    for (final (km, points) in vectors) {
      test('$km km is $points', () {
        expect(locationPointsFor(km), points);
      });
    }
  });

  group('year points', () {
    const vectors = [
      (0, 500),
      (1, 354),
      (2, 250),
      (3, 177),
      (5, 88),
      (10, 16),
      (20, 0),
    ];
    for (final (gap, points) in vectors) {
      test('a gap of $gap years is $points', () {
        expect(yearPointsFor(gap), points);
      });
    }
  });

  group('pin against venue', () {
    test('Kyiv to Kharkiv is 411.497 km and 160 points', () {
      final score = scoreGuess(
        pin: _kyiv,
        guessedYear: 2000,
        venue: _metalist,
        actualYear: 2000,
      );
      expect(score.distanceKm, closeTo(411.497, 0.001));
      expect(score.locationPoints, 160);
    });

    test('Wembley to Kharkiv is 2548.903 km and 0 points', () {
      final score = scoreGuess(
        pin: _wembley,
        guessedYear: 2000,
        venue: _metalist,
        actualYear: 2000,
      );
      expect(score.distanceKm, closeTo(2548.903, 0.001));
      expect(score.locationPoints, 0);
    });

    test('across the antimeridian is 111.195 km and 368 points', () {
      final score = scoreGuess(
        pin: const GeoPoint(lat: 0, lng: 179.5),
        guessedYear: 2000,
        venue: const GeoPoint(lat: 0, lng: -179.5),
        actualYear: 2000,
      );
      expect(score.distanceKm, closeTo(111.195, 0.001));
      expect(score.locationPoints, 368);
    });
  });

  group('scoreGuess', () {
    test('no pin scores 0 for location and the guessed year for time', () {
      final score = scoreGuess(
        pin: null,
        guessedYear: 1949,
        venue: _metalist,
        actualYear: 2001,
      );
      expect(score.distanceKm, isNull);
      expect(score.yearGap, 52);
      expect(score.locationPoints, 0);
      expect(score.yearPoints, 0);
      expect(score.points, 0);
    });

    test('no pin still earns the time part of an exact year', () {
      final score = scoreGuess(
        pin: null,
        guessedYear: 2001,
        venue: _metalist,
        actualYear: 2001,
      );
      expect(score.locationPoints, 0);
      expect(score.points, 500);
    });

    test('adds the two parts, each rounded on its own', () {
      final score = scoreGuess(
        pin: _metalist,
        guessedYear: 1999,
        venue: _metalist,
        actualYear: 2001,
      );
      expect(score.yearGap, 2);
      expect(score.points, 500 + 250);
    });

    test('a perfect guess is the maximum', () {
      final score = scoreGuess(
        pin: _metalist,
        guessedYear: 2001,
        venue: _metalist,
        actualYear: 2001,
      );
      expect(score.points, maxPhotoPoints);
    });
  });
}
