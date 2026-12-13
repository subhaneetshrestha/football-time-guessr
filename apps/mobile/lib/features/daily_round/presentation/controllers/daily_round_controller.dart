import 'package:flutter/foundation.dart';

import '../../../../core/clock.dart';
import '../../domain/daily_round.dart';
import '../../domain/daily_round_repository.dart';
import '../../domain/failure.dart';
import '../../domain/geo_point.dart';
import 'daily_round_state.dart';
import 'round_moves.dart' as moves;
import 'round_phase.dart';

/// Drives the daily round: loads it, then applies the moves in `round_moves`
/// against a clock.
///
/// A guess times out because the clock passed its deadline, not because a
/// timer fired. [state] is derived from the clock when read, and every action
/// applies the clock before it acts. [tick] only asks listeners to repaint.
class DailyRoundController extends ChangeNotifier {
  DailyRoundController(
    this._repository, {
    this.clock = DateTime.now,
    this.onRoundFinished,
  });

  final DailyRoundRepository _repository;

  /// The time source every deadline is measured against.
  final Clock clock;

  /// Called once each time the player plays the last photo.
  final void Function(DailyRound round)? onRoundFinished;

  DailyRoundState _progress = const DailyRoundLoading();
  bool _disposed = false;

  /// What the player is looking at, as of the clock now.
  DailyRoundState get state => moves.atTime(_progress, clock());

  /// Fetches the round. Call again to retry after a failure.
  Future<void> load() async {
    _emit(const DailyRoundLoading());
    try {
      final round = await _repository.fetchDaily();
      _emit(moves.startPhoto(round, 0, clock()));
    } on Failure catch (failure) {
      _emit(DailyRoundFailed(failure));
    }
  }

  /// Re-reads the clock and repaints while a guess is running.
  void tick() {
    if (_progress case DailyRoundPlaying(phase: Guessing())) {
      _emit(moves.atTime(_progress, clock()));
    }
  }

  void placePin(GeoPoint pin) => _act((state, _) => moves.dropPin(state, pin));

  void setYear(int year) => _act((state, _) => moves.chooseYear(state, year));

  /// Locks the guess in. Does nothing until the player has dropped a pin.
  void lockIn() => _act((state, _) => moves.lockIn(state));

  /// Moves to the next photo, or to full time after the last one. Works once
  /// the guess is locked in or timed out.
  void next() => _act(moves.nextPhoto);

  /// Applies the clock, then [move]. Listeners hear about it only if the move
  /// changed something.
  void _act(
    DailyRoundState Function(DailyRoundState state, DateTime now) move,
  ) {
    final now = clock();
    final current = moves.atTime(_progress, now);
    final next = move(current, now);
    if (identical(next, current)) {
      _store(current);
    } else {
      _emit(next);
      if (next case DailyRoundFinished(:final round)) {
        onRoundFinished?.call(round);
      }
    }
  }

  void _store(DailyRoundState state) {
    if (!_disposed) _progress = state;
  }

  void _emit(DailyRoundState state) {
    if (_disposed) return;
    _progress = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
