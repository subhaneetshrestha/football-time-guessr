/// The player's time zone, as far as planning reminders needs it.
///
/// A seam so tests can plan in a fixed zone instead of the machine's.
abstract interface class LocalZone {
  /// The calendar date at [instant] in this zone, as a UTC midnight.
  DateTime dateAt(DateTime instant);

  /// The instant, in UTC, at which this zone's wall clock reads [hour]:[minute]
  /// on [date] plus [days] days. Applies daylight saving for that date.
  DateTime wallTimeToUtc(
    DateTime date, {
    required int days,
    required int hour,
    required int minute,
  });
}

/// The zone the device is set to.
final class SystemZone implements LocalZone {
  const SystemZone();

  @override
  DateTime dateAt(DateTime instant) {
    final local = instant.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  @override
  DateTime wallTimeToUtc(
    DateTime date, {
    required int days,
    required int hour,
    required int minute,
  }) => DateTime(date.year, date.month, date.day + days, hour, minute).toUtc();
}
