import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/api_config.dart';
import 'core/font_licenses.dart';
import 'core/telemetry/start_telemetry.dart';
import 'features/daily_round/data/http_daily_round_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final telemetry = await startTelemetry();
  runApp(
    FootballTimeGuessrApp(
      repository: HttpDailyRoundRepository(baseUrl: ApiConfig.baseUrl),
      telemetry: telemetry,
    ),
  );
}
