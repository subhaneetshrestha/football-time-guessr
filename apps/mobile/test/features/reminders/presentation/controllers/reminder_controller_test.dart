import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_settings.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_time.dart';
import 'package:football_time_guessr/features/reminders/presentation/controllers/reminder_controller.dart';
import 'package:football_time_guessr/features/reminders/presentation/controllers/reminder_notice.dart';

import '../../../../support/fake_reminders.dart';

void main() {
  final nineAm = ReminderTime.defaultTime;
  final today = DateTime.utc(2026, 12, 12);

  late FakeScheduler scheduler;
  late FakeReminderStore store;
  late ReminderController controller;

  void setUpWith({
    ReminderSettings settings = const RemindersNotAsked(),
    DateTime? lastFinished,
    bool grant = true,
  }) {
    scheduler = FakeScheduler(grantPermission: grant);
    store = FakeReminderStore(settings: settings, lastFinished: lastFinished);
    controller = fakeReminderController(scheduler: scheduler, store: store);
  }

  tearDown(() => controller.dispose());

  group('sync on start', () {
    test('schedules a week of reminders for a player who opted in', () async {
      setUpWith(settings: RemindersOn(nineAm));

      await controller.sync();

      expect(scheduler.scheduled.map((r) => r.fireAtUtc), [
        for (var day = 12; day <= 18; day++) DateTime.utc(2026, 12, day, 9),
      ]);
      expect(controller.settings, isA<RemindersOn>());
    });

    test('skips the round the player already finished', () async {
      setUpWith(settings: RemindersOn(nineAm), lastFinished: today);

      await controller.sync();

      expect(
        scheduler.scheduled.first.fireAtUtc,
        DateTime.utc(2026, 12, 13, 9),
      );
      expect(scheduler.scheduled, hasLength(6));
    });

    test(
      'schedules nothing and asks for nothing before the player opts in',
      () async {
        setUpWith();

        await controller.sync();

        expect(scheduler.scheduled, isEmpty);
        expect(scheduler.permissionRequests, 0);
        expect(controller.settings, isA<RemindersNotAsked>());
      },
    );
  });

  test('finishing a round cancels that round\'s reminder', () async {
    setUpWith(settings: RemindersOn(nineAm));
    await controller.sync();
    expect(
      scheduler.scheduled.map((r) => r.fireAtUtc),
      contains(DateTime.utc(2026, 12, 12, 9)),
    );

    await controller.roundFinished(today);

    expect(store.lastFinished, today);
    expect(scheduler.scheduled, hasLength(6));
    expect(
      scheduler.scheduled.map((r) => r.fireAtUtc),
      isNot(contains(DateTime.utc(2026, 12, 12, 9))),
    );
  });

  group('enable', () {
    test('grants permission, turns on at 09:00 and schedules', () async {
      setUpWith();

      await controller.enable();

      expect(scheduler.permissionRequests, 1);
      expect(
        store.settings,
        isA<RemindersOn>().having((s) => s.time, 'time', nineAm),
      );
      expect(controller.settings, isA<RemindersOn>());
      expect(scheduler.scheduled, hasLength(7));
      expect(controller.notice, isA<NoReminderNotice>());
    });

    test('a denied permission leaves reminders Off and says so', () async {
      setUpWith(grant: false);

      await controller.enable();

      expect(controller.settings, isA<RemindersOff>());
      expect(controller.notice, isA<ReminderPermissionDenied>());
      expect(scheduler.scheduled, isEmpty);
    });

    test('a later grant clears the denied notice', () async {
      setUpWith(grant: false);
      await controller.enable();

      scheduler.grantPermission = true;
      await controller.enable();

      expect(controller.settings, isA<RemindersOn>());
      expect(controller.notice, isA<NoReminderNotice>());
    });

    test('a device that refuses to schedule is reported, not thrown', () async {
      setUpWith();
      scheduler.failToSchedule = true;

      await controller.enable();

      expect(controller.notice, isA<ReminderScheduleFailed>());
      expect(controller.settings, isA<RemindersOn>());
    });
  });

  test('turning reminders off schedules none and keeps the time', () async {
    final evening = ReminderTime(hour: 18, minute: 30);
    setUpWith(settings: RemindersOn(evening));
    await controller.sync();
    expect(scheduler.scheduled, isNotEmpty);

    await controller.disable();

    expect(scheduler.scheduled, isEmpty);
    expect(controller.settings, isA<RemindersOff>());
    expect(controller.settings.time, evening);
  });

  test('turning them back on requests permission again', () async {
    setUpWith(settings: RemindersOff(nineAm));

    await controller.enable();

    expect(scheduler.permissionRequests, 1);
    expect(controller.settings, isA<RemindersOn>());
  });

  group('setTime', () {
    test('reschedules at the new time while on', () async {
      setUpWith(settings: RemindersOn(nineAm));

      await controller.setTime(ReminderTime(hour: 20, minute: 15));

      expect(
        scheduler.scheduled.first.fireAtUtc,
        DateTime.utc(2026, 12, 12, 20, 15),
      );
      expect(controller.settings.time, ReminderTime(hour: 20, minute: 15));
    });

    test('is remembered while off, and schedules nothing', () async {
      setUpWith(settings: RemindersOff(nineAm));

      await controller.setTime(ReminderTime(hour: 20, minute: 15));

      expect(scheduler.scheduled, isEmpty);
      expect(controller.settings, isA<RemindersOff>());
      expect(controller.settings.time, ReminderTime(hour: 20, minute: 15));
    });

    test('does nothing before the player has chosen', () async {
      setUpWith();

      await controller.setTime(ReminderTime(hour: 20, minute: 15));

      expect(controller.settings, isA<RemindersNotAsked>());
    });
  });

  test('changes made together apply in order', () async {
    setUpWith(settings: RemindersOn(nineAm));

    final sync = controller.sync();
    final finished = controller.roundFinished(today);
    final off = controller.disable();
    await Future.wait([sync, finished, off]);

    expect(scheduler.scheduled, isEmpty);
    expect(store.lastFinished, today);
    expect(controller.settings, isA<RemindersOff>());
  });
}
