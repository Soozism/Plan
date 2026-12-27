import 'package:material_ui/material_ui.dart';

/// دفترِ شب — Daftar-e Shab ("The Night Ledger") design tokens.
/// Warm paper by day, ink-night by dark; one deep-teal accent;
/// saffron ONLY as the thread (today / now / streak / relations).
/// No widget may hardcode a hex, radius, or duration — read tokens.
/// Semantic tokens live in this ThemeExtension; ColorScheme/TextTheme
/// are derived from them in theme.dart.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.sheet,
    required this.surface,
    required this.surfaceSunken,
    required this.surfaceRaised,
    required this.surfaceHover,
    required this.surfaceSelected,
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
    required this.onAccent,
    required this.thread,
    required this.threadBright,
    required this.threadSubtle,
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

  /// room wall / sidebar — dimmer than the sheet
  final Color canvas;
  /// floating content sheet
  final Color sheet;
  /// cards, rows, inputs
  final Color surface;
  /// hover / sunken wells (surfaceHover)
  final Color surfaceSunken;
  /// popovers, palette, dialogs
  final Color surfaceRaised;
  /// row/button hover
  final Color surfaceHover;
  /// selected row/nav (teal tint)
  final Color surfaceSelected;
  /// hairlines
  final Color border;
  /// input borders
  final Color borderStrong;
  /// dividers
  final Color divider;
  /// ink
  final Color textPrimary;
  /// secondary ink
  final Color textSecondary;
  /// muted metadata
  final Color textTertiary;
  /// deep teal: CTA/selection/focus
  final Color accent;
  final Color accentHover;
  /// accent tint fill
  final Color accentSubtle;
  /// accent as text
  final Color accentText;
  /// text on accent
  final Color onAccent;
  /// saffron thread — today/now/streak/relations ONLY
  final Color thread;
  /// saffron graphics only
  final Color threadBright;
  /// saffron tint
  final Color threadSubtle;
  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  /// danger
  final Color error;
  final Color errorSubtle;
  final Color info;
  final Color infoSubtle;
  final Color focusRing;
  /// scrim
  final Color overlay;

  static const AppColors light = AppColors(
    canvas: Color(0xFFEFE9DC),
    sheet: Color(0xFFF7F3EC),
    surface: Color(0xFFFFFCF7),
    surfaceSunken: Color(0xFFF1EBDF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceHover: Color(0xFFF1EBDF),
    surfaceSelected: Color(0xFFE3EFEA),
    border: Color(0xFFE2DAC9),
    borderStrong: Color(0xFFC9BFA6),
    divider: Color(0xFFE8E0CF),
    textPrimary: Color(0xFF1B201D),
    textSecondary: Color(0xFF4C554F),
    textTertiary: Color(0xFF5F6861),
    accent: Color(0xFF0C5F56),
    accentHover: Color(0xFF0A4F47),
    accentSubtle: Color(0xFFDDEEE8),
    accentText: Color(0xFF0A4F47),
    onAccent: Color(0xFFFFFFFF),
    thread: Color(0xFFB45309),
    threadBright: Color(0xFFD97706),
    threadSubtle: Color(0xFFF7E8D2),
    success: Color(0xFF177245),
    successSubtle: Color(0xFFE0EFE4),
    warning: Color(0xFF9A6206),
    warningSubtle: Color(0xFFF6ECD4),
    error: Color(0xFFB42318),
    errorSubtle: Color(0xFFF9E3DF),
    info: Color(0xFF175CD3),
    infoSubtle: Color(0xFFE1EBFA),
    focusRing: Color(0xFF0C5F56),
    overlay: Color(0x73101412),
  );

  static const AppColors dark = AppColors(
    canvas: Color(0xFF0A0E0C),
    sheet: Color(0xFF101613),
    surface: Color(0xFF171E1A),
    surfaceSunken: Color(0xFF212B25),
    surfaceRaised: Color(0xFF1E2621),
    surfaceHover: Color(0xFF212B25),
    surfaceSelected: Color(0xFF17332C),
    border: Color(0xFF28322C),
    borderStrong: Color(0xFF3A463F),
    divider: Color(0xFF222B26),
    textPrimary: Color(0xFFF0ECE3),
    textSecondary: Color(0xFFB9C0B9),
    textTertiary: Color(0xFFA3ABA3),
    accent: Color(0xFF4CC2AE),
    accentHover: Color(0xFF6BD0BE),
    accentSubtle: Color(0xFF17332C),
    accentText: Color(0xFF6BD0BE),
    onAccent: Color(0xFF06231E),
    thread: Color(0xFFE8A33D),
    threadBright: Color(0xFFF2B95C),
    threadSubtle: Color(0xFF33270F),
    success: Color(0xFF4CC38A),
    successSubtle: Color(0xFF14301F),
    warning: Color(0xFFE8B33D),
    warningSubtle: Color(0xFF332A10),
    error: Color(0xFFF27D72),
    errorSubtle: Color(0xFF381B17),
    info: Color(0xFF7FB3F0),
    infoSubtle: Color(0xFF16283D),
    focusRing: Color(0xFF4CC2AE),
    overlay: Color(0x8C000000),
  );

  /// Area jewel palette (user picks per Area; dot/thread/tint only,
  /// never a filled rainbow card). Index-stable across themes.
  static const List<Color> jewelsLight = [
    Color(0xFF0C5F56), Color(0xFF2456A6), Color(0xFF0E7C86),
    Color(0xFF177245), Color(0xFFB45309), Color(0xFFA63A50),
    Color(0xFF6D4A7A), Color(0xFF9A5B3C), Color(0xFF55606E),
    Color(0xFF5F7028),
  ];
  static const List<Color> jewelsDark = [
    Color(0xFF4CC2AE), Color(0xFF7FA8E0), Color(0xFF4FC3CF),
    Color(0xFF4CC38A), Color(0xFFE8A33D), Color(0xFFE58AA0),
    Color(0xFFB79AC9), Color(0xFFD29B78), Color(0xFF9FABB8),
    Color(0xFFA9BC6B),
  ];

  /// Jewel for a stored hex/name seed, harmonised to this theme.
  /// Unknown seeds fall back to teal — never a hardcoded area colour.
  Color jewelFor(String? seed) {
    final dark = sheet.computeLuminance() < 0.2;
    final palette = dark ? jewelsDark : jewelsLight;
    if (seed == null || seed.isEmpty) return palette.first;
    final parsed = parseHexColor(seed);
    if (parsed != null) {
      // Snap a stored colour to the nearest jewel so identity stays
      // in the muted jewel family on both themes.
      var best = palette.first;
      var bestDist = double.infinity;
      for (final j in palette) {
        final d = (j.r - parsed.r) * (j.r - parsed.r) +
            (j.g - parsed.g) * (j.g - parsed.g) +
            (j.b - parsed.b) * (j.b - parsed.b);
        if (d < bestDist) { bestDist = d; best = j; }
      }
      return best;
    }
    final idx = seed.codeUnits.fold<int>(0, (a, b) => a + b) % palette.length;
    return palette[idx];
  }

  static Color? parseHexColor(String value) {
    final v = value.trim().replaceFirst('#', '');
    if (v.length != 6 && v.length != 8) return null;
    final n = int.tryParse(v, radix: 16);
    if (n == null) return null;
    return Color(v.length == 6 ? 0xFF000000 | n : n);
  }

  /// 10% jewel tint over surface (compute, never hardcode tints).
  Color jewelSoft(Color jewel) =>
      Color.alphaBlend(jewel.withValues(alpha: 0.12), surface);

  /// Data-viz: teal emphasis + saffron/lapis/pomegranate/olive/plum.
  List<Color> get vizSeries => [
        accent, thread, jewelFor('#2456A6'), jewelFor('#A63A50'),
        jewelFor('#5F7028'), jewelFor('#6D4A7A'),
      ];

  /// Static categorical series (back-compat for chart call sites).
  static const List<Color> chartSeries = [
    Color(0xFF0C5F56), Color(0xFFB45309), Color(0xFF2456A6),
    Color(0xFFA63A50), Color(0xFF5F7028), Color(0xFF6D4A7A),
    Color(0xFF0E7C86), Color(0xFF9A5B3C),
  ];

  /// Habit heatmap 5-step teal intensity.
  List<Color> get heatmap => sheet.computeLuminance() < 0.2
      ? const [Color(0xFF1B2A24), Color(0xFF1F4638), Color(0xFF256B54),
          Color(0xFF2E9B7A), Color(0xFF4CC2AE)]
      : const [Color(0xFFE7EFEA), Color(0xFFBFE0D2), Color(0xFF7FBFA6),
          Color(0xFF2E8B74), Color(0xFF0C5F56)];

  @override
  AppColors copyWith({
    Color? canvas,
    Color? sheet,
    Color? surface,
    Color? surfaceSunken,
    Color? surfaceRaised,
    Color? surfaceHover,
    Color? surfaceSelected,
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
    Color? onAccent,
    Color? thread,
    Color? threadBright,
    Color? threadSubtle,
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
  }) => AppColors(
        canvas: canvas ?? this.canvas,
        sheet: sheet ?? this.sheet,
        surface: surface ?? this.surface,
        surfaceSunken: surfaceSunken ?? this.surfaceSunken,
        surfaceRaised: surfaceRaised ?? this.surfaceRaised,
        surfaceHover: surfaceHover ?? this.surfaceHover,
        surfaceSelected: surfaceSelected ?? this.surfaceSelected,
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
        onAccent: onAccent ?? this.onAccent,
        thread: thread ?? this.thread,
        threadBright: threadBright ?? this.threadBright,
        threadSubtle: threadSubtle ?? this.threadSubtle,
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

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      canvas: mix(canvas, other.canvas),
      sheet: mix(sheet, other.sheet),
      surface: mix(surface, other.surface),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceHover: mix(surfaceHover, other.surfaceHover),
      surfaceSelected: mix(surfaceSelected, other.surfaceSelected),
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
      onAccent: mix(onAccent, other.onAccent),
      thread: mix(thread, other.thread),
      threadBright: mix(threadBright, other.threadBright),
      threadSubtle: mix(threadSubtle, other.threadSubtle),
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

/// Spacing — 4px grid.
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

  static const double sidebarWidth = 264;
  static const double sidebarWidthXl = 280;
  static const double railWidth = 64;
  static const double headerHeight = 52;
  static const double contentMaxWidth = 1280;
  static const double sheetMargin = 10;
  static const double rowHeight = 44;
  static const double rowHeightDense = 34;
  static const double controlHeight = 40;
  static const double touchTarget = 44;
  static const double panelPadding = 20;
  static const double dashboardPanelPadding = 20;
  static const double formRowGap = 16;
  static const double labelGap = 6;
  static const double proseMaxWidth = 720;
}

/// Radii: xs chips/kbd · sm inputs/buttons · md cards · lg dialogs ·
/// xl floating content sheet.
abstract final class Radii {
  static const Radius xs = Radius.circular(6);
  static const Radius sm = Radius.circular(12);
  static const Radius md = Radius.circular(16);
  static const Radius lg = Radius.circular(22);
  static const Radius xl = Radius.circular(20);
  static const Radius full = Radius.circular(999);

  static const BorderRadius allXs = BorderRadius.all(xs);
  static const BorderRadius allSm = BorderRadius.all(sm);
  static const BorderRadius allMd = BorderRadius.all(md);
  static const BorderRadius allLg = BorderRadius.all(lg);
  static const BorderRadius allXl = BorderRadius.all(xl);
  static const BorderRadius allFull = BorderRadius.all(full);
}

/// Motion tokens (fast end; reduced motion collapses to zero).
abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 220);
  static const Duration exit = Duration(milliseconds: 140);

  /// Liquid Glass spring settle (slight overshoot).
  static const Duration spring = Duration(milliseconds: 420);
  static const Duration reveal = Duration(milliseconds: 520);
  static const Curve springCurve = Cubic(0.22, 1.36, 0.36, 1);
  static const Curve fluidCurve = Cubic(0.32, 0.72, 0, 1);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(0.22, 0.7, 0.2, 1);
  static const Curve inOut = Curves.easeInOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;
}

/// Flat in-plane (hairlines); shadow only for floating layers.
abstract final class Elevation {
  static const List<BoxShadow> sheet = [
    BoxShadow(color: Color(0x0F101814), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> popover = [
    BoxShadow(color: Color(0x24101814), blurRadius: 28, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x14101814), blurRadius: 6, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> dialog = [
    BoxShadow(color: Color(0x38101814), blurRadius: 64, offset: Offset(0, 24)),
    BoxShadow(color: Color(0x1A101814), blurRadius: 12, offset: Offset(0, 4)),
  ];
  // Back-compat aliases.
  static const List<BoxShadow> level1 = sheet;
  static const List<BoxShadow> level2 = popover;
  static const List<BoxShadow> level3 = dialog;
}

enum WindowClass { compact, medium, expanded, large }

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 840;
  static const double large = 1200;
  static const double xlarge = 1600;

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
  bool get isDesktop =>
      this == WindowClass.expanded || this == WindowClass.large;
  bool get usesRail => this == WindowClass.medium;
  bool get usesBottomNav => this == WindowClass.compact;

  double get gutter => switch (this) {
        WindowClass.compact => 16,
        WindowClass.medium => 20,
        WindowClass.expanded => 24,
        WindowClass.large => 32,
      };

  int get columns => switch (this) {
        WindowClass.compact => 1,
        WindowClass.medium => 2,
        WindowClass.expanded => 3,
        WindowClass.large => 4,
      };
}

