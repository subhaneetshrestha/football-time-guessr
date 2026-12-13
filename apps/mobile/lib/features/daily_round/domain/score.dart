import 'dart:math' as math;

import 'geo_point.dart';

/// Points a photo can earn for where it was taken, and again for when.
const maxPartPoints = 500;

/// Most a whole photo can earn.
const maxPhotoPoints = 2 * maxPartPoints;

/// A pin this close to the venue (km) counts as being inside the stadium.
const venueRadiusKm = 0.5;

/// Distance (km) over which location points halve.
const locationHalfLifeKm = 250.0;

/// Years over which time points halve.
const yearHalfLifeYears = 2.0;

/// How one guess scored. Points are derived here and never stored.
class PhotoScore {
  const PhotoScore({
    required this.distanceKm,
    required this.yearGap,
    required this.locationPoints,
    required this.yearPoints,
  });

  /// Km from the pin to the venue, or null when no pin was dropped.
  final double? distanceKm;
  final int yearGap;
  final int locationPoints;
  final int yearPoints;

  int get points => locationPoints + yearPoints;
}

/// Scores a guess exactly as `docs/scoring.md` specifies. With no [pin] the
/// location part is 0 and the year is still scored.
PhotoScore scoreGuess({
  required GeoPoint? pin,
  required int guessedYear,
  required GeoPoint venue,
  required int actualYear,
}) {
  final distanceKm = pin?.distanceKmTo(venue);
  final yearGap = (guessedYear - actualYear).abs();
  return PhotoScore(
    distanceKm: distanceKm,
    yearGap: yearGap,
    locationPoints: distanceKm == null ? 0 : locationPointsFor(distanceKm),
    yearPoints: yearPointsFor(yearGap),
  );
}

int locationPointsFor(double distanceKm) =>
    _decay(math.max(0, distanceKm - venueRadiusKm) / locationHalfLifeKm);

int yearPointsFor(int yearGap) => _decay(yearGap / yearHalfLifeYears);

int _decay(double halfLives) =>
    (maxPartPoints * math.pow(2, -halfLives)).round();
