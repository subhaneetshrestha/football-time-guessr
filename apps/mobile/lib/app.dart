import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/daily_round/domain/daily_round_repository.dart';
import 'features/daily_round/presentation/controllers/daily_round_controller.dart';
import 'features/daily_round/presentation/screens/daily_round_screen.dart';
import 'l10n/app_localizations.dart';

/// Root widget. Opens straight onto the daily round loaded from [repository].
class FootballTimeGuessrApp extends StatelessWidget {
  const FootballTimeGuessrApp({
    super.key,
    required this.repository,
    this.clock = DateTime.now,
  });

  final DailyRoundRepository repository;

  /// The time source guesses are timed against. Tests inject their own.
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: DailyRoundScreen(repository: repository, clock: clock),
    );
  }
}
