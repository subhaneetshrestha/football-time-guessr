import 'planned_reminder.dart';

/// Schedules local notifications on the device.
abstract interface class ReminderScheduler {
  /// Asks the OS for permission to show notifications. Returns whether it was
  /// granted.
  Future<bool> requestPermission();

  /// Makes [reminders] the only scheduled reminders.
  Future<void> replaceAll(List<PlannedReminder> reminders);
}
