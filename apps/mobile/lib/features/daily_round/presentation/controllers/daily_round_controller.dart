import 'package:flutter/foundation.dart';

import '../../domain/daily_round.dart';
import '../../domain/daily_round_repository.dart';
import '../../domain/failure.dart';
import '../../domain/geo_point.dart';
import '../../domain/guess_duration.dart';
import 'daily_round_state.dart';
import 'round_phase.dart';

/// Reads the current time. Injected so tests can move it.
typedef Clock = DateTime Function();

/// Drives the daily round: loading, guessing against a clock, revealing and
/// moving on.
///
/// A guess times out because the clock passed its deadline, not because a
/// timer fired. [state] and [remaining] are derived from the clock when read,
/// and every action applies the clock before it acts, so a late tap can never
/// land after the deadline. [tick] only asks listeners to repaint.
class DailyRoundController extends ChangeNotifier {
  DailyRoundController(this._repository, {this.clock = DateTime.now});

  final DailyRoundRepository _repository;

  /// The time source every deadline is measured against.
  final Clock clock;

  DailyRoundState _progress = const DailyRoundLoading();

  /// What the player is looking at, as of the clock now.
  DailyRoundState get state => _atTime(_progress, clock());

  /// Time left on the current guess, at most the full [guessDuration].
  Duration get remaining {
    final progress = _progress;
    if (progress is! DailyRoundPlaying) return Duration.zero;
    final phase = progress.phase;
    if (phase is! Guessing) return Duration.zero;
    final left = phase.deadline.difference(clock());
    if (left.isNegative) return Duration.zero;
    return left > guessDuration ? guessDuration : left;
  }

  /// Fetches the round. Call again to retry after a failure.
  Future<void> load() async {
    _emit(const DailyRoundLoading());
    try {
      final round = await _repository.fetchDaily();
      _emit(_startPhoto(round, 0));
    } on Failure catch (failure) {
      _emit(DailyRoundFailed(failure));
    }
  }

  /// Re-reads the clock and repaints while a guess is running.
  void tick() {
    final wasGuessing = _openGuess != null;
    _applyClock();
    if (wasGuessing) _emit(_progress);
  }

  void placePin(GeoPoint pin) =>
      _changeGuess((playing, guessing) => guessing.copyWith(pin: pin));

  void setYear(int year) => _changeGuess(
    (playing, guessing) => guessing.copyWith(
      year: year.clamp(playing.round.startYear, playing.round.endYear),
    ),
  );

  /// Locks the guess in. Does nothing until the player has dropped a pin.
  void lockIn() => _changeGuess(
    (playing, guessing) => guessing.pin == null
        ? null
        : Settled(pin: guessing.pin, year: guessing.year, timedOut: false),
  );

  /// Moves to the next photo, or to full time after the last one. Works once
  /// the guess is locked in or timed out.
  void next() {
    _applyClock();
    final current = _progress;
    if (current is! DailyRoundPlaying || current.phase is Guessing) return;
    _emit(
      current.isLastPhoto
          ? DailyRoundFinished(current.round)
          : _startPhoto(current.round, current.index + 1),
    );
  }

  DailyRoundState _atTime(DailyRoundState progress, DateTime now) {
    if (progress is! DailyRoundPlaying) return progress;
    final phase = progress.phase;
    if (phase is! Guessing || now.isBefore(phase.deadline)) return progress;
    return progress.withPhase(
      Settled(pin: phase.pin, year: phase.year, timedOut: true),
    );
  }

  void _applyClock() => _progress = _atTime(_progress, clock());

  /// The playing state while a guess is open, else null.
  DailyRoundPlaying? get _openGuess {
    final current = _progress;
    return current is DailyRoundPlaying && current.phase is Guessing
        ? current
        : null;
  }

  /// Applies the clock, then [change] to the open guess; it returns the new
  /// phase, or null to leave the guess alone. Ignored once the guess is over.
  void _changeGuess(
    RoundPhase? Function(DailyRoundPlaying playing, Guessing guessing) change,
  ) {
    _applyClock();
    final playing = _openGuess;
    if (playing == null) return;
    final next = change(playing, playing.phase as Guessing);
    if (next != null) _emit(playing.withPhase(next));
  }

  DailyRoundPlaying _startPhoto(DailyRound round, int index) {
    final middle = (round.startYear + round.endYear) ~/ 2;
    return DailyRoundPlaying(
      round: round,
      index: index,
      phase: Guessing(
        pin: null,
        year: middle,
        deadline: clock().add(guessDuration),
      ),
    );
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit(DailyRoundState state) {
    if (_disposed) return;
    _progress = state;
    notifyListeners();
  }
}
