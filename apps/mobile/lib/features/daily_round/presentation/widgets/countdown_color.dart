import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/oklch.dart';

/// Timer colour for the [share] of time left (1 is full, 0 is out): pitch
/// green at full, corner-flag orange at half and red-card red at zero, blended
/// continuously in between.
Color countdownColor(AppColors colors, double share) {
  final s = share.clamp(0.0, 1.0);
  return s >= 0.5
      ? mixOklch(colors.cornerFlag, colors.pitch, (s - 0.5) * 2)
      : mixOklch(colors.redCard, colors.cornerFlag, s * 2);
}
