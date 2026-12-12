import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../widgets/photo_viewer.dart';

/// The whole photo on a dark page with the same zoom and pan, always opening
/// unzoomed. System back or Exit full screen returns to the round.
class FullScreenPhotoScreen extends StatefulWidget {
  const FullScreenPhotoScreen({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
  });

  final String imageUrl;
  final String semanticLabel;

  @override
  State<FullScreenPhotoScreen> createState() => _FullScreenPhotoScreenState();
}

class _FullScreenPhotoScreenState extends State<FullScreenPhotoScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.scoreboard,
      body: SafeArea(
        child: PhotoViewer(
          imageUrl: widget.imageUrl,
          semanticLabel: widget.semanticLabel,
          fullscreen: true,
          onToggleFullscreen: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
