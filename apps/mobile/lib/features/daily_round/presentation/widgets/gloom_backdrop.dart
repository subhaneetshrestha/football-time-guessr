import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/oklch.dart';

/// Behind the page once time is up: the floodlights go out. The background
/// dims to a flat gloom in stuttering steps, like stadium lights powering
/// down, under a vignette that darkens the edges. Then nothing moves. Reduced
/// motion shows the final gloom and vignette with no flicker.
class GloomBackdrop extends StatefulWidget {
  const GloomBackdrop({super.key});

  @override
  State<GloomBackdrop> createState() => _GloomBackdropState();
}

class _GloomBackdropState extends State<GloomBackdrop>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 1200);

  /// Opacity held from each progress mark until the next: no easing between,
  /// so the lights stutter. Same marks as the web's lights-out keyframes.
  static const _steps = [
    (from: 0.2, opacity: 0.7),
    (from: 0.4, opacity: 0.35),
    (from: 0.65, opacity: 0.85),
    (from: 1.0, opacity: 1.0),
  ];

  /// How much of the scoreboard blue the page picks up.
  static const _dim = 0.35;

  /// The vignette is clear inside this share of the way to the corner and
  /// reaches [_vignetteEdgeOpacity] at the edge.
  static const _vignetteClear = 0.45;
  static const _vignetteEdgeOpacity = 0.55;
  static const _towardCorner = 0.7071;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );

  static double _opacityAt(double progress) {
    var opacity = 0.0;
    for (final step in _steps) {
      if (progress >= step.from) opacity = step.opacity;
    }
    return opacity;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gloom = mixOklch(colors.surface, colors.scoreboard, _dim);
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) =>
                Opacity(opacity: _opacityAt(_controller.value), child: child),
            child: ColoredBox(
              color: gloom,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: _towardCorner,
                    colors: [
                      colors.scoreboard.withValues(alpha: 0),
                      colors.scoreboard.withValues(alpha: _vignetteEdgeOpacity),
                    ],
                    stops: const [_vignetteClear, 1],
                    transform: const _Ellipse(),
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stretches a circular gradient into an ellipse that fills its box.
class _Ellipse extends GradientTransform {
  const _Ellipse();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final c = bounds.center;
    final tall = bounds.height > bounds.width;
    final sx = tall ? 1.0 : bounds.width / bounds.height;
    final sy = tall ? bounds.height / bounds.width : 1.0;
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(sx, sy, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}
