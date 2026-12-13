import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/score.dart';

/// How a photo's guess scored: the distance and year gap, the points for each,
/// the photo's points and the running total of the round.
class ScoreBreakdown extends StatelessWidget {
  const ScoreBreakdown({
    super.key,
    required this.score,
    required this.roundTotal,
  });

  final PhotoScore score;
  final int roundTotal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final distanceKm = score.distanceKm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space1,
      children: [
        Text(
          distanceKm == null
              ? l10n.noPinDistance
              : l10n.distanceOff(distanceKm.round()),
          style: text.bodyMedium,
        ),
        Text(
          score.yearGap == 0 ? l10n.exactYear : l10n.yearsOff(score.yearGap),
          style: text.bodyMedium,
        ),
        Text(
          l10n.locationPoints(score.locationPoints),
          style: text.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        Text(
          l10n.yearPoints(score.yearPoints),
          style: text.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        Text(l10n.photoPoints(score.points), style: text.titleMedium),
        Text(
          l10n.roundTotalSoFar(roundTotal),
          style: text.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}
