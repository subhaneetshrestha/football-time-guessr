import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/guess_duration.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/daily_round_state.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/round_moves.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/round_phase.dart';

import '../../../../support/fake_round.dart';

const _pin = GeoPoint(lat: 1, lng: 2);
final _start = DateTime(2026, 12, 12, 12);

DailyRoundPlaying _first() => startPhoto(fakeRound, 0, _start);

RoundPhase _phase(DailyRoundState state) => (state as DailyRoundPlaying).phase;

void main() {
  group('startPhoto', () {
    test('opens a full-length guess on the middle year with no pin', () {
      final phase = _phase(_first()) as Guessing;

      expect(phase.pin, isNull);
      expect(phase.year, (1872 + 2026) ~/ 2);
      expect(phase.deadline, _start.add(guessDuration));
      expect(phase.remaining, guessDuration);
    });
  });

  group('atTime', () {
    test('reports the time left before the deadline', () {
      final now = _start.add(const Duration(seconds: 25));

      final phase = _phase(atTime(_first(), now)) as Guessing;

      expect(phase.remaining, const Duration(seconds: 15));
    });

    test('never reports more than the full time if the clock steps back', () {
      final now = _start.add(const Duration(seconds: -3));

      final phase = _phase(atTime(_first(), now)) as Guessing;

      expect(phase.remaining, guessDuration);
    });

    test('times a guess out at its deadline, keeping the pin and year', () {
      final dropped = dropPin(_first(), _pin);

      final phase =
          _phase(atTime(dropped, _start.add(guessDuration))) as Settled;

      expect(phase.timedOut, isTrue);
      expect(phase.pin, _pin);
    });

    test('leaves a settled photo and the other states alone', () {
      final settled = lockIn(dropPin(_first(), _pin));
      const loading = DailyRoundLoading();

      expect(atTime(settled, _start.add(guessDuration * 3)), same(settled));
      expect(atTime(loading, _start), same(loading));
    });
  });

  group('dropPin and chooseYear', () {
    test('change an open guess', () {
      final moved = chooseYear(dropPin(_first(), _pin), 1999);

      final phase = _phase(moved) as Guessing;
      expect(phase.pin, _pin);
      expect(phase.year, 1999);
      expect(phase.deadline, _start.add(guessDuration));
    });

    test('keep the year inside the timeline', () {
      expect(_phase(chooseYear(_first(), 1000)).year, 1872);
      expect(_phase(chooseYear(_first(), 3000)).year, 2026);
    });

    test('do nothing once the guess is settled', () {
      final settled = atTime(_first(), _start.add(guessDuration));

      expect(dropPin(settled, _pin), same(settled));
      expect(chooseYear(settled, 1900), same(settled));
    });
  });

  group('lockIn', () {
    test('needs a pin', () {
      final first = _first();

      expect(lockIn(first), same(first));
    });

    test('settles the guess as made, not timed out', () {
      final phase = _phase(lockIn(chooseYear(dropPin(_first(), _pin), 1990)));

      expect(phase, isA<Settled>());
      expect((phase as Settled).timedOut, isFalse);
      expect(phase.pin, _pin);
      expect(phase.year, 1990);
    });
  });

  group('nextPhoto', () {
    test('waits while the guess is open', () {
      final first = _first();

      expect(nextPhoto(first, _start), same(first));
    });

    test('starts the next photo from the given time', () {
      final later = _start.add(const Duration(minutes: 3));
      final settled = lockIn(dropPin(_first(), _pin));

      final next = nextPhoto(settled, later) as DailyRoundPlaying;

      expect(next.index, 1);
      expect((next.phase as Guessing).deadline, later.add(guessDuration));
    });

    test('goes to full time after the last photo', () {
      final last = startPhoto(fakeRound, 1, _start);
      final settled = lockIn(dropPin(last, _pin));

      expect(nextPhoto(settled, _start), isA<DailyRoundFinished>());
    });

    test('carries every settled guess forward to full time', () {
      final first = chooseYear(dropPin(_first(), _pin), 1990);
      final second = nextPhoto(lockIn(first), _start) as DailyRoundPlaying;
      expect(second.results, hasLength(1));
      expect(second.results.single.pin, _pin);
      expect(second.results.single.year, 1990);

      final timedOut = atTime(second, _start.add(guessDuration));
      final done = nextPhoto(timedOut, _start) as DailyRoundFinished;

      expect(done.results, hasLength(2));
      expect(done.results.first.year, 1990);
      expect(done.results.last.timedOut, isTrue);
      expect(done.results.last.pin, isNull);
    });
  });
}
