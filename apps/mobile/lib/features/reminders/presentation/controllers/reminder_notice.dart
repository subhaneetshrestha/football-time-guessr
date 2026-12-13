/// Something the player should be told about their reminders.
sealed class ReminderNotice {
  const ReminderNotice();
}

final class NoReminderNotice extends ReminderNotice {
  const NoReminderNotice();
}

/// The OS refused notification permission, so reminders stay off.
final class ReminderPermissionDenied extends ReminderNotice {
  const ReminderPermissionDenied();
}

/// The permission is granted but the device would not schedule the reminders.
final class ReminderScheduleFailed extends ReminderNotice {
  const ReminderScheduleFailed();
}
