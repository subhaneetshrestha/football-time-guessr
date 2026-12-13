import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/core/telemetry/error_source.dart';
import 'package:football_time_guessr/core/telemetry/http_error_details.dart';
import 'package:football_time_guessr/features/daily_round/domain/failure.dart';
import 'package:football_time_guessr/features/daily_round/domain/geo_point.dart';
import 'package:football_time_guessr/features/daily_round/domain/guess_duration.dart';
import 'package:football_time_guessr/features/daily_round/presentation/controllers/daily_round_controller.dart';

import '../../../../support/fake_round.dart';
import '../../../../support/fake_telemetry.dart';

const _pin = GeoPoint(lat: 1, lng: 2);
const _date = '2026-12-12';

/// An event as `tracked` lists it.
Map<String, Object> _ev(String name, [Map<String, Object> props = const {}]) =>
    {'event': name, ...props};

class _Harness {
  _Harness([List<Object>? results])
    : repository = FakeRepository(results ?? [fakeRound]) {
    controller = DailyRoundController(
      repository,
      clock: () => now,
      telemetry: telemetry,
    );
  }

  final FakeRepository repository;
  final telemetry = FakeTelemetry();
  late final DailyRoundController controller;
  DateTime now = DateTime(2026, 12, 12, 12);

  void advance(Duration by) => now = now.add(by);
}

void main() {
  test('loading the round reports round_started', () async {
    final h = _Harness();

    await h.controller.load();

    expect(h.telemetry.tracked, [
      _ev('round_started', {'round_date': _date, 'photo_count': 2}),
    ]);
  });

  test('a failed load reports its reason and the failed request', () async {
    const request = HttpErrorDetails(
      method: 'GET',
      path: '/rounds/daily',
      status: 503,
      requestId: 'abc',
    );
    final failure = const ServerFailure('down', request: request);
    final h = _Harness([failure]);

    await h.controller.load();

    expect(h.telemetry.tracked, [
      _ev('round_load_failed', {'reason': 'server'}),
    ]);
    expect(h.telemetry.errors, hasLength(1));
    expect(h.telemetry.errors.single.error, failure);
    expect(h.telemetry.errors.single.source, ErrorSource.http);
    expect(h.telemetry.errors.single.http?.properties, {
      'method': 'GET',
      'path': '/rounds/daily',
      'status': 503,
      'request_id': 'abc',
    });
  });

  test('each failure type maps to its reason', () async {
    final reasons = <String>[];
    for (final failure in <Failure>[
      const NetworkFailure('x'),
      const ServerFailure('x'),
      const InvalidDataFailure('x'),
    ]) {
      final h = _Harness([failure]);
      await h.controller.load();
      reasons.add(h.telemetry.events.single.properties['reason']! as String);
    }

    expect(reasons, ['network', 'server', 'invalid_response']);
  });

  test('retrying after a failure reports the retry, then the start', () async {
    final h = _Harness([const NetworkFailure('x'), fakeRound]);
    await h.controller.load();

    await h.controller.retry();

    expect(h.telemetry.events.map((e) => e.name), [
      'round_load_failed',
      'round_load_retried',
      'round_started',
    ]);
    expect(h.telemetry.tracked[1], _ev('round_load_retried'));
  });

  test('locking in reports the photo and the whole seconds left', () async {
    final h = _Harness();
    await h.controller.load();
    h.controller.placePin(_pin);
    h.advance(const Duration(milliseconds: 12500));

    h.controller.lockIn();

    expect(
      h.telemetry.tracked.last,
      _ev('guess_locked_in', {
        'round_date': _date,
        'photo_index': 0,
        'seconds_left': 28,
      }),
    );
  });

  test('a rejected lock-in without a pin reports nothing', () async {
    final h = _Harness();
    await h.controller.load();

    h.controller.lockIn();

    expect(h.telemetry.events.map((e) => e.name), ['round_started']);
  });

  test('a timeout reports once, with whether a pin was dropped', () async {
    final h = _Harness();
    await h.controller.load();
    h.controller.placePin(_pin);
    h.advance(guessDuration);

    h.controller.tick();
    h.controller.tick();
    h.controller.lockIn();

    expect(h.telemetry.tracked.skip(1), [
      _ev('guess_timed_out', {
        'round_date': _date,
        'photo_index': 0,
        'had_pin': true,
      }),
    ]);
  });

  test('a timeout seen only by the next action is still reported', () async {
    final h = _Harness();
    await h.controller.load();
    h.advance(guessDuration * 2);

    h.controller.next();

    expect(
      h.telemetry.tracked.skip(1).first,
      _ev('guess_timed_out', {
        'round_date': _date,
        'photo_index': 0,
        'had_pin': false,
      }),
    );
  });

  test('finishing the round reports the counts of each outcome', () async {
    final h = _Harness();
    await h.controller.load();
    h.controller.placePin(_pin);
    h.controller.lockIn();
    h.controller.next();
    h.advance(guessDuration);

    h.controller.next();

    expect(
      h.telemetry.tracked.last,
      _ev('round_completed', {
        'round_date': _date,
        'locked_in_count': 1,
        'timed_out_count': 1,
      }),
    );
    expect(
      h.telemetry.events
          .map((e) => e.name)
          .where((n) => n.startsWith('round_comp')),
      hasLength(1),
    );
  });

  test('zooming and opening the source report the current photo', () async {
    final h = _Harness();
    await h.controller.load();
    h.controller.placePin(_pin);
    h.controller.lockIn();
    h.controller.next();

    h.controller.photoZoomed();
    h.controller.attributionOpened();

    expect(h.telemetry.tracked.skip(2), [
      _ev('photo_zoomed', {'round_date': _date, 'photo_index': 1}),
      _ev('attribution_opened', {'round_date': _date, 'photo_index': 1}),
    ]);
  });
}
