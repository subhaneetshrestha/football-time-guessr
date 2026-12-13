import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/round_photo.dart';
import '../screens/full_screen_photo_screen.dart';
import 'attribution_line.dart';
import 'photo_viewer.dart';

/// The round's photo in a chalk frame with a caption and its credit always
/// underneath.
class PhotoPanel extends StatelessWidget {
  const PhotoPanel({
    super.key,
    required this.photo,
    required this.number,
    required this.caption,
    required this.settled,
    this.onZoomedGrab,
    this.onZoomed,
    this.onAttributionOpened,
  });

  final RoundPhoto photo;

  /// 1-based position of the photo in the round.
  final int number;

  /// The prompt while guessing, the photo's title once the answer shows.
  final String caption;

  /// Whether the guess is over, which unlocks the credit's source link.
  final bool settled;
  final ValueChanged<bool>? onZoomedGrab;

  /// The player zoomed the photo or opened it full screen.
  final VoidCallback? onZoomed;

  /// The player opened the credit's source page.
  final VoidCallback? onAttributionOpened;

  static const _aspectRatio = 4 / 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = context.l10n.photoLabel(number);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.chalk,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: [
              BoxShadow(
                color: colors.line,
                offset: const Offset(0, AppSpacing.space1),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: AspectRatio(
                aspectRatio: _aspectRatio,
                child: PhotoViewer(
                  key: ValueKey(photo.id),
                  imageUrl: photo.imageUrl,
                  semanticLabel: label,
                  fullscreen: false,
                  onZoomedGrab: onZoomedGrab,
                  onZoomed: onZoomed,
                  onToggleFullscreen: () {
                    onZoomed?.call();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) => FullScreenPhotoScreen(
                          imageUrl: photo.imageUrl,
                          semanticLabel: label,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: Text(caption, style: Theme.of(context).textTheme.titleLarge),
        ),
        AttributionLine(
          attribution: photo.attribution,
          settled: settled,
          onOpened: onAttributionOpened,
        ),
      ],
    );
  }
}
