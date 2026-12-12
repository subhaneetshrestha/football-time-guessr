import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n_context.dart';

/// Lock-in button, disabled with a hint until the player has dropped a pin.
class GuessActions extends StatelessWidget {
  const GuessActions({super.key, required this.hasPin, required this.onLockIn});

  final bool hasPin;
  final VoidCallback onLockIn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space2,
      children: [
        AppButton(
          label: l10n.lockInGuess,
          onPressed: hasPin ? onLockIn : null,
          lifts: true,
        ),
        if (!hasPin)
          Text(
            l10n.noPinHint,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.colors.inkMuted),
          ),
      ],
    );
  }
}
