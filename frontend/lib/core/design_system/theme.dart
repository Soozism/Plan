import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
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
      onPrimary: colors.onAccent,
      primaryContainer: colors.accentSubtle,
      onPrimaryContainer: colors.accentText,
      secondary: colors.thread,
      onSecondary: isDark ? const Color(0xFF0B1015) : Colors.white,
      secondaryContainer: colors.infoSubtle,
      onSecondaryContainer: colors.info,
      tertiary: colors.warning,
      onTertiary: isDark ? const Color(0xFF17120A) : Colors.white,
      error: colors.error,
      onError: isDark ? const Color(0xFF1A0B0A) : Colors.white,
      errorContainer: colors.errorSubtle,
      onErrorContainer: colors.error,
      surface: colors.sheet,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surface,
      surfaceContainer: colors.surface,
      surfaceContainerLow: colors.sheet,
      surfaceContainerHigh: colors.surfaceRaised,
      surfaceBright: colors.surfaceRaised,
      surfaceDim: colors.canvas,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.borderStrong,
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
      canvasColor: colors.sheet,
      dividerColor: colors.divider,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: colors.surfaceHover,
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
        filled: true,
        fillColor: colors.surface.withValues(alpha: isDark ? 0.55 : 0.66),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        constraints: const BoxConstraints(minHeight: Space.controlHeight),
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
          borderSide: BorderSide(color: colors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: Radii.allSm,
          borderSide: BorderSide(color: colors.divider),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceRaised.withValues(alpha: 0.82),
        contentTextStyle: type.body.copyWith(color: colors.textPrimary),
        actionTextColor: colors.accentText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: Radii.allMd, side: BorderSide(color: colors.border)),
        elevation: 8,
        insetPadding: const EdgeInsets.all(Space.lg),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface.withValues(alpha: 0.6),
        selectedColor: colors.accentSubtle,
        disabledColor: colors.surfaceSunken,
        side: BorderSide(color: colors.border),
        labelStyle: type.bodySecondary.copyWith(color: colors.textPrimary),
        secondaryLabelStyle:
            type.bodySecondary.copyWith(color: colors.accentText),
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
        shape: const RoundedRectangleBorder(borderRadius: Radii.allFull),
        showCheckmark: false,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.textPrimary,
        unselectedLabelColor: colors.textSecondary,
        indicatorColor: colors.accent,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: type.bodySecondary.copyWith(color: colors.textPrimary, fontWeight: FontWeight.w700),
        unselectedLabelStyle: type.bodySecondary,
        dividerColor: colors.divider,
        overlayColor: WidgetStatePropertyAll(colors.surfaceHover),
        indicator: UnderlineTabIndicator(borderSide: BorderSide(color: colors.accent, width: 2.5), borderRadius: Radii.allFull),
      ),
      listTileTheme: ListTileThemeData(
        minTileHeight: Space.touchTarget,
        iconColor: colors.textSecondary,
        textColor: colors.textPrimary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: Space.md, vertical: 2),
        shape: const RoundedRectangleBorder(borderRadius: Radii.allMd),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceRaised.withValues(alpha: 0.88),
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: RoundedRectangleBorder(borderRadius: Radii.allLg, side: BorderSide(color: colors.border)),
        titleTextStyle: type.heading,
        contentTextStyle: type.bodySecondary,
      ),
      cardTheme: CardThemeData(
        color: colors.surface.withValues(alpha: 0.72),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: Radii.allMd, side: BorderSide(color: colors.border)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceRaised.withValues(alpha: 0.88),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radii.lg)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surfaceRaised.withValues(alpha: 0.9),
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
            borderRadius: Radii.allMd, side: BorderSide(color: colors.border)),
        textStyle: type.body,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected) ? colors.accent : null),
        checkColor: WidgetStatePropertyAll(colors.onAccent),
        side: BorderSide(color: colors.borderStrong, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: Radii.allXs),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((st) =>
            st.contains(WidgetState.selected) ? colors.onAccent : colors.textTertiary),
        trackColor: WidgetStateProperty.resolveWith((st) =>
            st.contains(WidgetState.selected) ? colors.accent : colors.border),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.accent,
        linearTrackColor: colors.border,
        circularTrackColor: colors.border,
      ),
      dividerTheme: DividerThemeData(color: colors.divider, thickness: 1, space: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((st) =>
              st.contains(WidgetState.selected) ? colors.surfaceSelected : colors.surface),
          foregroundColor: WidgetStateProperty.resolveWith((st) =>
              st.contains(WidgetState.selected) ? colors.textPrimary : colors.textSecondary),
          side: WidgetStatePropertyAll(BorderSide(color: colors.border)),
          shape: const WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: Radii.allSm)),
          textStyle: WidgetStatePropertyAll(type.bodySecondary),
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
