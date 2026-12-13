sealed class ReminderNotice {
  const ReminderNotice();
}

final class NoReminderNotice extends ReminderNotice {
  const NoReminderNotice();
}

final class ReminderPermissionDenied extends ReminderNotice {
  const ReminderPermissionDenied();
}

final class ReminderScheduleFailed extends ReminderNotice {
  const ReminderScheduleFailed();
}
