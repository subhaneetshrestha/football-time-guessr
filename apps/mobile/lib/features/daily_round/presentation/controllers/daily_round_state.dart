import '../../domain/daily_round.dart';
import '../../domain/failure.dart';
import '../../domain/round_photo.dart';
import 'round_phase.dart';

/// Everything the daily-round screen can be showing.
sealed class DailyRoundState {
  const DailyRoundState();
}

final class DailyRoundLoading extends DailyRoundState {
  const DailyRoundLoading();
}

final class DailyRoundFailed extends DailyRoundState {
  const DailyRoundFailed(this.failure);

  final Failure failure;
}

final class DailyRoundPlaying extends DailyRoundState {
  const DailyRoundPlaying({
    required this.round,
    required this.index,
    required this.phase,
    this.results = const [],
  });

  final DailyRound round;
  final int index;
  final RoundPhase phase;

  /// How each finished photo was settled, in order: one per photo before
  /// [index].
  final List<Settled> results;

  DailyRoundPlaying withPhase(RoundPhase phase) => DailyRoundPlaying(
    round: round,
    index: index,
    phase: phase,
    results: results,
  );

  RoundPhoto get photo => round.photos[index];
  bool get isLastPhoto => index == round.photos.length - 1;
}

/// Every photo has been played.
final class DailyRoundFinished extends DailyRoundState {
  const DailyRoundFinished(this.round, this.results);

  final DailyRound round;

  /// How each photo was settled, in order.
  final List<Settled> results;
}
