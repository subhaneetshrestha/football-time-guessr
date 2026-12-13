import 'package:football_time_guessr/features/reminders/domain/planned_reminder.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_failure.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_scheduler.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_settings.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_store.dart';
import 'package:football_time_guessr/features/reminders/presentation/controllers/reminder_controller.dart';

import 'tz_zone.dart';

/// Records what would be scheduled. Permission answers [grantPermission].
class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.grantPermission = true});

  bool grantPermission;
  bool failToSchedule = false;
  int permissionRequests = 0;

  /// Every `replaceAll` call, oldest first.
  final List<List<PlannedReminder>> replacements = [];

  /// What is scheduled now.
  List<PlannedReminder> get scheduled =>
      replacements.isEmpty ? const [] : replacements.last;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grantPermission;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    if (failToSchedule) throw const ReminderFailure('no alarms');
    replacements.add(reminders);
  }
}

class FakeReminderStore implements ReminderStore {
  FakeReminderStore({
    this.settings = const RemindersNotAsked(),
    this.lastFinished,
  });

  ReminderSettings settings;
  DateTime? lastFinished;

  @override
  Future<ReminderSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(ReminderSettings settings) async =>
      this.settings = settings;

  @override
  Future<DateTime?> loadLastFinishedRound() async => lastFinished;

  @override
  Future<void> saveLastFinishedRound(DateTime utcDate) async =>
      lastFinished = utcDate;
}

/// A controller on fakes, planning in UTC at 2026-12-12 07:00 UTC unless told
/// otherwise.
ReminderController fakeReminderController({
  FakeScheduler? scheduler,
  FakeReminderStore? store,
  DateTime? now,
}) {
  TzZone.initialize();
  return ReminderController(
    scheduler: scheduler ?? FakeScheduler(),
    store: store ?? FakeReminderStore(),
    clock: () => now ?? DateTime.utc(2026, 12, 12, 7),
    zone: TzZone('Etc/UTC'),
  );
}
