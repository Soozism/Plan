import 'package:material_ui/material_ui.dart';

abstract final class AppFonts {
  static const String latin = 'Inter';
  static const String persian = 'Vazirmatn';
  static const String mono = 'JetBrainsMono';
}

/// Typographic scale from DESIGN_SYSTEM.md §3.
@immutable
class AppTypeScale extends ThemeExtension<AppTypeScale> {
  const AppTypeScale({
    required this.display,
    required this.pageTitle,
    required this.sectionTitle,
    required this.heading,
    required this.body,
    required this.bodySecondary,
    required this.caption,
    required this.label,
    required this.numericLarge,
    required this.numeric,
    required this.mono,
  });

  final TextStyle display;
  final TextStyle pageTitle;
  final TextStyle sectionTitle;
  final TextStyle heading;
  final TextStyle body;
  final TextStyle bodySecondary;
  final TextStyle caption;
  final TextStyle label;
  final TextStyle numericLarge;
  final TextStyle numeric;
  final TextStyle mono;

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  factory AppTypeScale.build({
    required Color primary,
    required Color secondary,
    required Color tertiary,
    required bool persian,
  }) {
    final family = persian ? AppFonts.persian : AppFonts.latin;
    final height = persian ? 1.12 : 1.0;

    TextStyle s(double size, double lineHeight, FontWeight weight,
            {Color? color,
            double letterSpacing = 0,
            List<FontFeature>? features}) =>
        TextStyle(
          fontFamily: family,
          fontFamilyFallback: persian ? const [AppFonts.latin] : const [AppFonts.persian],
          fontSize: size,
          height: (lineHeight / size) * height,
          fontWeight: weight,
          color: color ?? primary,
          letterSpacing: letterSpacing,
          fontFeatures: features,
        );

    // Daftar-e Shab scale: display 40 · h1 28 · h2 20 · h3 16 ·
    // body 15fa/14.5en · ui 14fa/13.5en · caption 12 · overline 12.
    // Letter-spacing is always 0 for Persian (tracking breaks joining).
    final ls = persian ? 0.0 : -0.02;
    return AppTypeScale(
      display: s(40, persian ? 46 : 46, FontWeight.w700,
          letterSpacing: persian ? 0 : -0.8),
      pageTitle: s(28, persian ? 34 : 34, FontWeight.w700,
          letterSpacing: ls * 28),
      sectionTitle: s(20, persian ? 27 : 26, FontWeight.w700),
      heading: s(16, persian ? 23 : 22, FontWeight.w600),
      body: s(persian ? 15 : 14.5, persian ? 23 : 22, FontWeight.w400),
      bodySecondary:
          s(persian ? 14 : 13.5, persian ? 20 : 19, FontWeight.w500,
              color: secondary),
      caption: s(12, persian ? 16 : 16, FontWeight.w500, color: tertiary),
      label: s(12, persian ? 16 : 14, FontWeight.w700,
          color: tertiary, letterSpacing: persian ? 0 : 0.96),
      numericLarge: s(34, 40, FontWeight.w700,
          features: _tabular, letterSpacing: persian ? 0 : -0.68),
      numeric: s(14, 20, FontWeight.w600, features: _tabular),
      mono: TextStyle(
        fontFamily: AppFonts.mono,
        fontFamilyFallback: const [AppFonts.latin],
        fontSize: 13,
        height: 1.55,
        color: primary,
      ),
    );
  }

  @override
  AppTypeScale copyWith({
    TextStyle? display,
    TextStyle? pageTitle,
    TextStyle? sectionTitle,
    TextStyle? heading,
    TextStyle? body,
    TextStyle? bodySecondary,
    TextStyle? caption,
    TextStyle? label,
    TextStyle? numericLarge,
    TextStyle? numeric,
    TextStyle? mono,
  }) {
    return AppTypeScale(
      display: display ?? this.display,
      pageTitle: pageTitle ?? this.pageTitle,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      heading: heading ?? this.heading,
      body: body ?? this.body,
      bodySecondary: bodySecondary ?? this.bodySecondary,
      caption: caption ?? this.caption,
      label: label ?? this.label,
      numericLarge: numericLarge ?? this.numericLarge,
      numeric: numeric ?? this.numeric,
      mono: mono ?? this.mono,
    );
  }

  @override
  AppTypeScale lerp(covariant AppTypeScale? other, double t) {
    if (other == null) return this;
    return AppTypeScale(
      display: TextStyle.lerp(display, other.display, t)!,
      pageTitle: TextStyle.lerp(pageTitle, other.pageTitle, t)!,
      sectionTitle: TextStyle.lerp(sectionTitle, other.sectionTitle, t)!,
      heading: TextStyle.lerp(heading, other.heading, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodySecondary: TextStyle.lerp(bodySecondary, other.bodySecondary, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      numericLarge: TextStyle.lerp(numericLarge, other.numericLarge, t)!,
      numeric: TextStyle.lerp(numeric, other.numeric, t)!,
      mono: TextStyle.lerp(mono, other.mono, t)!,
    );
  }

  /// Maps the scale onto a Material [TextTheme] so inherited text styles agree.
  TextTheme toTextTheme() => TextTheme(
        displayLarge: display,
        displayMedium: display,
        headlineLarge: pageTitle,
        headlineMedium: pageTitle,
        headlineSmall: sectionTitle,
        titleLarge: sectionTitle,
        titleMedium: heading,
        titleSmall: heading,
        bodyLarge: body,
        bodyMedium: body,
        bodySmall: bodySecondary,
        labelLarge: label,
        labelMedium: label,
        labelSmall: caption,
      );
}

extension AppTypeX on BuildContext {
  AppTypeScale get type => Theme.of(this).extension<AppTypeScale>()!;
}
