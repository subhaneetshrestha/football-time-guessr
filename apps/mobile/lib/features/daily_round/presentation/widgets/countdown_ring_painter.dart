import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A filled disc with a track and an arc for the [share] of time left,
/// starting at 12 o'clock and shrinking clockwise.
class CountdownRingPainter extends CustomPainter {
  const CountdownRingPainter({
    required this.share,
    required this.arc,
    required this.track,
    required this.fill,
    required this.strokeWidth,
  });

  final double share;
  final Color arc;
  final Color track;
  final Color fill;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;
    canvas.drawCircle(center, radius, Paint()..color = fill);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, stroke..color = track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * share,
      false,
      stroke..color = arc,
    );
  }

  @override
  bool shouldRepaint(CountdownRingPainter old) =>
      old.share != share ||
      old.arc != arc ||
      old.track != track ||
      old.fill != fill;
}
