import '../../domain/daily_round.dart';
import '../../domain/geo_point.dart';
import '../../domain/guess_duration.dart';
import 'daily_round_state.dart';
import 'round_phase.dart';

/// Every move of the round as a pure function from one state to the next. A
/// move that does not apply to the state it is given returns that same
/// instance, so callers can tell a no-op by identity.
///
/// Moves never read a clock. The caller passes `now` to [atTime] and applies
/// it before each move, so a late tap cannot land after the deadline.

/// The first state of photo [index]: no pin, the middle year, a full clock.
DailyRoundPlaying startPhoto(
  DailyRound round,
  int index,
  DateTime now, {
  List<Settled> results = const [],
}) {
  final middle = (round.startYear + round.endYear) ~/ 2;
  return DailyRoundPlaying(
    round: round,
    index: index,
    phase: Guessing(
      pin: null,
      year: middle,
      deadline: now.add(guessDuration),
      remaining: guessDuration,
    ),
    results: results,
  );
}

/// [state] as of [now]: a guess past its deadline has timed out, and one still
/// open reports the time it has left.
DailyRoundState atTime(DailyRoundState state, DateTime now) {
  switch (state) {
    case DailyRoundPlaying(phase: final Guessing guessing) &&
        final DailyRoundPlaying playing:
      if (now.isBefore(guessing.deadline)) {
        final left = guessing.deadline.difference(now);
        return playing.withPhase(
          guessing.copyWith(
            remaining: left > guessDuration ? guessDuration : left,
          ),
        );
      }
      return playing.withPhase(
        Settled(pin: guessing.pin, year: guessing.year, timedOut: true),
      );
    default:
      return state;
  }
}

DailyRoundState dropPin(DailyRoundState state, GeoPoint pin) {
  switch (state) {
    case DailyRoundPlaying(phase: final Guessing guessing) &&
        final DailyRoundPlaying playing:
      return playing.withPhase(guessing.copyWith(pin: pin));
    default:
      return state;
  }
}

/// Moves the year, kept inside the round's timeline.
DailyRoundState chooseYear(DailyRoundState state, int year) {
  switch (state) {
    case DailyRoundPlaying(phase: final Guessing guessing, :final round) &&
        final DailyRoundPlaying playing:
      return playing.withPhase(
        guessing.copyWith(year: year.clamp(round.startYear, round.endYear)),
      );
    default:
      return state;
  }
}

/// Locks the guess in. Does nothing until the player has dropped a pin.
DailyRoundState lockIn(DailyRoundState state) {
  switch (state) {
    case DailyRoundPlaying(phase: Guessing(pin: final pin?, :final year)) &&
        final DailyRoundPlaying playing:
      return playing.withPhase(Settled(pin: pin, year: year, timedOut: false));
    default:
      return state;
  }
}

/// Moves on from a settled photo, adding it to the results: to the next one,
/// or to full time after the last. Does nothing while a guess is still open.
DailyRoundState nextPhoto(DailyRoundState state, DateTime now) {
  switch (state) {
    case DailyRoundPlaying(
          phase: final Settled settled,
          :final round,
          :final index,
          :final results,
        ) &&
        final DailyRoundPlaying playing:
      final all = [...results, settled];
      return playing.isLastPhoto
          ? DailyRoundFinished(round, all)
          : startPhoto(round, index + 1, now, results: all);
    default:
      return state;
  }
}
