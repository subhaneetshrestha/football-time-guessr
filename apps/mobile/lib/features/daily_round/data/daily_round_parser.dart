import '../domain/attribution.dart';
import '../domain/daily_round.dart';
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

/// [value] as a URL, or null unless it is a web page. It comes from the
/// server and is opened on tap, so no other scheme may get through.
Uri? _webUrl(String value) {
  final url = Uri.tryParse(value);
  if (url == null || !(url.isScheme('http') || url.isScheme('https'))) {
    return null;
  }
  return url;
}

/// One entry of `photos`.
RoundPhoto _parseRoundPhoto(Map<String, Object?> json) {
  final location = json.object('location');
  final attribution = json.object('attribution');
  return RoundPhoto(
    id: json.string('id'),
    imageUrl: json.string('imageUrl'),
    takenAt: DateTime.parse(json.string('takenAt')),
    title: json.string('title'),
    description: json.string('description'),
    location: GeoPoint(
      lat: location.number('lat'),
      lng: location.number('lng'),
    ),
    venueName: location.string('name'),
    attribution: Attribution(
      artist: attribution.string('artist'),
      license: attribution.string('license'),
      sourceUrl: _webUrl(attribution.string('sourceUrl')),
    ),
  );
}
