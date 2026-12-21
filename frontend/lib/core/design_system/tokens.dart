import 'package:material_ui/material_ui.dart';

/// Semantic color tokens. Widgets read these through `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceSunken,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentHover,
    required this.accentSubtle,
    required this.accentText,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.error,
    required this.errorSubtle,
    required this.info,
    required this.infoSubtle,
    required this.focusRing,
    required this.overlay,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSunken;
  final Color surfaceRaised;
  final Color border;
  final Color borderStrong;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentHover;
  final Color accentSubtle;
  final Color accentText;
  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color error;
  final Color errorSubtle;
  final Color info;
  final Color infoSubtle;
  final Color focusRing;
  final Color overlay;

  static const AppColors light = AppColors(
    canvas: Color(0xFFF7F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF1F1EE),
    surfaceRaised: Color(0xFFFFFFFF),
    border: Color(0xFFE4E4DF),
    borderStrong: Color(0xFFCFCFC8),
    divider: Color(0xFFEDEDE9),
    textPrimary: Color(0xFF16181A),
    textSecondary: Color(0xFF5B6066),
    textTertiary: Color(0xFF8A9096),
    accent: Color(0xFF2F6F62),
    accentHover: Color(0xFF286052),
    accentSubtle: Color(0xFFE7F0ED),
    accentText: Color(0xFF22564B),
    success: Color(0xFF2C7A4B),
    successSubtle: Color(0xFFE8F3EC),
    warning: Color(0xFF9A6516),
    warningSubtle: Color(0xFFFAF1E1),
    error: Color(0xFFB3261E),
    errorSubtle: Color(0xFFFBEAE8),
    info: Color(0xFF2A5C8A),
    infoSubtle: Color(0xFFE9F1F8),
    focusRing: Color(0x662F6F62),
    overlay: Color(0x5216181A),
  );

  static const AppColors dark = AppColors(
    canvas: Color(0xFF101113),
    surface: Color(0xFF17191C),
    surfaceSunken: Color(0xFF1D2024),
    surfaceRaised: Color(0xFF22262B),
    border: Color(0xFF2A2F35),
    borderStrong: Color(0xFF3A4048),
    divider: Color(0xFF24292E),
    textPrimary: Color(0xFFF2F3F4),
    textSecondary: Color(0xFFA3AAB2),
    textTertiary: Color(0xFF767D86),
    accent: Color(0xFF4E9C8B),
    accentHover: Color(0xFF5CAB9A),
    accentSubtle: Color(0xFF1C2C29),
    accentText: Color(0xFF8FCDBE),
    success: Color(0xFF5BB37D),
    successSubtle: Color(0xFF16261C),
    warning: Color(0xFFD8A755),
    warningSubtle: Color(0xFF2A2214),
    error: Color(0xFFF2857C),
    errorSubtle: Color(0xFF2C1917),
    info: Color(0xFF7FB2DC),
    infoSubtle: Color(0xFF15212C),
    focusRing: Color(0x8C4E9C8B),
    overlay: Color(0x8C000000),
  );

  /// Ordered categorical series for charts, readable in both themes.
  static const List<Color> chartSeries = [
    Color(0xFF2F6F62),
    Color(0xFF2A5C8A),
    Color(0xFF9A6516),
    Color(0xFF6B4E8F),
    Color(0xFFB3261E),
    Color(0xFF3E6B2C),
    Color(0xFF8A4B2A),
    Color(0xFF4F5B66),
  ];

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSunken,
    Color? surfaceRaised,
    Color? border,
    Color? borderStrong,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? accentHover,
    Color? accentSubtle,
    Color? accentText,
    Color? success,
    Color? successSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? error,
    Color? errorSubtle,
    Color? info,
    Color? infoSubtle,
    Color? focusRing,
    Color? overlay,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentSubtle: accentSubtle ?? this.accentSubtle,
      accentText: accentText ?? this.accentText,
      success: success ?? this.success,
      successSubtle: successSubtle ?? this.successSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      error: error ?? this.error,
      errorSubtle: errorSubtle ?? this.errorSubtle,
      info: info ?? this.info,
      infoSubtle: infoSubtle ?? this.infoSubtle,
      focusRing: focusRing ?? this.focusRing,
      overlay: overlay ?? this.overlay,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      canvas: mix(canvas, other.canvas),
      surface: mix(surface, other.surface),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      divider: mix(divider, other.divider),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      accent: mix(accent, other.accent),
      accentHover: mix(accentHover, other.accentHover),
      accentSubtle: mix(accentSubtle, other.accentSubtle),
      accentText: mix(accentText, other.accentText),
      success: mix(success, other.success),
      successSubtle: mix(successSubtle, other.successSubtle),
      warning: mix(warning, other.warning),
      warningSubtle: mix(warningSubtle, other.warningSubtle),
      error: mix(error, other.error),
      errorSubtle: mix(errorSubtle, other.errorSubtle),
      info: mix(info, other.info),
      infoSubtle: mix(infoSubtle, other.infoSubtle),
      focusRing: mix(focusRing, other.focusRing),
      overlay: mix(overlay, other.overlay),
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// Spacing scale — 4px base.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  // Layout constants.
  static const double sidebarWidth = 264;
  static const double railWidth = 72;
  static const double headerHeight = 56;
  static const double contentMaxWidth = 1440;
  static const double rowHeight = 44;
  static const double rowHeightDense = 36;
  static const double controlHeight = 36;
  static const double touchTarget = 44;
  static const double panelPadding = 16;
  static const double dashboardPanelPadding = 20;
  static const double formRowGap = 16;
  static const double labelGap = 6;
  static const double proseMaxWidth = 720;
}

/// Corner radii. One radius per component class.
abstract final class Radii {
  static const Radius sm = Radius.circular(6);
  static const Radius md = Radius.circular(8);
  static const Radius lg = Radius.circular(12);
  static const Radius full = Radius.circular(999);

  static const BorderRadius allSm = BorderRadius.all(sm);
  static const BorderRadius allMd = BorderRadius.all(md);
  static const BorderRadius allLg = BorderRadius.all(lg);
  static const BorderRadius allFull = BorderRadius.all(full);
}

/// Motion tokens. Durations collapse to zero when reduced motion is requested.
abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutQuint;
  static const Curve inOut = Curves.easeInOutCubic;
}

/// Elevation levels; dark theme substitutes borders for shadows.
abstract final class Elevation {
  static const List<BoxShadow> level1 = [
    BoxShadow(color: Color(0x0F10121A), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A10121A), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> level2 = [
    BoxShadow(color: Color(0x1A10121A), blurRadius: 24, offset: Offset(0, 8)),
  ];
  static const List<BoxShadow> level3 = [
    BoxShadow(color: Color(0x2910121A), blurRadius: 48, offset: Offset(0, 16)),
  ];
}

/// Central breakpoints. Never hardcode a width in a feature widget.
enum WindowClass { compact, medium, expanded, large }

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 1024;
  static const double large = 1440;

  static WindowClass of(double width) {
    if (width < medium) return WindowClass.compact;
    if (width < expanded) return WindowClass.medium;
    if (width < large) return WindowClass.expanded;
    return WindowClass.large;
  }
}

extension WindowClassX on WindowClass {
  bool get isCompact => this == WindowClass.compact;
  bool get isMedium => this == WindowClass.medium;
  bool get isDesktop => this == WindowClass.expanded || this == WindowClass.large;
  bool get usesRail => this == WindowClass.medium;
  bool get usesBottomNav => this == WindowClass.compact;

  /// Content gutter for this window class.
  double get gutter => switch (this) {
    WindowClass.compact => 12,
    WindowClass.medium => 16,
    _ => 24,
  };

  /// Number of dashboard columns that fit comfortably.
  int get columns => switch (this) {
    WindowClass.compact => 1,
    WindowClass.medium => 2,
    WindowClass.expanded => 3,
    WindowClass.large => 4,
  };
}
