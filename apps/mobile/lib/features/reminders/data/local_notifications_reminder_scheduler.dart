import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/planned_reminder.dart';
import '../domain/reminder_failure.dart';
import '../domain/reminder_scheduler.dart';
import 'reminder_message.dart';

/// Schedules reminders with `flutter_local_notifications`: local alarms, no
/// server and no push. [messages] supplies the localized text when scheduling.
class LocalNotificationsReminderScheduler implements ReminderScheduler {
  LocalNotificationsReminderScheduler({
    required this._plugin,
    required this._messages,
  });

  static const _channelId = 'daily_round_reminder';
  static const _androidIcon = '@mipmap/ic_launcher';

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<ReminderMessage> Function() _messages;
  Future<void>? _initialized;

  /// Sets the plugin up on first use. No permission is requested here: on iOS
  /// every `request*Permission` flag is off, so the prompt waits for
  /// [requestPermission].
  Future<void> _ensureInitialized() => _initialized ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_androidIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _ensureInitialized();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } on PlatformException catch (e) {
      throw ReminderFailure(e.message ?? e.code);
    }
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAllPendingNotifications();
      if (reminders.isEmpty) return;
      final message = await _messages();
      final details = NotificationDetails(
        android: AndroidNotificationDetails(_channelId, message.channelName),
        iOS: const DarwinNotificationDetails(),
      );
      for (final reminder in reminders) {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: message.title,
          body: message.body,
          scheduledDate: tz.TZDateTime.from(reminder.fireAtUtc, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } on PlatformException catch (e) {
      throw ReminderFailure(e.message ?? e.code);
    }
  }
}
