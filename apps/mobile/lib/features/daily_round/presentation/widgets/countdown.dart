import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors_context.dart';
import '../../../../l10n/l10n_context.dart';
import 'countdown_color.dart';
import 'countdown_ring_painter.dart';

/// The guess timer: a ring that drains and shifts from green through orange to
/// red. In the last [urgentSeconds] it thumps like a heartbeat inside a pulsing
/// red glow. Reduced motion keeps the colours and the glow but drops the thump.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.remaining, required this.total});

  final Duration remaining;
  final Duration total;

  /// At or below this many seconds the timer starts to thump.
  static const urgentSeconds = 10;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown>
    with SingleTickerProviderStateMixin {
  static const _size = 64.0;

  /// Big enough that the glow fades out well past the ring (0.5 x 124 x 0.7, about 43 px from
  /// the centre) while the gradient ends inside its circle. A gradient that overruns its circle
  /// (radius above 0.5) crashes the Android emulator's renderer while it pulses.
  static const _glowSize = 124.0;
  static const _ringWidth = 6.0;
  static const _glowOpacity = 0.6;

  static const _glowMidStop = 0.45;
  static const _glowMidShare = 0.35;
  static const _glowEdgeStop = 0.7;
  static const _ringStep = Duration(milliseconds: 250);
  static const _heartbeat = Duration(seconds: 1);

  /// Two beats then a rest: scale at each keyframe of one loop.
  static final _thump = TweenSequence<double>([
    _beat(1, 1.16, 12),
    _beat(1.16, 1.02, 13),
    _beat(1.02, 1.1, 10),
    _beat(1.1, 1, 10),
    TweenSequenceItem(tween: ConstantTween(1), weight: 55),
  ]);

  static TweenSequenceItem<double> _beat(
    double from,
    double to,
    double weight,
  ) => TweenSequenceItem(
    tween: Tween(
      begin: from,
      end: to,
    ).chain(CurveTween(curve: Curves.easeInOut)),
    weight: weight,
  );

  late final AnimationController _beatLoop = AnimationController(
    vsync: this,
    duration: _heartbeat,
  );

  int get _seconds =>
      (widget.remaining.inMilliseconds.clamp(0, widget.total.inMilliseconds) /
              Duration.millisecondsPerSecond)
          .ceil();

  bool get _urgent => _seconds <= Countdown.urgentSeconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBeat();
  }

  @override
  void didUpdateWidget(Countdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBeat();
  }

  void _syncBeat() {
    final beating = _urgent && !MediaQuery.disableAnimationsOf(context);
    if (beating && !_beatLoop.isAnimating) {
      _beatLoop.repeat();
    } else if (!beating && _beatLoop.isAnimating) {
      _beatLoop.stop();
      _beatLoop.value = 0;
    }
  }

  @override
  void dispose() {
    _beatLoop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final share = widget.total.inMilliseconds == 0
        ? 0.0
        : (widget.remaining.inMilliseconds / widget.total.inMilliseconds).clamp(
            0.0,
            1.0,
          );
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      label: context.l10n.timerLabel(_seconds),
      excludeSemantics: true,
      child: ScaleTransition(
        scale: _thump.animate(_beatLoop),
        child: SizedBox(
          width: _size,
          height: _size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (_urgent)
                Opacity(
                  opacity: _glowOpacity,
                  child: Container(
                    width: _glowSize,
                    height: _glowSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          colors.redCard,
                          colors.redCard.withValues(alpha: _glowMidShare),
                          colors.redCard.withValues(alpha: 0),
                        ],
                        stops: const [0, _glowMidStop, _glowEdgeStop],
                      ),
                    ),
                  ),
                ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: share),
                duration: animate ? _ringStep : Duration.zero,
                builder: (context, value, _) {
                  final color = countdownColor(colors, value);
                  return CustomPaint(
                    size: const Size.square(_size),
                    painter: CountdownRingPainter(
                      share: value,
                      arc: color,
                      track: colors.line,
                      fill: colors.surfaceRaised,
                      strokeWidth: _ringWidth,
                    ),
                    child: SizedBox.square(
                      dimension: _size,
                      child: Center(
                        child: Text(
                          '$_seconds',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: color,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
