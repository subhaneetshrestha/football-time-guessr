import 'round_photo.dart';

/// The photos everyone plays on one UTC day, easiest first.
class DailyRound {
  const DailyRound({
    required this.date,
    required this.startYear,
    required this.endYear,
    required this.photos,
  });

  final String date;

  /// Year of the oldest photo in the whole catalog.
  final int startYear;

  /// Year of [date].
  final int endYear;
  final List<RoundPhoto> photos;
}
