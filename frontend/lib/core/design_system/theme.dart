import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

abstract final class AppTheme {
  static ThemeData build({
    required Brightness brightness,
    required bool persian,
    TargetPlatform? platform,
  }) {
    final isDark = brightness == Brightness.dark;
    final colors = isDark ? AppColors.dark : AppColors.light;
    final type = AppTypeScale.build(
      primary: colors.textPrimary,
      secondary: colors.textSecondary,
      tertiary: colors.textTertiary,
      persian: persian,
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.accent,
      onPrimary: isDark ? const Color(0xFF0C1512) : Colors.white,
      primaryContainer: colors.accentSubtle,
      onPrimaryContainer: colors.accentText,
      secondary: colors.info,
      onSecondary: isDark ? const Color(0xFF0B1015) : Colors.white,
      secondaryContainer: colors.infoSubtle,
      onSecondaryContainer: colors.info,
      tertiary: colors.warning,
      onTertiary: isDark ? const Color(0xFF17120A) : Colors.white,
      error: colors.error,
      onError: isDark ? const Color(0xFF1A0B0A) : Colors.white,
      errorContainer: colors.errorSubtle,
      onErrorContainer: colors.error,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceSunken,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.border,
      outlineVariant: colors.divider,
      shadow: const Color(0xFF10121A),
      scrim: colors.overlay,
      inverseSurface: colors.textPrimary,
      onInverseSurface: colors.surface,
      inversePrimary: colors.accentText,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      platform: platform,
      visualDensity:
          platform == TargetPlatform.android || platform == TargetPlatform.iOS
              ? VisualDensity.standard
              : VisualDensity.compact,
      scaffoldBackgroundColor: colors.canvas,
      canvasColor: colors.surface,
      dividerColor: colors.divider,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: colors.surfaceSunken,
      focusColor: colors.accentSubtle,
      extensions: [colors, type],
    );

    return base.copyWith(
      textTheme: type.toTextTheme(),
      primaryTextTheme: type.toTextTheme(),
      iconTheme: IconThemeData(color: colors.textSecondary, size: 18),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: Radii.allSm,
          border: Border.all(color: colors.border),
          boxShadow: Elevation.level1,
        ),
        textStyle: type.caption.copyWith(color: colors.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        waitDuration: const Duration(milliseconds: 400),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        hintStyle: type.body.copyWith(color: colors.textTertiary),
        labelStyle: type.label,
        helperStyle: type.caption,
        errorStyle: type.caption.copyWith(color: colors.error),
        border: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.divider),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Convenience for tests and previews.
  static ThemeData light({bool persian = false}) =>
      build(brightness: Brightness.light, persian: persian);

  static ThemeData dark({bool persian = false}) =>
      build(brightness: Brightness.dark, persian: persian);

  /// Reduces every animation to zero when the platform asks for reduced motion.
  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration duration(BuildContext context, Duration d) =>
      reduceMotion(context) ? Duration.zero : d;
}
