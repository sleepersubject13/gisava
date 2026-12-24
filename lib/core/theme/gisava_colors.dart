import 'package:material_ui/material_ui.dart';

@immutable
class GisavaColors extends ThemeExtension<GisavaColors> {
  const GisavaColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceElevated,
    required this.ink,
    required this.inkMuted,
    required this.forest,
    required this.leaf,
    required this.leafSoft,
    required this.ochre,
    required this.ochreSoft,
    required this.border,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.pending,
    required this.pendingSoft,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceElevated;
  final Color ink;
  final Color inkMuted;
  final Color forest;
  final Color leaf;
  final Color leafSoft;
  final Color ochre;
  final Color ochreSoft;
  final Color border;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color pending;
  final Color pendingSoft;

  static const light = GisavaColors(
    canvas: Color(0xFFF8F7F1),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEDF1E8),
    surfaceElevated: Color(0xFFF3F5EE),
    ink: Color(0xFF1A241F),
    inkMuted: Color(0xFF5A6760),
    forest: Color(0xFF183C32),
    leaf: Color(0xFFBCE58C),
    leafSoft: Color(0xFFE5F2D6),
    ochre: Color(0xFF9C6B19),
    ochreSoft: Color(0xFFF6E9CF),
    border: Color(0xFFD9E1D4),
    success: Color(0xFF1F6B45),
    successSoft: Color(0xFFE1F2E8),
    warning: Color(0xFF9A6314),
    warningSoft: Color(0xFFF7EBD6),
    error: Color(0xFFB34141),
    errorSoft: Color(0xFFFAE4E4),
    pending: Color(0xFF285985),
    pendingSoft: Color(0xFFE1ECF6),
  );

  static const dark = GisavaColors(
    canvas: Color(0xFF0E1814),
    surface: Color(0xFF15231E),
    surfaceMuted: Color(0xFF1D2F28),
    surfaceElevated: Color(0xFF22362E),
    ink: Color(0xFFEDF3EB),
    inkMuted: Color(0xFF9AA9A0),
    forest: Color(0xFFBCE58C),
    leaf: Color(0xFFBCE58C),
    leafSoft: Color(0xFF213A2A),
    ochre: Color(0xFFE9BE78),
    ochreSoft: Color(0xFF332919),
    border: Color(0xFF2B4037),
    success: Color(0xFF7FD99B),
    successSoft: Color(0xFF1A3527),
    warning: Color(0xFFE9BE78),
    warningSoft: Color(0xFF362A17),
    error: Color(0xFFEB8181),
    errorSoft: Color(0xFF3B2021),
    pending: Color(0xFF81B9EC),
    pendingSoft: Color(0xFF1B2E3E),
  );

  @override
  GisavaColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? surfaceElevated,
    Color? ink,
    Color? inkMuted,
    Color? forest,
    Color? leaf,
    Color? leafSoft,
    Color? ochre,
    Color? ochreSoft,
    Color? border,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? pending,
    Color? pendingSoft,
  }) {
    return GisavaColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      forest: forest ?? this.forest,
      leaf: leaf ?? this.leaf,
      leafSoft: leafSoft ?? this.leafSoft,
      ochre: ochre ?? this.ochre,
      ochreSoft: ochreSoft ?? this.ochreSoft,
      border: border ?? this.border,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      pending: pending ?? this.pending,
      pendingSoft: pendingSoft ?? this.pendingSoft,
    );
  }

  @override
  GisavaColors lerp(ThemeExtension<GisavaColors>? other, double t) {
    if (other is! GisavaColors) return this;
    return GisavaColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      forest: Color.lerp(forest, other.forest, t)!,
      leaf: Color.lerp(leaf, other.leaf, t)!,
      leafSoft: Color.lerp(leafSoft, other.leafSoft, t)!,
      ochre: Color.lerp(ochre, other.ochre, t)!,
      ochreSoft: Color.lerp(ochreSoft, other.ochreSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      pendingSoft: Color.lerp(pendingSoft, other.pendingSoft, t)!,
    );
  }
}

extension GisavaThemeContext on BuildContext {
  GisavaColors get gisavaColors =>
      Theme.of(this).extension<GisavaColors>() ?? GisavaColors.light;
}
