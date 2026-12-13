import 'package:flutter/foundation.dart';

import '../../../../core/clock.dart';
import '../../domain/local_zone.dart';
import '../../domain/plan_reminders.dart';
import '../../domain/planned_reminder.dart';
import '../../domain/reminder_failure.dart';
import '../../domain/reminder_scheduler.dart';
import '../../domain/reminder_settings.dart';
import '../../domain/reminder_store.dart';
import '../../domain/reminder_time.dart';
import 'reminder_notice.dart';

/// Keeps the scheduled reminders in line with the player's choice and with the
/// rounds they have finished.
///
/// Every change ends in [sync], which replans from what the store holds and
/// replaces what the scheduler has. Syncs run one at a time, in call order.
class ReminderController extends ChangeNotifier {
  ReminderController({
    required this._scheduler,
    required this._store,
    this.clock = DateTime.now,
    this.zone = const SystemZone(),
  });

  final ReminderScheduler _scheduler;
  final ReminderStore _store;
  final Clock clock;
  final LocalZone zone;

  ReminderSettings _settings = const RemindersNotAsked();
  ReminderNotice _notice = const NoReminderNotice();
  Future<void> _queue = Future.value();

  /// The player's choice, as of the last [sync].
  ReminderSettings get settings => _settings;

  ReminderNotice get notice => _notice;

  /// Loads the choice and the last finished round, plans, and replaces the
  /// scheduled reminders. Call on app start.
  Future<void> sync() => _enqueue(() async {});

  /// Records [roundDate] (a UTC date) as finished, so its reminder is skipped.
  Future<void> roundFinished(DateTime roundDate) =>
      _enqueue(() => _store.saveLastFinishedRound(roundDate));

  /// Turns reminders on at the current time, once the OS grants permission. On
  /// refusal they go Off and [notice] says why.
  Future<void> enable() => _enqueue(() async {
    final time = (await _store.loadSettings()).time;
    final granted = await _scheduler.requestPermission();
    await _store.saveSettings(granted ? RemindersOn(time) : RemindersOff(time));
    _notice = granted
        ? const NoReminderNotice()
        : const ReminderPermissionDenied();
  });

  Future<void> disable() => _enqueue(() async {
    final time = (await _store.loadSettings()).time;
    await _store.saveSettings(RemindersOff(time));
    _notice = const NoReminderNotice();
  });

  /// Moves the reminder time. Does nothing before the player has chosen.
  Future<void> setTime(ReminderTime time) => _enqueue(() async {
    final next = switch (await _store.loadSettings()) {
      RemindersNotAsked() => const RemindersNotAsked(),
      RemindersOff() => RemindersOff(time),
      RemindersOn() => RemindersOn(time),
    };
    await _store.saveSettings(next);
  });

  Future<void> _enqueue(Future<void> Function() change) {
    final run = _queue.then((_) async {
      await change();
      await _replan();
    });
    // A failed change reaches its caller through the returned future; the next one still runs.
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _replan() async {
    _settings = await _store.loadSettings();
    final lastFinished = await _store.loadLastFinishedRound();
    final plan = switch (_settings) {
      RemindersOn(:final time) => planReminders(
        time: time,
        now: clock(),
        lastFinishedRoundDate: lastFinished,
        zone: zone,
      ),
      RemindersNotAsked() || RemindersOff() => const <PlannedReminder>[],
    };
    try {
      await _scheduler.replaceAll(plan);
      if (_notice is ReminderScheduleFailed) _notice = const NoReminderNotice();
    } on ReminderFailure {
      _notice = const ReminderScheduleFailed();
    }
    notifyListeners();
  }
}
