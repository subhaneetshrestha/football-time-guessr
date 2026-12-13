import 'reminder_settings.dart';

abstract interface class ReminderStore {
  Future<ReminderSettings> loadSettings();
  Future<void> saveSettings(ReminderSettings settings);

  Future<DateTime?> loadLastFinishedRound();
  Future<void> saveLastFinishedRound(DateTime utcDate);
}
