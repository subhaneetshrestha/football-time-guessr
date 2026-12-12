import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors_context.dart';
import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary }

/// How the button sits right now. A touch has no hover, so the press itself
/// carries the feedback: [lifted] while a finger is down (only for buttons that
/// ask to lift), then [squashed] onto its edge as it lands.
enum _Pose { rest, lifted, squashed }

/// Chunky button with a solid bottom edge. A null [onPressed] disables it, so
/// put the reason in [label] or next to the button. A button that [lifts]
/// tilts up under the finger before it squashes onto its edge.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.lifts = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool lifts;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  static const _poseDuration = Duration(milliseconds: 150);
  static const _squashHold = Duration(milliseconds: 160);
  static const _lift = AppSpacing.space1;
  static const _squash = 2.0;
  static const _tilt = -2 * math.pi / 180;

  _Pose _pose = _Pose.rest;
  Timer? _settle;

  void _press() {
    _settle?.cancel();
    setState(() => _pose = widget.lifts ? _Pose.lifted : _Pose.squashed);
  }

  void _land() {
    _settle?.cancel();
    setState(() => _pose = _Pose.squashed);
    _settle = Timer(_squashHold, () {
      if (mounted) setState(() => _pose = _Pose.rest);
    });
  }

  void _release() {
    _settle?.cancel();
    setState(() => _pose = _Pose.rest);
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onPressed = widget.onPressed;
    final enabled = onPressed != null;
    final (fill, edge, ink) = switch ((enabled, widget.variant)) {
      (false, _) => (colors.surfaceSunken, colors.line, colors.inkMuted),
      (true, AppButtonVariant.primary) => (
        colors.pitch,
        colors.pitchDeep,
        colors.onPitch,
      ),
      (true, AppButtonVariant.secondary) => (
        colors.yellowCard,
        colors.yellowCardEdge,
        colors.onYellow,
      ),
    };
    final animate = !MediaQuery.disableAnimationsOf(context);
    final pose = animate && enabled ? _pose : _Pose.rest;
    final (shift, turn, edgeDepth) = switch (pose) {
      _Pose.rest => (0.0, 0.0, AppSpacing.space1),
      _Pose.lifted => (-_lift, _tilt, AppSpacing.space2),
      _Pose.squashed => (_squash, 0.0, 0.0),
    };
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      // Its own node: without this the button merges into the nearest
      // ancestor and swallows the text around it into its label.
      container: true,
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: onPressed,
      child: AnimatedContainer(
        duration: animate ? _poseDuration : Duration.zero,
        curve: Curves.easeOut,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..translateByDouble(0, shift, 0, 1)
          ..rotateZ(turn),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          boxShadow: [BoxShadow(color: edge, offset: Offset(0, edgeDepth))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            onTapDown: enabled ? (_) => _press() : null,
            onTapUp: enabled ? (_) => _land() : null,
            onTapCancel: enabled ? _release : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.space7),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space4,
                    vertical: AppSpacing.space2,
                  ),
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: ink),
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
