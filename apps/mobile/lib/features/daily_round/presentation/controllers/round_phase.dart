import '../../domain/geo_point.dart';

/// Where the player is within one photo. Every phase carries the guess so
/// far: [pin] is null until the first tap on the map.
sealed class RoundPhase {
  const RoundPhase({required this.pin, required this.year});

  final GeoPoint? pin;
  final int year;
}

/// Choosing a pin and a year until [deadline].
final class Guessing extends RoundPhase {
  const Guessing({super.pin, required super.year, required this.deadline});

  /// When the guess times out.
  final DateTime deadline;

  Guessing copyWith({GeoPoint? pin, int? year}) => Guessing(
    pin: pin ?? this.pin,
    year: year ?? this.year,
    deadline: deadline,
  );
}

/// The guess is over and the answer is on show. When [timedOut] the whistle
/// went before the player locked in, so [pin] is whatever they had dropped
/// and they must move on themselves.
final class Settled extends RoundPhase {
  const Settled({super.pin, required super.year, required this.timedOut});

  final bool timedOut;
}
