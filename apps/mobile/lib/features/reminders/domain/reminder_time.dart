/// A time of day, in the player's local time, at which a reminder fires.
class ReminderTime {
  const ReminderTime._(this.hour, this.minute);

  /// Throws [ArgumentError] unless [hour] is 0-23 and [minute] is 0-59.
  factory ReminderTime({required int hour, required int minute}) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');
    return ReminderTime._(hour, minute);
  }

  /// 09:00, the time offered before the player picks one.
  static const defaultTime = ReminderTime._(9, 0);

  /// The time stored as [hour] * 60 + [minute], or null when [minutes] is not
  /// a time of day.
  static ReminderTime? fromMinutesOfDay(int minutes) {
    if (minutes < 0 || minutes >= 24 * 60) return null;
    return ReminderTime._(minutes ~/ 60, minutes % 60);
  }

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  @override
  bool operator ==(Object other) =>
      other is ReminderTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() =>
      'ReminderTime($hour:${minute.toString().padLeft(2, '0')})';
}
