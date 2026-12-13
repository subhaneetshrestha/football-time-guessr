import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../../reminders/presentation/controllers/reminder_controller.dart';
import '../../../reminders/presentation/widgets/reminder_row.dart';
import '../../domain/daily_round.dart';
import '../controllers/round_phase.dart';
import '../controllers/round_scoring.dart';

/// Shown after the last photo: the round's score, then each photo's points.
class FullTimeView extends StatelessWidget {
  const FullTimeView({
    super.key,
    required this.round,
    required this.results,
    required this.reminders,
  });

  final DailyRound round;

  /// How each photo was settled, in photo order.
  final List<Settled> results;
  final ReminderController reminders;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scores = scoreResults(round, results);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space3,
          children: [
            Text(
              l10n.fullTimeTitle,
              style: text.displayMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.fullTimeScore(totalPoints(scores), maxRoundPoints(round)),
              style: text.displaySmall,
              textAlign: TextAlign.center,
            ),
            for (final (index, score) in scores.indexed)
              Text(
                l10n.fullTimePhotoScore(index + 1, score.points),
                style: text.bodyLarge,
              ),
            Text(
              l10n.fullTimeBody(round.photos.length, round.date),
              style: text.bodyLarge,
              textAlign: TextAlign.center,
            ),
            ReminderRow(controller: reminders),
          ],
        ),
      ),
    );
  }
}
