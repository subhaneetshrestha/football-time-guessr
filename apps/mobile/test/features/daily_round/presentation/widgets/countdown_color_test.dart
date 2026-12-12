import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_time_guessr/core/theme/app_colors.dart';
import 'package:football_time_guessr/core/theme/oklch.dart';
import 'package:football_time_guessr/features/daily_round/presentation/widgets/countdown_color.dart';

const _colors = AppColors.light;

Matcher _near(Color expected) => predicate<Color>(
  (c) =>
      (c.r - expected.r).abs() < 0.004 &&
      (c.g - expected.g).abs() < 0.004 &&
      (c.b - expected.b).abs() < 0.004,
  'is $expected',
);

void main() {
  group('countdownColor', () {
    test('is pitch green at full time, orange at half and red at zero', () {
      expect(countdownColor(_colors, 1), _near(_colors.pitch));
      expect(countdownColor(_colors, 0.5), _near(_colors.cornerFlag));
      expect(countdownColor(_colors, 0), _near(_colors.redCard));
    });

    test('stays within range for out-of-range shares', () {
      expect(countdownColor(_colors, 2), _near(_colors.pitch));
      expect(countdownColor(_colors, -1), _near(_colors.redCard));
    });

    test('shifts smoothly, with no jumps, from full to out', () {
      var previous = countdownColor(_colors, 1);
      for (var share = 0.99; share >= -0.0001; share -= 0.01) {
        final color = countdownColor(_colors, share);
        expect((color.r - previous.r).abs(), lessThan(0.08));
        expect((color.g - previous.g).abs(), lessThan(0.08));
        expect((color.b - previous.b).abs(), lessThan(0.08));
        previous = color;
      }
    });

    test('is neither pitch nor orange between them', () {
      final between = countdownColor(_colors, 0.75);
      expect(between, isNot(_near(_colors.pitch)));
      expect(between, isNot(_near(_colors.cornerFlag)));
    });
  });

  group('mixOklch', () {
    test('returns the ends at 0 and 1', () {
      const a = Color(0xFF2E9E4F);
      const b = Color(0xFFD32F2F);
      expect(mixOklch(a, b, 0), _near(a));
      expect(mixOklch(a, b, 1), _near(b));
    });

    test('mixes white and black to the perceptual mid grey, like CSS', () {
      final mid = mixOklch(
        const Color(0xFFFFFFFF),
        const Color(0xFF000000),
        0.5,
      );
      expect(mid, _near(const Color(0xFF636363)));
    });
  });
}
