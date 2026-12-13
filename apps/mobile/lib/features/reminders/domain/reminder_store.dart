import 'reminder_settings.dart';

/// Remembers the player's reminder choices between launches.
abstract interface class ReminderStore {
  Future<ReminderSettings> loadSettings();
  Future<void> saveSettings(ReminderSettings settings);

  /// The UTC date of the last round the player finished, or null if none.
  Future<DateTime?> loadLastFinishedRound();
  Future<void> saveLastFinishedRound(DateTime utcDate);
}
