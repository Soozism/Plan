import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Liquid Glass material (Apple-style) in دفترِ شب identity.
///
/// Glass = backdrop blur + translucency + a specular edge that catches
/// light at the top and fades at the bottom + a soft inner glow.
/// Content behind glass must stay readable, so tint alpha is high
/// enough for WCAG text contrast on both themes, and blur is capped
/// for web performance. Reduced-motion / low-power contexts can set
/// [GlassSurface.blur] to 0 and the surface degrades to frosted tint.
abstract final class Glass {
  /// Backdrop blur sigma for panels / dock / dialogs.
  static const double blurPanel = 18;
  static const double blurDock = 24;
  static const double blurDialog = 28;

  /// Springy press feedback (scale) shared by glass controls.
  static const double pressScale = 0.965;
  static const double hoverScale = 1.015;
}

/// Specular edge: bright hairline at top, fading to a faint rim.
/// Drawn as a gradient border so the highlight follows the radius.
class _SpecularBorderPainter extends CustomPainter {
  _SpecularBorderPainter({
    required this.radius,
    required this.top,
    required this.bottom,
    required this.width,
  });

  final BorderRadius radius;
  final Color top;
  final Color bottom;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.resolve(TextDirection.ltr).toRRect(rect)
        .deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = ui.Gradient.linear(
        rect.topCenter,
        rect.bottomCenter,
        [top, bottom],
      );
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_SpecularBorderPainter old) =>
      old.radius != radius || old.top != top || old.bottom != bottom;
}

/// A translucent glass surface with backdrop blur and specular edge.
///
/// [tint] defaults to the theme surface; [alpha] controls how much of
/// the backdrop shows through (lower = more glass, less contrast).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Radii.allMd,
    this.tint,
    this.alpha,
    this.blur = Glass.blurPanel,
    this.shadow,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final Color? tint;
  final double? alpha;
  final double blur;
  final List<BoxShadow>? shadow;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = tint ?? c.surface;
    final a = alpha ?? (dark ? 0.62 : 0.72);
    final fill = base.withValues(alpha: a);
    // Specular highlight: white-ish in dark, paper-white in light.
    final specTop = (dark ? Colors.white : Colors.white)
        .withValues(alpha: dark ? 0.28 : 0.65);
    final specBottom = (dark ? Colors.white : c.borderStrong)
        .withValues(alpha: dark ? 0.06 : 0.35);

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
                Colors.white.withValues(alpha: dark ? 0.07 : 0.35), fill),
            fill,
          ],
        ),
      ),
      child: child,
    );

    if (blur > 0) {
      content = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: clipBehavior,
        // CustomPaint (not Stack) so tight/exact-height constraints
        // reach the child unchanged — panels allocated exact height
        // must give ListView/Expanded bodies bounded height.
        child: CustomPaint(
          foregroundPainter: _SpecularBorderPainter(
            radius: borderRadius,
            top: specTop,
            bottom: specBottom,
            width: 1,
          ),
          child: content,
        ),
      ),
    );
  }
}

/// Springy press/hover wrapper: glass controls compress slightly on
/// press and settle back with an overshoot curve (Liquid Glass motion).
class GlassPressable extends StatefulWidget {
  const GlassPressable({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<GlassPressable> createState() => _GlassPressableState();
}

class _GlassPressableState extends State<GlassPressable> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final scale = !widget.enabled || reduce
        ? 1.0
        : _pressed
            ? Glass.pressScale
            : _hovered
                ? Glass.hoverScale
                : 1.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: _pressed ? Motion.fast : Motion.spring,
          curve: _pressed ? Motion.standard : Motion.springCurve,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Fluid entrance: fade + rise + slight scale, spring-settled.
/// Stagger via [delay] for lists/grids.
class GlassReveal extends StatelessWidget {
  const GlassReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 14,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.reveal + delay,
      curve: Curves.linear,
      builder: (context, t, child) {
        final eased = Motion.springCurve.transform(
            ((t * (Motion.reveal + delay).inMilliseconds -
                        delay.inMilliseconds) /
                    Motion.reveal.inMilliseconds)
                .clamp(0.0, 1.0));
        return Opacity(
          opacity: eased.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - eased)),
            child: Transform.scale(
              scale: 0.985 + 0.015 * eased,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Ambient دفترِ شب backdrop: canvas with soft teal/saffron aurora
/// glows so glass surfaces have colour to refract. Static (no
/// animation) for performance; glows are large radial gradients.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.canvas),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.85, -0.9),
                    radius: 1.15,
                    colors: [
                      c.accent.withValues(alpha: dark ? 0.20 : 0.13),
                      c.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.95, 0.85),
                    radius: 1.05,
                    colors: [
                      c.thread.withValues(alpha: dark ? 0.13 : 0.10),
                      c.thread.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.65, -0.75),
                    radius: 0.9,
                    colors: [
                      c.jewelFor('#2456A6')
                          .withValues(alpha: dark ? 0.12 : 0.07),
                      c.jewelFor('#2456A6').withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
