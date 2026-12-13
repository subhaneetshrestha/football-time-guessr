import 'local_zone.dart';
import 'planned_reminder.dart';
import 'reminder_time.dart';

/// The reminders to schedule from [now]: one per day for the next [days] days
/// at [time], local wall time, so the OS applies daylight saving per date.
///
/// A reminder announces the round of the UTC date it fires on. It is dropped
/// when it is not in the future, or when that round is [lastFinishedRoundDate]
/// (a UTC date). Two candidates landing on one round keep the first.
List<PlannedReminder> planReminders({
  required ReminderTime time,
  required DateTime now,
  required DateTime? lastFinishedRoundDate,
  int days = 7,
  LocalZone zone = const SystemZone(),
}) {
  final today = zone.dateAt(now);
  final byId = <int, PlannedReminder>{};
  for (var i = 0; i < days; i++) {
    final fireAtUtc = zone.wallTimeToUtc(
      today,
      days: i,
      hour: time.hour,
      minute: time.minute,
    );
    if (!fireAtUtc.isAfter(now)) continue;
    final round = DateTime.utc(fireAtUtc.year, fireAtUtc.month, fireAtUtc.day);
    if (round == lastFinishedRoundDate) continue;
    final id = round.difference(DateTime.utc(1970)).inDays;
    byId.putIfAbsent(id, () => PlannedReminder(id: id, fireAtUtc: fireAtUtc));
  }
  return byId.values.toList(growable: false);
}
