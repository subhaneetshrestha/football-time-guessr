import 'package:material_ui/material_ui.dart';

import '../theme/app_colors_context.dart';
import '../theme/app_tokens.dart';

/// Small label on top of a picture. The action kind is a yellow-card chip,
/// with the same colours in the light and dark themes so it always reads. The
/// readout kind is a scoreboard plate that only shows a value.
class AppChip extends StatelessWidget {
  const AppChip.action({
    super.key,
    required this.label,
    required VoidCallback this.onPressed,
  });

  const AppChip.readout({super.key, required this.label}) : onPressed = null;

  final String label;
  final VoidCallback? onPressed;

  static const _minHeight = 36.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onPressed = this.onPressed;
    final radius = BorderRadius.circular(AppRadius.sm);
    final style = Theme.of(context).textTheme.labelMedium;
    if (onPressed == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.scoreboard,
          borderRadius: radius,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: AppSpacing.space1,
          ),
          child: Text(
            label,
            style: style?.copyWith(color: colors.scoreboardInk),
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.yellowCard,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colors.yellowCardEdge,
              offset: const Offset(0, AppSpacing.space1),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: style?.copyWith(color: colors.onYellow),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
