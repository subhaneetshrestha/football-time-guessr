import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/reminders/domain/local_zone.dart';
import 'package:football_time_guessr/features/reminders/domain/plan_reminders.dart';
import 'package:football_time_guessr/features/reminders/domain/planned_reminder.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_time.dart';

import '../../../support/tz_zone.dart';

/// Every case plans in a named zone, so none depends on the machine's zone.
void main() {
  setUpAll(TzZone.initialize);

  final nineAm = ReminderTime.defaultTime;

  List<DateTime> fireTimes(List<PlannedReminder> plan) => [
    for (final reminder in plan) reminder.fireAtUtc,
  ];

  group('planReminders', () {
    test('default time plans one reminder a day for a week', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 7),
        lastFinishedRoundDate: null,
        zone: TzZone('Etc/UTC'),
      );

      expect(fireTimes(plan), [
        for (var day = 12; day <= 18; day++) DateTime.utc(2026, 12, day, 9),
      ]);
    });

    test('a time already past today starts tomorrow', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 9, 0, 1),
        lastFinishedRoundDate: null,
        zone: TzZone('Etc/UTC'),
      );

      expect(plan, hasLength(6));
      expect(plan.first.fireAtUtc, DateTime.utc(2026, 12, 13, 9));
    });

    test('a reminder exactly now is not in the future', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 9),
        lastFinishedRoundDate: null,
        zone: TzZone('Etc/UTC'),
      );

      expect(plan.first.fireAtUtc, DateTime.utc(2026, 12, 13, 9));
    });

    test('a finished round skips exactly that day', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 7),
        lastFinishedRoundDate: DateTime.utc(2026, 12, 12),
        zone: TzZone('Etc/UTC'),
      );

      expect(fireTimes(plan), [
        for (var day = 13; day <= 18; day++) DateTime.utc(2026, 12, day, 9),
      ]);
    });

    test('a finished round in the middle of the week leaves the rest', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 7),
        lastFinishedRoundDate: DateTime.utc(2026, 12, 14),
        zone: TzZone('Etc/UTC'),
      );

      expect(plan, hasLength(6));
      expect(fireTimes(plan), isNot(contains(DateTime.utc(2026, 12, 14, 9))));
    });

    test('a finished round long ago skips nothing', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2026, 12, 12, 7),
        lastFinishedRoundDate: DateTime.utc(2026, 12, 1),
        zone: TzZone('Etc/UTC'),
      );

      expect(plan, hasLength(7));
    });

    test('08:00 in Tokyo fires the evening before in UTC and announces that '
        'UTC date', () {
      final plan = planReminders(
        time: ReminderTime(hour: 8, minute: 0),
        now: DateTime.utc(2026, 12, 12, 15), // 00:00 on the 13th in Tokyo
        lastFinishedRoundDate: DateTime.utc(2026, 12, 12),
        zone: TzZone('Asia/Tokyo'),
      );

      // 08:00 JST on the 13th is 23:00 UTC on the 12th, the round just
      // finished, so it is skipped and the next one is 23:00 UTC on the 13th.
      expect(plan.first.fireAtUtc, DateTime.utc(2026, 12, 13, 23));
      expect(plan, hasLength(6));
    });

    test('20:00 in New York fires after UTC midnight and announces the next '
        'UTC date', () {
      final plan = planReminders(
        time: ReminderTime(hour: 20, minute: 0),
        now: DateTime.utc(2026, 12, 12, 15),
        lastFinishedRoundDate: null,
        zone: TzZone('America/New_York'),
      );

      // 20:00 EST on the 12th is 01:00 UTC on the 13th.
      expect(plan.first.fireAtUtc, DateTime.utc(2026, 12, 13, 1));
      expect(plan.first.id, _idOf(DateTime.utc(2026, 12, 13)));
    });

    test('a finished round in a far zone skips the reminder that announces '
        'it, not the one on its local date', () {
      final plan = planReminders(
        time: ReminderTime(hour: 20, minute: 0),
        now: DateTime.utc(2026, 12, 12, 15),
        lastFinishedRoundDate: DateTime.utc(2026, 12, 13),
        zone: TzZone('America/New_York'),
      );

      expect(plan.first.fireAtUtc, DateTime.utc(2026, 12, 14, 1));
    });

    test('keeps the wall-clock time across the spring DST change', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2027, 3, 12, 12),
        lastFinishedRoundDate: null,
        zone: TzZone('America/New_York'),
      );

      expect(fireTimes(plan).take(4), [
        DateTime.utc(2027, 3, 12, 14), // EST, UTC-5
        DateTime.utc(2027, 3, 13, 14),
        DateTime.utc(2027, 3, 14, 13), // EDT from 02:00 on the 14th, UTC-4
        DateTime.utc(2027, 3, 15, 13),
      ]);
    });

    test('keeps the wall-clock time across the autumn DST change', () {
      final plan = planReminders(
        time: nineAm,
        now: DateTime.utc(2027, 11, 5, 12),
        lastFinishedRoundDate: null,
        zone: TzZone('America/New_York'),
      );

      expect(fireTimes(plan).take(4), [
        DateTime.utc(2027, 11, 5, 13), // EDT
        DateTime.utc(2027, 11, 6, 13),
        DateTime.utc(2027, 11, 7, 14), // EST from 02:00 on the 7th
        DateTime.utc(2027, 11, 8, 14),
      ]);
    });

    test('two candidates on one UTC date keep the first', () {
      // 19:30 on Mar 13 is 00:30 UTC on the 14th. Spring forward makes 19:30
      // on Mar 14 land at 23:30 UTC the same day.
      final plan = planReminders(
        time: ReminderTime(hour: 19, minute: 30),
        now: DateTime.utc(2027, 3, 13, 12),
        lastFinishedRoundDate: null,
        zone: TzZone('America/New_York'),
        days: 2,
      );

      expect(plan, [
        PlannedReminder(
          id: _idOf(DateTime.utc(2027, 3, 14)),
          fireAtUtc: DateTime.utc(2027, 3, 14, 0, 30),
        ),
      ]);
    });

    test('ids are unique, stable across calls, and are the UTC day number', () {
      List<PlannedReminder> plan(DateTime now) => planReminders(
        time: nineAm,
        now: now,
        lastFinishedRoundDate: null,
        zone: TzZone('Europe/London'),
      );

      final morning = plan(DateTime.utc(2026, 12, 12, 7));
      final later = plan(DateTime.utc(2026, 12, 13, 7));

      expect(morning.map((r) => r.id).toSet(), hasLength(morning.length));
      expect(plan(DateTime.utc(2026, 12, 12, 7)), morning);
      expect(morning.first.id, 20799); // 2026-12-12, days since 1970-01-01
      // Tomorrow's plan reuses the ids of the days it shares with today's.
      expect(
        later.map((r) => r.id),
        morning.map((r) => r.id).skip(1).followedBy([morning.last.id + 1]),
      );
    });

    test('the system zone plans in the machine zone', () {
      final now = DateTime.now().toUtc();
      final plan = planReminders(
        time: nineAm,
        now: now,
        lastFinishedRoundDate: null,
        zone: const SystemZone(),
      );

      expect(plan.length, inInclusiveRange(6, 7));
      for (final reminder in plan) {
        expect(reminder.fireAtUtc.isAfter(now), isTrue);
        expect(reminder.fireAtUtc.toLocal().hour, 9);
      }
    });
  });

  group('ReminderTime', () {
    test('rejects values outside a day', () {
      expect(() => ReminderTime(hour: 24, minute: 0), throwsRangeError);
      expect(() => ReminderTime(hour: 0, minute: 60), throwsRangeError);
      expect(() => ReminderTime(hour: -1, minute: 0), throwsRangeError);
    });

    test('round-trips through minutes of day', () {
      final time = ReminderTime(hour: 17, minute: 45);

      expect(ReminderTime.fromMinutesOfDay(time.minutesOfDay), time);
      expect(ReminderTime.fromMinutesOfDay(24 * 60), isNull);
      expect(ReminderTime.fromMinutesOfDay(-1), isNull);
    });
  });
}

int _idOf(DateTime utcDate) => utcDate.difference(DateTime.utc(1970)).inDays;
