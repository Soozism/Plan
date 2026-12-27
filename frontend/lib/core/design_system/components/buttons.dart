import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'glass.dart';
import '../typography.dart';

enum AppButtonVariant { primary, secondary, ghost, danger, link }

/// The only button component in the app. Visuals come from tokens only.
/// Built on Material button primitives so focus, keyboard and semantics work.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expand;
  final String? tooltip;
  final bool autofocus;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;

    // Dark accent/error are light tints: white text fails WCAG AA.
    final onFilled = c.onAccent;
    final fg = switch (variant) {
      AppButtonVariant.primary => onFilled,
      AppButtonVariant.secondary => c.textPrimary,
      AppButtonVariant.ghost => c.textPrimary,
      AppButtonVariant.danger => onFilled,
      AppButtonVariant.link => c.accentText,
    };
    final bg = switch (variant) {
      AppButtonVariant.primary => c.accent,
      AppButtonVariant.secondary => c.surface.withValues(alpha: 0.66),
      AppButtonVariant.ghost => Colors.transparent,
      AppButtonVariant.danger => c.error,
      AppButtonVariant.link => Colors.transparent,
    };

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, Space.controlHeight)),
      fixedSize: expand
          ? const WidgetStatePropertyAll(Size.fromHeight(Space.controlHeight))
          : null,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
            horizontal: variant == AppButtonVariant.link ? 0 : 14),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: Radii.allFull)),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (!_enabled) {
          return variant == AppButtonVariant.primary ||
                  variant == AppButtonVariant.danger
              ? bg.withValues(alpha: 0.4)
              : Colors.transparent;
        }
        if (states.contains(WidgetState.pressed)) {
          return variant == AppButtonVariant.primary
              ? c.accentHover
              : variant == AppButtonVariant.secondary ||
                      variant == AppButtonVariant.ghost
                  ? c.surfaceHover.withValues(alpha: 0.85)
                  : bg;
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return variant == AppButtonVariant.primary
              ? c.accentHover
              : variant == AppButtonVariant.secondary ||
                      variant == AppButtonVariant.ghost
                  ? c.surfaceHover.withValues(alpha: 0.85)
                  : bg;
        }
        return bg;
      }),
      foregroundColor: WidgetStatePropertyAll(_enabled ? fg : c.textTertiary),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: c.focusRing, width: 2);
        }
        return variant == AppButtonVariant.secondary
            ? BorderSide(color: _enabled ? c.borderStrong : c.border)
            : BorderSide.none;
      }),
      textStyle: WidgetStatePropertyAll(
        variant == AppButtonVariant.link
            ? t.bodySecondary.copyWith(fontWeight: FontWeight.w600, color: _enabled ? fg : c.textTertiary)
            : t.bodySecondary.copyWith(fontWeight: FontWeight.w600, color: _enabled ? fg : c.textTertiary),
      ),
      iconSize: const WidgetStatePropertyAll(16),
      elevation: const WidgetStatePropertyAll(0),
    );

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
                strokeWidth: 1.6, color: foregroundOf(context)),
          )
        else if (icon != null)
          Icon(icon, size: 16),
        if (loading || icon != null) const SizedBox(width: Space.sm),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        if (trailingIcon != null && !loading) ...[
          const SizedBox(width: Space.xs),
          Icon(trailingIcon, size: 16),
        ],
      ],
    );

    final button = switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.danger ||
      AppButtonVariant.link =>
        FilledButton(
            style: style,
            onPressed: _enabled ? onPressed : null,
            autofocus: autofocus,
            child: child),
      AppButtonVariant.secondary => OutlinedButton(
          style: style,
          onPressed: _enabled ? onPressed : null,
          autofocus: autofocus,
          child: child),
      AppButtonVariant.ghost => TextButton(
          style: style,
          onPressed: _enabled ? onPressed : null,
          autofocus: autofocus,
          child: child),
    };

    final pressable = GlassPressable(enabled: _enabled, child: button);
    if (tooltip == null) return pressable;
    return Tooltip(message: tooltip!, child: pressable);
  }

  Color foregroundOf(BuildContext context) {
    final c = context.colors;
    return switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.danger =>
        c.onAccent,
      AppButtonVariant.secondary || AppButtonVariant.ghost => c.textPrimary,
      AppButtonVariant.link => c.accentText,
    };
  }
}

/// Square icon-only action. Always requires a semantic label.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.selected = false,
    this.danger = false,
    this.size = Space.controlHeight,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;
  final bool danger;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;
    final fg = !enabled
        ? c.textTertiary
        : danger
            ? c.error
            : selected
                ? c.accentText
                : c.textSecondary;
    return Tooltip(
      message: tooltip,
      child: GlassPressable(
        enabled: enabled,
        child: IconButton(
        tooltip: null,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        style: ButtonStyle(
          fixedSize: WidgetStatePropertyAll(Size.square(size)),
          minimumSize: WidgetStatePropertyAll(Size.square(size)),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          shape: const WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: Radii.allFull)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (selected) return c.accentSubtle;
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return c.surfaceHover;
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStatePropertyAll(fg),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStateProperty.resolveWith<BorderSide?>((states) =>
              states.contains(WidgetState.focused)
                  ? BorderSide(color: c.focusRing, width: 2)
                  : BorderSide.none),
          elevation: const WidgetStatePropertyAll(0),
        ),
        ),
      ),
    );
  }
}
