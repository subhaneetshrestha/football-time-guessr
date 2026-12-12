import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/geo_point.dart';
import 'map_projection.dart';
import 'pitch_map_painter.dart';

/// Placeholder world map. Tapping drops the player's pin until [onPinPlaced]
/// is null (locked), when the [answer] shows next to it.
class PitchMap extends StatelessWidget {
  const PitchMap({
    super.key,
    required this.pin,
    required this.onPinPlaced,
    this.answer,
  });

  final GeoPoint? pin;
  final GeoPoint? answer;
  final ValueChanged<GeoPoint>? onPinPlaced;

  static const _unitFrame = Size(MapProjection.aspectRatio, 1);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final onPinPlaced = this.onPinPlaced;
    return Semantics(
      label: onPinPlaced == null ? l10n.mapLabelLocked : l10n.mapLabel,
      button: onPinPlaced != null,
      excludeSemantics: true,
      // A screen reader has no tap position, so its double-tap drops the pin
      // at the centre, the same spot a tap on the node's middle lands.
      onTap: onPinPlaced == null
          ? null
          : () => onPinPlaced(
              MapProjection.toGeo(_unitFrame.center(Offset.zero), _unitFrame),
            ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: [
            BoxShadow(
              color: colors.pitchDeep,
              offset: const Offset(0, AppSpacing.space1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AspectRatio(
            aspectRatio: MapProjection.aspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                return GestureDetector(
                  onTapUp: onPinPlaced == null
                      ? null
                      : (details) => onPinPlaced(
                          MapProjection.toGeo(details.localPosition, size),
                        ),
                  child: CustomPaint(
                    size: size,
                    painter: PitchMapPainter(
                      colors: colors,
                      pin: pin,
                      answer: answer,
                    ),
                    child: onPinPlaced != null && pin == null
                        ? Align(
                            alignment: Alignment.bottomLeft,
                            child: _MapHint(text: l10n.mapHint),
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MapHint extends StatelessWidget {
  const _MapHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.all(AppSpacing.space2),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space2,
        vertical: AppSpacing.space1,
      ),
      decoration: BoxDecoration(
        color: colors.yellowCard,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: colors.onYellow),
      ),
    );
  }
}
