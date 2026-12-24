import 'package:material_ui/material_ui.dart';

import 'gisava_colors.dart';

abstract final class GisavaTypography {
  static const String sansFamily = 'PlusJakartaSans';
  static const String monoFamily = 'JetBrainsMono';

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextTheme buildTextTheme(GisavaColors colors) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: sansFamily,
        fontSize: 40,
        height: 1.12,
        letterSpacing: -0.9,
        fontWeight: FontWeight.w700,
        color: colors.ink,
        fontFeatures: tabularFigures,
      ),
      displayMedium: TextStyle(
        fontFamily: sansFamily,
        fontSize: 32,
        height: 1.15,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w700,
        color: colors.ink,
        fontFeatures: tabularFigures,
      ),
      headlineLarge: TextStyle(
        fontFamily: sansFamily,
        fontSize: 28,
        height: 1.2,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w700,
        color: colors.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: sansFamily,
        fontSize: 22,
        height: 1.25,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w700,
        color: colors.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: sansFamily,
        fontSize: 18,
        height: 1.3,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: sansFamily,
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      titleSmall: TextStyle(
        fontFamily: sansFamily,
        fontSize: 14,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: sansFamily,
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: colors.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: sansFamily,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: colors.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: sansFamily,
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: colors.inkMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: sansFamily,
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      labelMedium: TextStyle(
        fontFamily: sansFamily,
        fontSize: 12,
        height: 1.25,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w600,
        color: colors.inkMuted,
      ),
      labelSmall: TextStyle(
        fontFamily: sansFamily,
        fontSize: 11,
        height: 1.25,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w500,
        color: colors.inkMuted,
      ),
    );
  }

  static TextStyle monoStyle(
    BuildContext context, {
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.gisavaColors.ink,
      fontFeatures: tabularFigures,
    );
  }

  static TextStyle figureStyle(
    BuildContext context, {
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: sansFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.gisavaColors.ink,
      fontFeatures: tabularFigures,
    );
  }
}
