import '../domain/attribution.dart';
import '../domain/daily_round.dart';
import '../domain/date_precision.dart';
import '../domain/difficulty.dart';
import '../domain/geo_point.dart';
import '../domain/round_photo.dart';
import 'json_reader.dart';

/// Parses the `GET /rounds/daily` payload, as documented in
/// `apps/api/docs/daily-round.md`. Throws [FormatException] on anything that
/// is not that payload.
DailyRound parseDailyRound(Object? json) {
  final root = asJsonObject(json);
  final timeline = root.object('timeline');
  final startYear = timeline.integer('startYear');
  final endYear = timeline.integer('endYear');
  if (startYear > endYear) {
    throw const FormatException('timeline starts after it ends');
  }
  final photos = root.objectList('photos').map(_parseRoundPhoto).toList();
  if (photos.isEmpty) throw const FormatException('the round has no photos');
  return DailyRound(
    date: root.string('date'),
    startYear: startYear,
    endYear: endYear,
    photos: photos,
  );
}

/// One entry of `photos`.
RoundPhoto _parseRoundPhoto(Map<String, Object?> json) {
  final location = json.object('location');
  final attribution = json.object('attribution');
  return RoundPhoto(
    id: json.string('id'),
    imageUrl: json.string('imageUrl'),
    takenAt: DateTime.parse(json.string('takenAt')),
    datePrecision: json.enumValue('datePrecision', DatePrecision.values),
    title: json.string('title'),
    description: json.string('description'),
    location: GeoPoint(
      lat: location.number('lat'),
      lng: location.number('lng'),
    ),
    venueName: location.string('name'),
    difficulty: json.enumValue('difficulty', Difficulty.values),
    attribution: Attribution(
      artist: attribution.string('artist'),
      license: attribution.string('license'),
      sourceUrl: attribution.string('sourceUrl'),
    ),
  );
}
