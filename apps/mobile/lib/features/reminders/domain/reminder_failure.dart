/// The device would not schedule reminders.
class ReminderFailure implements Exception {
  const ReminderFailure(this.message);

  final String message;

  @override
  String toString() => 'ReminderFailure: $message';
}
