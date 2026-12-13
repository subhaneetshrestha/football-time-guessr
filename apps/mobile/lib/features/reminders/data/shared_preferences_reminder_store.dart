import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reminder_settings.dart';
import '../domain/reminder_store.dart';
import '../domain/reminder_time.dart';

/// Keeps the reminder choice in the platform's key-value store. A value that
/// is missing or unreadable reads as "never chosen".
class SharedPreferencesReminderStore implements ReminderStore {
  SharedPreferencesReminderStore(this._prefs);

  static const _choiceKey = 'reminders.choice';
  static const _minutesKey = 'reminders.minutesOfDay';
  static const _lastFinishedKey = 'reminders.lastFinishedRound';

  static const _on = 'on';
  static const _off = 'off';

  final SharedPreferences _prefs;

  @override
  Future<ReminderSettings> loadSettings() async {
    final choice = _prefs.getString(_choiceKey);
    final minutes = _prefs.getInt(_minutesKey);
    final time = minutes == null
        ? ReminderTime.defaultTime
        : ReminderTime.fromMinutesOfDay(minutes) ?? ReminderTime.defaultTime;
    return switch (choice) {
      _on => RemindersOn(time),
      _off => RemindersOff(time),
      _ => const RemindersNotAsked(),
    };
  }

  @override
  Future<void> saveSettings(ReminderSettings settings) async {
    switch (settings) {
      case RemindersNotAsked():
        await _prefs.remove(_choiceKey);
        await _prefs.remove(_minutesKey);
      case RemindersOn(:final time):
        await _prefs.setString(_choiceKey, _on);
        await _prefs.setInt(_minutesKey, time.minutesOfDay);
      case RemindersOff(:final time):
        await _prefs.setString(_choiceKey, _off);
        await _prefs.setInt(_minutesKey, time.minutesOfDay);
    }
  }

  @override
  Future<DateTime?> loadLastFinishedRound() async {
    final text = _prefs.getString(_lastFinishedKey);
    if (text == null) return null;
    final date = DateTime.tryParse(text);
    if (date == null) return null;
    return DateTime.utc(date.year, date.month, date.day);
  }

  @override
  Future<void> saveLastFinishedRound(DateTime utcDate) =>
      _prefs.setString(_lastFinishedKey, _isoDate(utcDate));

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
