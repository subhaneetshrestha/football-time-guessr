import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';

/// The tilted yellow-card sticker next to the game name, as on the web.
class DailyRoundBadge extends StatelessWidget {
  const DailyRoundBadge({super.key});

  static const _tilt = -3 * math.pi / 180;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Transform.rotate(
      angle: _tilt,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.yellowCard,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: AppSpacing.space1,
          ),
          child: Text(
            context.l10n.dailyRoundBadge,
            style: AppTextStyles.label.copyWith(color: colors.onYellow),
          ),
        ),
      ),
    );
  }
}
