import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Daftar-e Shab signature geometry, drawn — never raster, never emoji:
/// the girih 8-point star (app mark / watermark / empty states),
/// the saffron thread, jewel threads, progress ring, sparkline.

/// Eight-point girih star outline (two rotated squares + inner octagon).
class GirihStar extends StatelessWidget {
  const GirihStar({super.key, required this.size, this.color, this.stroke = 1.5});
  final double size;
  final Color? color;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.accent;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GirihPainter(c, stroke)),
    );
  }
}

class _GirihPainter extends CustomPainter {
  _GirihPainter(this.color, this.stroke);
  final Color color;
  final double stroke;

  Path _star(Offset center, double rOuter, double rInner, double rot) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? rOuter : rInner;
      final a = rot + i * math.pi / 8;
      final p = center + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_star(center, r, r * 0.62, -math.pi / 2), paint);
    canvas.drawPath(_star(center, r * 0.58, r * 0.36, -math.pi / 2 + math.pi / 8), paint);
    canvas.drawCircle(center, r * 0.12, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_GirihPainter old) => old.color != color || old.stroke != stroke;
}

/// The app mark: girih star in a deep-teal tile (saffron centre dot).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 30});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: GirihStar(size: size * 0.68, color: c.onAccent, stroke: 1.4),
    );
  }
}

/// 3px jewel thread on the start edge of a card (mirrors in RTL).
class JewelThread extends StatelessWidget {
  const JewelThread({super.key, required this.color, this.width = 3});
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: Radii.allFull,
      ),
    );
  }
}

/// Small jewel dot (area/project identity).
class JewelDot extends StatelessWidget {
  const JewelDot({super.key, required this.color, this.size = 8});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// Progress ring: teal arc, saffron dot at the now/head position.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.fraction,
    this.size = 72,
    this.stroke = 6,
    this.child,
    this.semanticsLabel,
  });
  final double fraction;
  final double size;
  final double stroke;
  final Widget? child;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ring = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              fraction: fraction.clamp(0, 1),
              track: c.border,
              arc: c.accent,
              head: c.threadBright,
              stroke: stroke,
            ),
          ),
          if (child != null) child!,
        ],
      ),
    );
    return semanticsLabel == null
        ? ring
        : Semantics(label: semanticsLabel, child: ExcludeSemantics(child: ring));
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.track, required this.arc, required this.head, required this.stroke});
  final double fraction;
  final Color track, arc, head;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    if (fraction > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction, false, base..color = arc);
      final a = -math.pi / 2 + math.pi * 2 * fraction;
      final p = center + Offset(math.cos(a) * radius, math.sin(a) * radius);
      canvas.drawCircle(p, stroke * 0.62, Paint()..color = head);
      canvas.drawCircle(p, stroke * 0.62,
          Paint()..color = Colors.white.withValues(alpha: 0.0));
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.arc != arc || old.track != track;
}

/// Tiny activity sparkline (area cards, analytics).
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color, this.height = 28});
  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SparkPainter(values, color, context.colors.border)),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.grid);
  final List<double> values;
  final Color color, grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : maxV - minV;
    Offset point(int i) => Offset(
          size.width * i / (values.length - 1),
          size.height - 3 - (size.height - 6) * (values[i] - minV) / span,
        );
    final line = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(point(i).dx, point(i).dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(point(values.length - 1), 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values || old.color != color;
}

/// Thin progress/capacity bar: teal fill on hairline track.
class ThreadProgressBar extends StatelessWidget {
  const ThreadProgressBar({super.key, required this.fraction, this.color, this.height = 4});
  final double fraction;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: Radii.allFull,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: c.border.withValues(alpha: 0.7))),
            FractionallySizedBox(
              widthFactor: fraction.clamp(0, 1),
              alignment: rtl ? Alignment.centerRight : Alignment.centerLeft,
              child: ColoredBox(color: color ?? c.accent),
            ),
          ],
        ),
      ),
    );
  }
}
