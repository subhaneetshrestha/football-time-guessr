import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/api_config.dart';
import 'core/font_licenses.dart';
import 'features/daily_round/data/http_daily_round_repository.dart';

void main() {
  registerFontLicenses();
  runApp(
    FootballTimeGuessrApp(
      repository: HttpDailyRoundRepository(baseUrl: ApiConfig.baseUrl),
    ),
  );
}
