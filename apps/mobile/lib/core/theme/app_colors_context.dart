import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
