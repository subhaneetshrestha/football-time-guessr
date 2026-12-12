import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';

/// One dot per photo: a check for played ones, a yellow ball for the current
/// one and an outline for those still to come.
class RoundTracker extends StatelessWidget {
  const RoundTracker({super.key, required this.total, required this.current});

  final int total;

  /// 0-based index of the photo being played.
  final int current;

  static const _dotSize = 20.0;
  static const _ringWidth = 2.0;
  static const _glyphSize = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: context.l10n.roundTrackerLabel(current + 1, total),
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.space2,
        runSpacing: AppSpacing.space2,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              width: _dotSize,
              height: _dotSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current
                    ? colors.pitch
                    : i == current
                    ? colors.yellowCard
                    : null,
                border: i == current
                    ? Border.all(
                        color: colors.yellowCardEdge,
                        width: _ringWidth,
                      )
                    : i > current
                    ? Border.all(color: colors.inkMuted, width: _ringWidth)
                    : null,
              ),
              child: i < current
                  ? Icon(Icons.check, size: _glyphSize, color: colors.onPitch)
                  : null,
            ),
        ],
      ),
    );
  }
}
