import 'planned_reminder.dart';

abstract interface class ReminderScheduler {
  Future<bool> requestPermission();

  Future<void> replaceAll(List<PlannedReminder> reminders);
}
