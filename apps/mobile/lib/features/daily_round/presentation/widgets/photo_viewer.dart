import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../l10n/l10n_context.dart';

/// The whole photo, fitted inside a dark scoreboard backdrop. Pinch (or
/// double-tap) to zoom up to [maxZoom], drag to pan; the photo can never leave
/// the frame. A zoom chip and Reset show while zoomed. Build it with a key per
/// photo so each new photo starts unzoomed.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
    required this.fullscreen,
    required this.onToggleFullscreen,
    this.onZoomedGrab,
    this.onZoomed,
  });

  final String imageUrl;
  final String semanticLabel;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;

  /// True while a finger is down on a zoomed photo, so a parent scroll view can
  /// leave the drag to the photo instead of scrolling the page.
  final ValueChanged<bool>? onZoomedGrab;

  /// Called the first time the player zooms this photo.
  final VoidCallback? onZoomed;

  static const maxZoom = 4.0;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  /// Scale a double-tap zooms to.
  static const _doubleTapZoom = 2.5;
  static const _zoomedAbove = 1.001;

  final _transform = TransformationController();
  Offset _doubleTapAt = Offset.zero;
  bool _zoomReported = false;

  double get _scale => _transform.value.getMaxScaleOnAxis();
  bool get _zoomed => _scale > _zoomedAbove;

  @override
  void initState() {
    super.initState();
    _transform.addListener(() {
      if (_zoomed && !_zoomReported) {
        _zoomReported = true;
        widget.onZoomed?.call();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _reset() => _transform.value = Matrix4.identity();

  /// Zooms about the tapped point so it stays put, or resets when zoomed.
  void _toggleZoom() {
    if (_zoomed) return _reset();
    final p = _doubleTapAt;
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        -p.dx * (_doubleTapZoom - 1),
        -p.dy * (_doubleTapZoom - 1),
        0,
        1,
      )
      ..scaleByDouble(_doubleTapZoom, _doubleTapZoom, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final grab = widget.onZoomedGrab;
    return ColoredBox(
      color: colors.scoreboard,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: grab == null || !_zoomed ? null : (_) => grab(true),
            onPointerUp: grab == null ? null : (_) => grab(false),
            onPointerCancel: grab == null ? null : (_) => grab(false),
            child: GestureDetector(
              onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _transform,
                maxScale: PhotoViewer.maxZoom,
                child: SizedBox.expand(
                  child: Image.network(
                    widget.imageUrl,
                    fit: BoxFit.contain,
                    semanticLabel: widget.semanticLabel,
                    loadingBuilder: (context, child, progress) =>
                        progress == null ? child : const _Placeholder(),
                    errorBuilder: (context, error, stackTrace) =>
                        _Placeholder(message: l10n.photoLoadError),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.space2,
            bottom: AppSpacing.space2,
            child: Row(
              spacing: AppSpacing.space2,
              children: [
                if (_zoomed) ...[
                  AppChip.readout(
                    label: l10n.zoomLevel((_scale * 100).round()),
                  ),
                  AppChip.action(label: l10n.resetZoom, onPressed: _reset),
                ] else
                  AppChip.readout(label: l10n.zoomHint),
                AppChip.action(
                  label: widget.fullscreen
                      ? l10n.exitFullscreen
                      : l10n.enterFullscreen,
                  onPressed: widget.onToggleFullscreen,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    final colors = context.colors;
    return Center(
      child: message == null
          ? CircularProgressIndicator(color: colors.scoreboardInk)
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.space4),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.scoreboardInk),
              ),
            ),
    );
  }
}
