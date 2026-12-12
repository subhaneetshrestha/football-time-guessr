import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../core/theme/app_tokens.dart';

/// The referee's red card, dropping in with a wobble when time runs out. With
/// reduced motion it simply sits at rest.
class RedCardDrop extends StatefulWidget {
  const RedCardDrop({super.key});

  static const width = 48.0;
  static const height = 64.0;

  @override
  State<RedCardDrop> createState() => _RedCardDropState();
}

class _RedCardDropState extends State<RedCardDrop>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 700);
  static const _overshoot = Cubic(0.2, 1.5, 0.4, 1);

  /// Fractions of the card's height to shift down, as in the keyframes: it
  /// starts above its spot, lands a little low, and settles.
  static final _drop = _keyframes([-1.2, 0.06, 0.06, 0]);
  static final _turn = _keyframes([-25, 8, -4, 6]);
  static final _fade = _keyframes([0, 1, 1, 1]);
  static const _stops = [60.0, 20.0, 20.0];

  static Animatable<double> _keyframes(List<double> v) => TweenSequence([
    for (var i = 0; i < _stops.length; i++)
      TweenSequenceItem(
        tween: Tween(
          begin: v[i],
          end: v[i + 1],
        ).chain(CurveTween(curve: _overshoot)),
        weight: _stops[i],
      ),
  ]);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return Opacity(
          opacity: _fade.transform(t).clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset(0, _drop.transform(t)),
            child: Transform.rotate(
              angle: _turn.transform(t) * math.pi / 180,
              child: child,
            ),
          ),
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.redCard,
          borderRadius: BorderRadius.circular(AppRadius.sm / 2),
          boxShadow: [
            BoxShadow(
              color: colors.redCardEdge,
              offset: const Offset(0, AppSpacing.space1),
            ),
          ],
        ),
        child: const SizedBox(
          width: RedCardDrop.width,
          height: RedCardDrop.height,
        ),
      ),
    );
  }
}
