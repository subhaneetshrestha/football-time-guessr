import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/daily_round.dart';

/// Shown after the last photo.
class FullTimeView extends StatelessWidget {
  const FullTimeView({super.key, required this.round});

  final DailyRound round;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space3,
          children: [
            Text(
              context.l10n.fullTimeTitle,
              style: text.displayMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              context.l10n.fullTimeBody(round.photos.length, round.date),
              style: text.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
