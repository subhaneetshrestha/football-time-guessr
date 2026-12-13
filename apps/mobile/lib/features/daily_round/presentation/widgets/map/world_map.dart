import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors_context.dart';
import '../../../../../core/theme/app_tokens.dart';
import '../../../../../l10n/l10n_context.dart';
import '../../../domain/geo_point.dart';
import 'map_camera.dart';
import 'map_surface.dart';

/// A flat world map. Tapping drops the player's pin until [onPinPlaced] is
/// null (locked), when the [answer] shows with a line to the pin. The map
/// itself comes from [surfaceBuilder].
class WorldMap extends StatefulWidget {
  const WorldMap({
    super.key,
    required this.surfaceBuilder,
    required this.pin,
    required this.onPinPlaced,
    this.answer,
  });

  final MapSurfaceBuilder surfaceBuilder;
  final GeoPoint? pin;
  final GeoPoint? answer;
  final ValueChanged<GeoPoint>? onPinPlaced;

  /// Width over height. Square, so the map stays big on a phone.
  static const aspectRatio = 1.0;

  @override
  State<WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<WorldMap> {
  /// Where the camera rests, for a screen reader's tap. Read only when it
  /// asks, so the camera moving never rebuilds the map.
  GeoPoint _center = MapCamera.worldCenter;
  bool _failed = false;

  void _setFailed(bool failed) {
    if (_failed != failed) setState(() => _failed = failed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final onPinPlaced = widget.onPinPlaced;
    return Semantics(
      label: onPinPlaced == null ? l10n.mapLabelLocked : l10n.mapLabel,
      button: onPinPlaced != null,
      excludeSemantics: true,
      // A screen reader has no tap position, so its double-tap drops the pin
      // at the centre of the view, which still works if the tiles never load.
      onTap: onPinPlaced == null ? null : () => onPinPlaced(_center),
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
            aspectRatio: WorldMap.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.surfaceBuilder(
                  context,
                  MapSurfaceArgs(
                    pin: widget.pin,
                    answer: widget.answer,
                    onTap: onPinPlaced,
                    onCenterChanged: (center) => _center = center,
                    onLoaded: () => _setFailed(false),
                    onLoadFailed: () => _setFailed(true),
                  ),
                ),
                if (_failed)
                  Center(child: _MapNote(text: l10n.mapLoadFailed))
                else if (onPinPlaced != null && widget.pin == null)
                  Align(
                    alignment: Alignment.topLeft,
                    child: _MapNote(text: l10n.mapHint),
                  ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: _Attribution(text: l10n.mapAttribution),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapNote extends StatelessWidget {
  const _MapNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IgnorePointer(
      child: Container(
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
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: colors.onYellow),
        ),
      ),
    );
  }
}

/// The credit OpenStreetMap and the tile host require, always on screen.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space1,
          vertical: AppSpacing.space1 / 2,
        ),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(AppRadius.sm),
          ),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: colors.inkMuted),
        ),
      ),
    );
  }
}
