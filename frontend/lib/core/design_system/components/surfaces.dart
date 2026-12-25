import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../typography.dart';

/// A content surface: one background step + optional hairline. Never nest panels
/// for decoration — a panel inside a panel is always a bug.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.panelPadding),
    this.title,
    this.actions,
    this.flush = false,
    this.threadColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? title;
  final List<Widget>? actions;

  /// When true the body is not padded (tables and lists that draw edge to edge).
  final bool flush;

  /// Optional jewel thread on the start edge (identity, not decoration).
  final Color? threadColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Exact-height allocation (Expanded panel): body gets the
          // remaining bounded height. Loose/unbounded: shrink-wrap.
          final fillHeight = constraints.hasBoundedHeight &&
              constraints.minHeight >= constraints.maxHeight;
          final body =
              Padding(padding: flush ? EdgeInsets.zero : padding, child: child);
          final column = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      Space.lg, Space.md, Space.sm, Space.sm),
                  child: Row(
                    children: [
                      Container(
                          width: 3,
                          height: 18,
                          decoration: BoxDecoration(
                              color: threadColor ?? c.accent,
                              borderRadius: Radii.allFull)),
                      const SizedBox(width: Space.sm),
                      Expanded(
                          child: Semantics(
                              header: true,
                              child: Text(title!, style: t.heading))),
                      if (actions != null) ...actions!,
                    ],
                  ),
                ),
              if (title != null && flush) Divider(height: 1, color: c.divider),
              if (fillHeight) Expanded(child: body) else body,
            ],
          );
          if (threadColor == null) return column;
          return Stack(
            fit: fillHeight ? StackFit.expand : StackFit.loose,
            children: [
              column,
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: Container(width: 3, color: threadColor),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum BadgeTone { neutral, accent, success, warning, error, info }

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.dot = false,
    this.icon,
  });

  final String label;
  final BadgeTone tone;
  final bool dot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final (fg, bg) = switch (tone) {
      BadgeTone.neutral => (c.textSecondary, c.surfaceSunken),
      BadgeTone.accent => (c.accentText, c.accentSubtle),
      BadgeTone.success => (c.success, c.successSubtle),
      BadgeTone.warning => (c.warning, c.warningSubtle),
      BadgeTone.error => (c.error, c.errorSubtle),
      BadgeTone.info => (c.info, c.infoSubtle),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.allXs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 4)
          ],
          Text(label,
              style: t.label.copyWith(color: fg, fontSize: 11, height: 1.4)),
        ],
      ),
    );
  }
}

/// Initials avatar with a deterministic hue derived from the identifier.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.id, this.size = 32});

  final String name;
  final String? id;
  final double size;

  static const _hues = [158, 205, 30, 265, 5, 100, 18, 215];

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final seed = (id ?? name).codeUnits.fold<int>(0, (a, b) => a + b);
    final hue = _hues[seed % _hues.length].toDouble();
    final bg = HSLColor.fromAHSL(1, hue, 0.28, 0.86).toColor();
    final fg = HSLColor.fromAHSL(1, hue, 0.42, 0.24).toColor();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? HSLColor.fromAHSL(1, hue, 0.25, 0.24).toColor()
            : bg,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        _initials,
        style: context.type.label.copyWith(
          color: Theme.of(context).brightness == Brightness.dark
              ? HSLColor.fromAHSL(1, hue, 0.5, 0.82).toColor()
              : fg,
          fontSize: size * 0.36,
          height: 1,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Page header used by every module: title, optional subtitle, primary actions.
class PageHeader extends StatelessWidget {
  const PageHeader(
      {super.key,
      required this.title,
      this.subtitle,
      this.actions,
      this.leading,
      this.eyebrow});

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final c = context.colors;
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 560;
      final titleBlock = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Space.sm)],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Text(eyebrow!.toUpperCase(), style: t.label.copyWith(color: c.accentText)),
                  const SizedBox(height: Space.xs),
                ],
                Semantics(
                  header: true,
                  child: Text(title,
                      style: t.pageTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!,
                        style: t.bodySecondary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        ],
      );

      if (actions == null || actions!.isEmpty) return titleBlock;
      if (compact) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            titleBlock,
            const SizedBox(height: Space.md),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: actions!),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: Space.lg),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: actions!),
        ],
      );
    });
  }
}

/// Small inline message strip for notices inside a surface.
class AppNotice extends StatelessWidget {
  const AppNotice(
      {super.key,
      required this.message,
      this.tone = BadgeTone.info,
      this.action});

  final String message;
  final BadgeTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final (fg, bg) = switch (tone) {
      BadgeTone.error => (c.error, c.errorSubtle),
      BadgeTone.warning => (c.warning, c.warningSubtle),
      BadgeTone.success => (c.success, c.successSubtle),
      _ => (c.info, c.infoSubtle),
    };
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      decoration: BoxDecoration(
          color: bg,
          borderRadius: Radii.allMd,
          border: Border.all(color: fg.withValues(alpha: 0.22))),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: fg),
          const SizedBox(width: Space.sm),
          Expanded(
              child: Text(message,
                  style: t.bodySecondary.copyWith(color: c.textPrimary))),
          if (action != null) ...[const SizedBox(width: Space.sm), action!],
        ],
      ),
    );
  }
}
