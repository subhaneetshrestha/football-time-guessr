import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Blends [from] into [to] in the OKLCH colour space, like CSS
/// `color-mix(in oklch, ...)`. [t] is how far towards [to]: 0 gives [from]
/// and 1 gives [to]. Hue takes the shorter way round the wheel.
Color mixOklch(Color from, Color to, double t) {
  final a = _Oklch.of(from);
  final b = _Oklch.of(to);
  final share = t.clamp(0.0, 1.0);
  var hueGap = b.hue - a.hue;
  if (hueGap > math.pi) hueGap -= 2 * math.pi;
  if (hueGap < -math.pi) hueGap += 2 * math.pi;
  return _Oklch(
    a.lightness + (b.lightness - a.lightness) * share,
    a.chroma + (b.chroma - a.chroma) * share,
    a.hue + hueGap * share,
  ).toColor(alpha: from.a + (to.a - from.a) * share);
}

class _Oklch {
  const _Oklch(this.lightness, this.chroma, this.hue);

  final double lightness;
  final double chroma;
  final double hue;

  factory _Oklch.of(Color color) {
    final r = _toLinear(color.r);
    final g = _toLinear(color.g);
    final b = _toLinear(color.b);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
    final a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
    final bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    return _Oklch(lightness, math.sqrt(a * a + bb * bb), math.atan2(bb, a));
  }

  Color toColor({required double alpha}) {
    final a = chroma * math.cos(hue);
    final b = chroma * math.sin(hue);
    final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3);
    final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3);
    final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3);
    return Color.from(
      alpha: alpha,
      red: _fromLinear(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
      green: _fromLinear(
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      ),
      blue: _fromLinear(
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
      ),
    );
  }

  static double _cbrt(double x) =>
      x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

  static double _toLinear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  static double _fromLinear(double c) {
    final clamped = c.clamp(0.0, 1.0);
    return clamped <= 0.0031308
        ? clamped * 12.92
        : 1.055 * math.pow(clamped, 1 / 2.4) - 0.055;
  }
}
