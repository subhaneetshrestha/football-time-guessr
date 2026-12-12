import 'attribution.dart';
import 'geo_point.dart';

/// One photo of the daily round. [title] and [description] name the match, so
/// show them only after the player locked in a guess.
class RoundPhoto {
  const RoundPhoto({
    required this.id,
    required this.imageUrl,
    required this.takenAt,
    required this.title,
    required this.description,
    required this.location,
    required this.venueName,
    required this.attribution,
  });

  final String id;
  final String imageUrl;
  final DateTime takenAt;
  final String title;
  final String description;
  final GeoPoint location;
  final String venueName;
  final Attribution attribution;

  int get year => takenAt.year;
}
