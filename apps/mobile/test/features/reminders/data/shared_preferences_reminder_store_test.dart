import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/features/reminders/data/shared_preferences_reminder_store.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_settings.dart';
import 'package:football_time_guessr/features/reminders/domain/reminder_time.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferencesReminderStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = SharedPreferencesReminderStore(
      await SharedPreferences.getInstance(),
    );
  });

  test(
    'a fresh install has not been asked and has no finished round',
    () async {
      expect(await store.loadSettings(), isA<RemindersNotAsked>());
      expect(await store.loadLastFinishedRound(), isNull);
    },
  );

  test('settings round-trip with their time', () async {
    final evening = ReminderTime(hour: 18, minute: 5);

    await store.saveSettings(RemindersOn(evening));
    expect(
      await store.loadSettings(),
      isA<RemindersOn>().having((s) => s.time, 'time', evening),
    );

    await store.saveSettings(RemindersOff(evening));
    expect(
      await store.loadSettings(),
      isA<RemindersOff>().having((s) => s.time, 'time', evening),
    );

    await store.saveSettings(const RemindersNotAsked());
    expect(await store.loadSettings(), isA<RemindersNotAsked>());
  });

  test('the last finished round round-trips as a UTC date', () async {
    await store.saveLastFinishedRound(DateTime.utc(2026, 12, 12));

    expect(await store.loadLastFinishedRound(), DateTime.utc(2026, 12, 12));
  });
}
