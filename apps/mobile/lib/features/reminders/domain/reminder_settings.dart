import 'reminder_time.dart';

sealed class ReminderSettings {
  const ReminderSettings();

  ReminderTime get time;
}

/// The player has not been offered reminders yet. Nothing is scheduled and no
/// permission has been requested.
final class RemindersNotAsked extends ReminderSettings {
  const RemindersNotAsked();

  @override
  ReminderTime get time => ReminderTime.defaultTime;
}

/// The player declined, or turned reminders off. [time] is kept for when they
/// turn them back on.
final class RemindersOff extends ReminderSettings {
  const RemindersOff(this.time);

  @override
  final ReminderTime time;
}

final class RemindersOn extends ReminderSettings {
  const RemindersOn(this.time);

  @override
  final ReminderTime time;
}
