import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/geo_point.dart';
import 'map_projection.dart';

/// Paints the world as a football pitch: mowing stripes, a halfway line on the
/// prime meridian, a centre circle, penalty boxes, the player's pin and, once
/// locked in, the orange answer marker.
class PitchMapPainter extends CustomPainter {
  PitchMapPainter({required this.colors, this.pin, this.answer});

  final AppColors colors;
  final GeoPoint? pin;
  final GeoPoint? answer;

  static const _stripeCount = 12;
  static const _lineWidth = 2.0;
  static const _centreCircleShare = 0.18;
  static const _boxWidthShare = 0.12;
  static const _boxHeightShare = 0.5;
  static const _pinRadius = 11.0;
  static const _pinEdgeWidth = 3.0;
  static const _flagPoleHeight = 26.0;
  static const _flagSize = 12.0;
  static const _dashLength = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    _paintStripes(canvas, size);
    _paintMarkings(canvas, size);
    final pin = this.pin;
    final answer = this.answer;
    if (pin != null && answer != null) {
      _paintLink(
        canvas,
        MapProjection.toOffset(pin, size),
        MapProjection.toOffset(answer, size),
      );
    }
    if (answer != null) {
      _paintAnswer(canvas, MapProjection.toOffset(answer, size));
    }
    if (pin != null) {
      _paintPin(canvas, MapProjection.toOffset(pin, size));
    }
  }

  void _paintStripes(Canvas canvas, Size size) {
    final stripeWidth = size.width / _stripeCount;
    for (var i = 0; i < _stripeCount; i++) {
      final paint = Paint()
        ..color = i.isEven ? colors.pitchStripeA : colors.pitchStripeB;
      canvas.drawRect(
        Rect.fromLTWH(i * stripeWidth, 0, stripeWidth, size.height),
        paint,
      );
    }
  }

  void _paintMarkings(Canvas canvas, Size size) {
    final line = Paint()
      ..color = colors.chalk
      ..style = PaintingStyle.stroke
      ..strokeWidth = _lineWidth;
    final centre = size.center(Offset.zero);
    canvas
      ..drawRect(Offset.zero & size, line)
      ..drawLine(Offset(centre.dx, 0), Offset(centre.dx, size.height), line)
      ..drawCircle(centre, size.height * _centreCircleShare, line);
    final boxSize = Size(
      size.width * _boxWidthShare,
      size.height * _boxHeightShare,
    );
    canvas
      ..drawRect(
        Rect.fromLTWH(
          0,
          centre.dy - boxSize.height / 2,
          boxSize.width,
          boxSize.height,
        ),
        line,
      )
      ..drawRect(
        Rect.fromLTWH(
          size.width - boxSize.width,
          centre.dy - boxSize.height / 2,
          boxSize.width,
          boxSize.height,
        ),
        line,
      );
  }

  void _paintLink(Canvas canvas, Offset from, Offset to) {
    final paint = Paint()
      ..color = colors.chalk
      ..strokeWidth = _lineWidth;
    final length = (to - from).distance;
    if (length == 0) return;
    final step = (to - from) / length;
    for (var d = 0.0; d < length; d += _dashLength * 2) {
      final end = d + _dashLength < length ? d + _dashLength : length;
      canvas.drawLine(from + step * d, from + step * end, paint);
    }
  }

  void _paintPin(Canvas canvas, Offset at) {
    canvas
      ..drawCircle(at, _pinRadius, Paint()..color = colors.yellowCard)
      ..drawCircle(
        at,
        _pinRadius,
        Paint()
          ..color = colors.yellowCardEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = _pinEdgeWidth,
      );
  }

  void _paintAnswer(Canvas canvas, Offset at) {
    final top = at - const Offset(0, _flagPoleHeight);
    final pole = Paint()
      ..color = colors.cornerFlagEdge
      ..strokeWidth = _pinEdgeWidth;
    final flag = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(top.dx + _flagSize, top.dy + _flagSize / 2)
      ..lineTo(top.dx, top.dy + _flagSize)
      ..close();
    canvas
      ..drawLine(at, top, pole)
      ..drawPath(flag, Paint()..color = colors.cornerFlag)
      ..drawCircle(at, _pinEdgeWidth, pole);
  }

  @override
  bool shouldRepaint(PitchMapPainter old) =>
      old.colors != colors || old.pin != pin || old.answer != answer;
}
