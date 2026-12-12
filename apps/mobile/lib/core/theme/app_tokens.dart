// Generated from design/tokens.json by design/scripts/generate-tokens.mjs. Do not edit.

import 'package:material_ui/material_ui.dart';

/// Font family names, declared in pubspec.yaml and bundled by design/scripts/fetch-fonts.mjs.
abstract final class AppFonts {
  static const display = 'Lilita One';
  static const rounded = 'Fredoka';
  static const sans = 'Nunito';
}

abstract final class AppSpacing {
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 24;
  static const double space6 = 32;
  static const double space7 = 48;
  static const double space8 = 64;
}

abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 28;
  static const double pill = 999;
}

abstract final class AppTextStyles {
  static const displayXl = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 64,
    height: 64 / 64,
    fontWeight: FontWeight.w400,
  );

  static const displayL = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 44,
    height: 48 / 44,
    fontWeight: FontWeight.w400,
  );

  static const displayM = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 30,
    height: 34 / 30,
    fontWeight: FontWeight.w400,
  );

  static const score = TextStyle(
    fontFamily: AppFonts.rounded,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w700,
  );

  static const label = TextStyle(
    fontFamily: AppFonts.rounded,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
  );

  static const button = TextStyle(
    fontFamily: AppFonts.rounded,
    fontSize: 17,
    height: 20 / 17,
    fontWeight: FontWeight.w600,
  );

  static const title = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w800,
  );

  static const body = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
  );

  static const bodyS = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );
}
