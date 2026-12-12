import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_tokens.dart';

/// Builds the Material theme from the design tokens.
ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.light
      ? AppColors.light
      : AppColors.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.pitch,
    onPrimary: colors.onPitch,
    primaryContainer: colors.pitch,
    onPrimaryContainer: colors.onPitch,
    inversePrimary: colors.pitch,
    secondary: colors.yellowCard,
    onSecondary: colors.onYellow,
    tertiary: colors.kitSky,
    onTertiary: colors.onSky,
    error: colors.redCard,
    onError: colors.onRed,
    surface: colors.surface,
    onSurface: colors.ink,
    onSurfaceVariant: colors.inkMuted,
    surfaceContainerLowest: colors.surfaceSunken,
    surfaceContainerHighest: colors.surfaceRaised,
    outline: colors.line,
    outlineVariant: colors.line,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.surface,
    extensions: [colors],
    textTheme: _textTheme.apply(
      bodyColor: colors.ink,
      displayColor: colors.ink,
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: colors.pitch,
      foregroundColor: colors.onPitch,
    ),
  );
}

const _textTheme = TextTheme(
  displayLarge: AppTextStyles.displayXl,
  displayMedium: AppTextStyles.displayL,
  displaySmall: AppTextStyles.displayM,
  headlineMedium: AppTextStyles.score,
  titleLarge: AppTextStyles.title,
  bodyLarge: AppTextStyles.body,
  bodyMedium: AppTextStyles.body,
  bodySmall: AppTextStyles.bodyS,
  labelLarge: AppTextStyles.button,
  labelMedium: AppTextStyles.label,
  labelSmall: AppTextStyles.label,
);
