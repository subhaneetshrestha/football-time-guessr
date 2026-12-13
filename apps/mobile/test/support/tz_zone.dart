import 'package:football_time_guessr/features/reminders/domain/local_zone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// A named IANA zone, so planner tests give the same answer on every machine.
final class TzZone implements LocalZone {
  TzZone(String name) : _location = tz.getLocation(name);

  /// Loads the zone database. Call once before building a [TzZone].
  static void initialize() => tz_data.initializeTimeZones();

  final tz.Location _location;

  @override
  DateTime dateAt(DateTime instant) {
    final local = tz.TZDateTime.from(instant, _location);
    return DateTime.utc(local.year, local.month, local.day);
  }

  @override
  DateTime wallTimeToUtc(
    DateTime date, {
    required int days,
    required int hour,
    required int minute,
  }) {
    final wall = tz.TZDateTime(
      _location,
      date.year,
      date.month,
      date.day + days,
      hour,
      minute,
    );
    // A plain DateTime, which compares equal to the ones tests build.
    return DateTime.fromMicrosecondsSinceEpoch(
      wall.microsecondsSinceEpoch,
      isUtc: true,
    );
  }
}
