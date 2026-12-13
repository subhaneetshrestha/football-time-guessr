import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/guess_duration.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/daily_round_controller.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/daily_round_state.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/round_phase.dart';

import '../../../../support/fake_round.dart';

const _pin = GeoPoint(lat: 1, lng: 2);

final _timedOut = isA<Settled>().having((p) => p.timedOut, 'timedOut', true);
final _lockedIn = isA<Settled>().having((p) => p.timedOut, 'timedOut', false);

class _Harness {
  DateTime now = DateTime(2026, 12, 12, 12);
  late final controller = DailyRoundController(
    FakeRepository([fakeRound]),
    clock: () => now,
  );

  void advance(Duration by) => now = now.add(by);

  RoundPhase get phase => (controller.state as DailyRoundPlaying).phase;
  Duration get remaining => switch (phase) {
    Guessing(:final remaining) => remaining,
    Settled() => Duration.zero,
  };
  int get index => (controller.state as DailyRoundPlaying).index;
}

Future<_Harness> _loaded() async {
  final harness = _Harness();
  await harness.controller.load();
  return harness;
}

void main() {
  test('a new photo gives the full 40 seconds', () async {
    final h = await _loaded();

    expect(h.phase, isA<Guessing>());
    expect(h.remaining, guessDuration);
  });

  test('time ticks down and the guess is open until the deadline', () async {
    final h = await _loaded();

    h.advance(const Duration(seconds: 25));
    expect(h.remaining, const Duration(seconds: 15));
    expect(h.phase, isA<Guessing>());

    h.advance(const Duration(milliseconds: 14999));
    expect(h.phase, isA<Guessing>());
  });

  test('the guess times out when the clock passes the deadline', () async {
    final h = await _loaded();
    h.controller.placePin(_pin);

    h.advance(guessDuration);

    final phase = h.phase;
    expect(phase, isA<Settled>().having((p) => p.timedOut, 'timedOut', true));
    expect(phase.pin, _pin);
    expect(h.remaining, Duration.zero);
  });

  test('a timeout needs no tick to be seen', () async {
    final h = await _loaded();
    var notified = 0;
    h.controller.addListener(() => notified++);

    h.advance(guessDuration + const Duration(seconds: 5));

    expect(h.phase, _timedOut);
    expect(notified, 0);
  });

  test('a tick after the deadline repaints with the timed-out state', () async {
    final h = await _loaded();
    var notified = 0;
    h.controller.addListener(() => notified++);

    h.advance(guessDuration);
    h.controller.tick();

    expect(notified, 1);
    expect(h.phase, _timedOut);
  });

  test('a lock-in after the deadline is refused', () async {
    final h = await _loaded();
    h.controller.placePin(_pin);
    h.advance(guessDuration + const Duration(milliseconds: 1));

    h.controller.lockIn();

    expect(h.phase, _timedOut);
  });

  test('pins and years are ignored once time is up', () async {
    final h = await _loaded();
    h.advance(guessDuration);

    h.controller.placePin(_pin);
    h.controller.setYear(1900);

    final phase = h.phase as Settled;
    expect(phase.timedOut, isTrue);
    expect(phase.pin, isNull);
    expect(phase.year, isNot(1900));
  });

  test('lock-in needs a pin', () async {
    final h = await _loaded();

    h.controller.lockIn();

    expect(h.phase, isA<Guessing>());
  });

  test('locking in stops the clock', () async {
    final h = await _loaded();
    h.controller.placePin(_pin);
    h.advance(const Duration(seconds: 10));

    h.controller.lockIn();
    h.advance(guessDuration * 2);

    expect(h.phase, _lockedIn);
    expect(h.remaining, Duration.zero);
  });

  test('a timed-out photo waits for Next, which restarts the clock', () async {
    final h = await _loaded();
    h.advance(guessDuration * 3);
    expect(h.phase, _timedOut);
    expect(h.index, 0);

    h.controller.next();

    expect(h.index, 1);
    expect(h.phase, isA<Guessing>());
    expect(h.remaining, guessDuration);
  });

  test('Next does nothing while a guess is still open', () async {
    final h = await _loaded();

    h.controller.next();

    expect(h.index, 0);
    expect(h.phase, isA<Guessing>());
  });

  test('Next after the last photo goes to full time', () async {
    final h = await _loaded();
    h.advance(guessDuration);
    h.controller.next();
    h.advance(guessDuration);

    h.controller.next();

    final finished = h.controller.state as DailyRoundFinished;
    expect(finished.results, hasLength(2));
    expect(finished.results.every((result) => result.timedOut), isTrue);
  });

  test(
    'remaining never exceeds the full time if the clock steps back',
    () async {
      final h = await _loaded();

      h.advance(const Duration(seconds: -3));

      expect(h.remaining, guessDuration);
    },
  );
}
