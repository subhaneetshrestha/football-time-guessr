import 'package:material_ui/material_ui.dart';

import 'core/clock.dart';
import 'core/telemetry/telemetry.dart';
import 'core/theme/app_theme.dart';
import 'features/daily_round/domain/daily_round_repository.dart';
import 'features/daily_round/presentation/screens/daily_round_screen.dart';
import 'features/daily_round/presentation/widgets/map/map_surface.dart';
import 'features/daily_round/presentation/widgets/map/maplibre_surface.dart';
import 'features/reminders/presentation/controllers/reminder_controller.dart';
import 'l10n/app_localizations.dart';

/// Root widget. Opens straight onto the daily round loaded from [repository].
class FootballTimeGuessrApp extends StatelessWidget {
  const FootballTimeGuessrApp({
    super.key,
    required this.repository,
    required this.reminders,
    this.mapSurfaceBuilder = buildMapLibreSurface,
    this.clock = DateTime.now,
    this.telemetry = const NoopTelemetry(),
  });

  final DailyRoundRepository repository;

  final ReminderController reminders;

  /// Draws the map. Tests pass a stand-in, as a platform view cannot run there.
  final MapSurfaceBuilder mapSurfaceBuilder;

  /// The time source guesses are timed against. Tests inject their own.
  final Clock clock;

  /// Where analytics and error reports go.
  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorObservers: telemetry.navigatorObservers,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: DailyRoundScreen(
        repository: repository,
        reminders: reminders,
        mapSurfaceBuilder: mapSurfaceBuilder,
        clock: clock,
        telemetry: telemetry,
      ),
    );
  }
}
