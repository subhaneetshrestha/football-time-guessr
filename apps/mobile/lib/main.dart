import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/api_config.dart';
import 'core/font_licenses.dart';
import 'core/telemetry/start_telemetry.dart';
import 'features/daily_round/data/http_daily_round_repository.dart';
import 'features/reminders/data/local_notifications_reminder_scheduler.dart';
import 'features/reminders/data/reminder_message.dart';
import 'features/reminders/data/shared_preferences_reminder_store.dart';
import 'features/reminders/presentation/controllers/reminder_controller.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final reminders = ReminderController(
    scheduler: LocalNotificationsReminderScheduler(
      plugin: FlutterLocalNotificationsPlugin(),
      messages: _reminderMessage,
    ),
    store: SharedPreferencesReminderStore(
      await SharedPreferences.getInstance(),
    ),
  );
  unawaited(reminders.sync());
  final telemetry = await startTelemetry();
  runApp(
    FootballTimeGuessrApp(
      repository: HttpDailyRoundRepository(baseUrl: ApiConfig.baseUrl),
      reminders: reminders,
      telemetry: telemetry,
    ),
  );
}

Future<ReminderMessage> _reminderMessage() async {
  final locale = basicLocaleListResolution([
    PlatformDispatcher.instance.locale,
  ], AppLocalizations.supportedLocales);
  final l10n = await AppLocalizations.delegate.load(locale);
  return ReminderMessage(
    channelName: l10n.reminderChannelName,
    title: l10n.reminderTitle,
    body: l10n.reminderBody,
  );
}
