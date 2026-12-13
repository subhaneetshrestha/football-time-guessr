import 'package:flutter/foundation.dart';

import '../../../../core/clock.dart';
import '../../domain/daily_round.dart';
import '../../../../core/telemetry/error_source.dart';
import '../../../../core/telemetry/telemetry.dart';
import '../../../../core/telemetry/telemetry_event.dart';
import '../../domain/daily_round_repository.dart';
import '../../domain/failure.dart';
import '../../domain/geo_point.dart';
import 'daily_round_state.dart';
import 'round_moves.dart' as moves;
import 'round_phase.dart';

/// Drives the daily round: loads it, then applies the moves in `round_moves`
/// against a clock. Reports what the player does to [telemetry].
///
/// A guess times out because the clock passed its deadline, not because a
/// timer fired. [state] is derived from the clock when read, and every action
/// applies the clock before it acts. [tick] only asks listeners to repaint.
class DailyRoundController extends ChangeNotifier {
  DailyRoundController(
    this._repository, {
    this.clock = DateTime.now,
    this.onRoundFinished,
    this.telemetry = const NoopTelemetry(),
  });

  final DailyRoundRepository _repository;

  /// The time source every deadline is measured against.
  final Clock clock;

  final void Function(DailyRound round)? onRoundFinished;
  final Telemetry telemetry;

  DailyRoundState _progress = const DailyRoundLoading();
  bool _disposed = false;
  int _lockedInCount = 0;
  int _timedOutCount = 0;

  /// What the player is looking at, as of the clock now.
  DailyRoundState get state => moves.atTime(_progress, clock());

  /// Fetches the round. Call again to retry after a failure.
  Future<void> load() async {
    _emit(const DailyRoundLoading());
    try {
      final round = await _repository.fetchDaily();
      _lockedInCount = 0;
      _timedOutCount = 0;
      telemetry.track(
        RoundStarted(roundDate: round.date, photoCount: round.photos.length),
      );
      _emit(moves.startPhoto(round, 0, clock()));
    } on Failure catch (failure, stack) {
      telemetry.track(RoundLoadFailed(_reason(failure)));
      telemetry.captureError(
        failure,
        stack,
        ErrorSource.http,
        http: failure.request,
      );
      _emit(DailyRoundFailed(failure));
    }
  }

  /// The player asked to load again after a failure.
  Future<void> retry() {
    telemetry.track(const RoundLoadRetried());
    return load();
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

  /// The player zoomed the photo or opened it full screen.
  void photoZoomed() {
    if (state case DailyRoundPlaying(:final round, :final index)) {
      telemetry.track(PhotoZoomed(roundDate: round.date, photoIndex: index));
    }
  }

  /// The player opened the photo's source page.
  void attributionOpened() {
    if (state case DailyRoundPlaying(:final round, :final index)) {
      telemetry.track(
        AttributionOpened(roundDate: round.date, photoIndex: index),
      );
    }
  }

  /// Applies the clock, then [move]. Listeners hear about it only if the move
  /// changed something.
  void _act(
    DailyRoundState Function(DailyRoundState state, DateTime now) move,
  ) {
    final now = clock();
    final current = moves.atTime(_progress, now);
    final next = move(current, now);
    _store(current);
    if (!identical(next, current)) _emit(next);
  }

  void _store(DailyRoundState state) {
    if (!_disposed) _record(state);
  }

  void _emit(DailyRoundState state) {
    if (_disposed) return;
    _record(state);
    notifyListeners();
  }

  /// Makes [next] the current state, reporting the guess, timeout, or full
  /// time it ends. Every state change passes through here, so each is
  /// reported once.
  void _record(DailyRoundState next) {
    final previous = _progress;
    _progress = next;
    switch ((previous, next)) {
      case (
        DailyRoundPlaying(phase: final Guessing guessing, :final round) &&
            final DailyRoundPlaying before,
        DailyRoundPlaying(phase: final Settled settled),
      ):
        if (settled.timedOut) {
          _timedOutCount++;
          telemetry.track(
            GuessTimedOut(
              roundDate: round.date,
              photoIndex: before.index,
              hadPin: settled.pin != null,
            ),
          );
        } else {
          _lockedInCount++;
          telemetry.track(
            GuessLockedIn(
              roundDate: round.date,
              photoIndex: before.index,
              secondsLeft: _secondsLeft(guessing),
            ),
          );
        }
      case (DailyRoundPlaying(), DailyRoundFinished(:final round)):
        onRoundFinished?.call(round);
        telemetry.track(
          RoundCompleted(
            roundDate: round.date,
            lockedInCount: _lockedInCount,
            timedOutCount: _timedOutCount,
          ),
        );
      default:
    }
  }

  /// Whole seconds left, rounded up like the countdown shows them.
  static int _secondsLeft(Guessing guessing) =>
      (guessing.remaining.inMilliseconds / Duration.millisecondsPerSecond)
          .ceil();

  static LoadFailureReason _reason(Failure failure) => switch (failure) {
    NetworkFailure() => LoadFailureReason.network,
    ServerFailure() => LoadFailureReason.server,
    InvalidDataFailure() => LoadFailureReason.invalidResponse,
  };

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
