/// Phase-4 visual widgets: Canvas board with pan/zoom, draggable live
/// entity cards and labeled custom-painted edges (24), estimate bias
/// + pad banner (33), habit shrink card (45), Sankey + treemap
/// custom paint (54), correlation cards + Jalali year heatmap (66),
/// weekly adherence trend (67). Pure data-in/callback-out (except
/// the pad banner) so widget tests drive them at 1600×900.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../data/phase4_repository.dart';
import '../domain/phase4.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

String _num(num value, String locale) {
  final raw = value is int || value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);
  return isFaLocale(locale) ? toFaDigits(raw) : raw;
}

String _percent(double ratio, String locale) =>
    '${_num((ratio * 100).round(), locale)}${isFaLocale(locale) ? '٪' : '%'}';

Color entityColor(BuildContext context, String type) {
  final c = context.colors;
  return switch (type) {
    'project' => const Color(0xFF2456A6),
    'goal' => const Color(0xFFB45309),
    'habit' => const Color(0xFF177245),
    'contact' => const Color(0xFF6D4A7A),
    'note' => const Color(0xFF6D4A7A),
    'event' => const Color(0xFF0E7C86),
    'area' => const Color(0xFFB45309),
    _ => c.accent,
  };
}

// ---------------------------------------------------------------------------
// 24 · Canvas board
// ---------------------------------------------------------------------------

/// Spatial board: drag empty space to pan, wheel/pinch/buttons to
/// zoom, drag a card to move it (position reported on drag end).
class CanvasBoardView extends StatefulWidget {
  const CanvasBoardView({
    super.key,
    required this.board,
    this.onCardMoved,
    this.onCardTap,
    this.onCardRemove,
    this.initialOffset = const Offset(24, 24),
    this.initialScale = 1,
  });

  final CanvasBoard board;
  final void Function(BoardCard card, double x, double y)? onCardMoved;
  final ValueChanged<BoardCard>? onCardTap;
  final ValueChanged<BoardCard>? onCardRemove;
  final Offset initialOffset;
  final double initialScale;

  @override
  State<CanvasBoardView> createState() => _CanvasBoardViewState();
}

class _CanvasBoardViewState extends State<CanvasBoardView> {
  late Offset _offset;
  late double _scale;
  final Map<String, Offset> _dragging = {};
  double _scaleStart = 1;

  @override
  void initState() {
    super.initState();
    _offset = widget.initialOffset;
    _scale = widget.initialScale;
  }

  Offset _pos(BoardCard card) => _dragging[card.id] ?? Offset(card.x, card.y);

  Offset _toScreen(Offset board) => _offset + board * _scale;

  void _zoom(double factor) =>
      setState(() => _scale = (_scale * factor).clamp(0.3, 2.5).toDouble());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final cards = widget.board.cards;
    return ClipRRect(
      borderRadius: Radii.allMd,
      child: Listener(
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            _zoom(event.scrollDelta.dy < 0 ? 1.1 : 0.9);
          }
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('canvas-background'),
                behavior: HitTestBehavior.opaque,
                onScaleStart: (_) => _scaleStart = _scale,
                onScaleUpdate: (details) => setState(() {
                  _offset += details.focalPointDelta;
                  if (details.scale != 1) {
                    _scale = (_scaleStart * details.scale)
                        .clamp(0.3, 2.5)
                        .toDouble();
                  }
                }),
                child: CustomPaint(
                  painter: _CanvasGridPainter(
                    offset: _offset,
                    scale: _scale,
                    dotColor: c.border,
                    background: c.surfaceSunken,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BoardEdgePainter(
                    board: widget.board,
                    positions: {for (final card in cards) card.id: _pos(card)},
                    offset: _offset,
                    scale: _scale,
                    color: c.textSecondary,
                    labelBackground: c.surface,
                    labelColor: c.textPrimary,
                    convertedColor: c.accent,
                  ),
                ),
              ),
            ),
            for (final card in cards)
              Positioned(
                left: _toScreen(_pos(card)).dx,
                top: _toScreen(_pos(card)).dy,
                width: card.width * _scale,
                height: card.height * _scale,
                child: _CanvasCard(
                  key: ValueKey('canvas-card-${card.id}'),
                  card: card,
                  scale: _scale,
                  onTap: widget.onCardTap == null
                      ? null
                      : () => widget.onCardTap!(card),
                  onRemove: widget.onCardRemove == null
                      ? null
                      : () => widget.onCardRemove!(card),
                  onDragUpdate: (delta) => setState(() {
                    _dragging[card.id] = _pos(card) + delta / _scale;
                  }),
                  onDragEnd: () {
                    final pos = _pos(card);
                    setState(() => _dragging.remove(card.id));
                    widget.onCardMoved?.call(card, pos.dx, pos.dy);
                  },
                ),
              ),
            PositionedDirectional(
              top: Space.sm,
              end: Space.sm,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconButton(
                    icon: Icons.remove_rounded,
                    tooltip: l10n.p4ZoomOut,
                    onPressed: () => _zoom(0.85),
                  ),
                  Text(_percent(_scale, _locale(context)),
                      style: context.type.caption),
                  AppIconButton(
                    icon: Icons.add_rounded,
                    tooltip: l10n.p4ZoomIn,
                    onPressed: () => _zoom(1.18),
                  ),
                  AppIconButton(
                    icon: Icons.center_focus_strong_outlined,
                    tooltip: l10n.p4ZoomReset,
                    onPressed: () => setState(() {
                      _offset = widget.initialOffset;
                      _scale = widget.initialScale;
                    }),
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              bottom: Space.sm,
              start: Space.sm,
              child: Text(l10n.p4PanHint, style: context.type.caption),
            ),
          ],
        ),
      ),
    );
  }
}

class _CanvasCard extends StatelessWidget {
  const _CanvasCard({
    super.key,
    required this.card,
    required this.scale,
    required this.onDragUpdate,
    required this.onDragEnd,
    this.onTap,
    this.onRemove,
  });

  final BoardCard card;
  final double scale;
  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final color = entityColor(context, card.entityType);
    return GestureDetector(
      onPanUpdate: (details) => onDragUpdate(details.delta),
      onPanEnd: (_) => onDragEnd(),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(Space.sm * scale.clamp(0.7, 1.2)),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: Radii.allMd,
          border: Border.all(color: c.borderStrong),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Text(
                    card.entityType,
                    style: t.caption.copyWith(color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppBadge(label: l10n.p4LiveCard, tone: BadgeTone.success),
                if (onRemove != null)
                  InkWell(
                    onTap: onRemove,
                    child: Icon(Icons.close_rounded,
                        size: 14, color: c.textTertiary),
                  ),
              ],
            ),
            const SizedBox(height: Space.xxs),
            Expanded(
              child: Text(
                card.title,
                style: t.heading,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (card.subtitle.isNotEmpty || card.status.isNotEmpty)
              Text(
                [card.status, card.subtitle]
                    .where((e) => e.isNotEmpty)
                    .join(' · '),
                style: t.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (card.progress != null) ...[
              const SizedBox(height: Space.xxs),
              ClipRRect(
                borderRadius: Radii.allFull,
                child: LinearProgressIndicator(
                  value: card.progress,
                  minHeight: 5,
                  backgroundColor: c.surfaceSunken,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CanvasGridPainter extends CustomPainter {
  const _CanvasGridPainter({
    required this.offset,
    required this.scale,
    required this.dotColor,
    required this.background,
  });
  final Offset offset;
  final double scale;
  final Color dotColor;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final step = 28 * scale;
    if (step < 8) return;
    final paint = Paint()..color = dotColor;
    final startX = offset.dx % step;
    final startY = offset.dy % step;
    for (var x = startX; x < size.width; x += step) {
      for (var y = startY; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CanvasGridPainter old) =>
      old.offset != offset || old.scale != scale;
}

/// Labeled bezier edges with arrowheads; converted edges (real typed
/// links) draw in accent.
class _BoardEdgePainter extends CustomPainter {
  const _BoardEdgePainter({
    required this.board,
    required this.positions,
    required this.offset,
    required this.scale,
    required this.color,
    required this.labelBackground,
    required this.labelColor,
    required this.convertedColor,
  });

  final CanvasBoard board;
  final Map<String, Offset> positions;
  final Offset offset;
  final double scale;
  final Color color;
  final Color labelBackground;
  final Color labelColor;
  final Color convertedColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (final edge in board.edges) {
      final from = board.cardById(edge.fromCardId);
      final to = board.cardById(edge.toCardId);
      if (from == null || to == null) continue;
      final fromPos = positions[from.id] ?? Offset(from.x, from.y);
      final toPos = positions[to.id] ?? Offset(to.x, to.y);
      final start = offset +
          Offset(fromPos.dx + from.width, fromPos.dy + from.height / 2) * scale;
      final end = offset + Offset(toPos.dx, toPos.dy + to.height / 2) * scale;
      final edgeColor = edge.converted ? convertedColor : color;
      final paint = Paint()
        ..color = edgeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = edge.converted ? 2.2 : 1.6;
      final bend = math.max(40.0, (end.dx - start.dx).abs() / 2);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
            start.dx + bend, start.dy, end.dx - bend, end.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);
      // Arrowhead at the target end.
      const arrow = 9.0;
      final arrowPath = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(end.dx - arrow, end.dy - arrow * 0.55)
        ..lineTo(end.dx - arrow, end.dy + arrow * 0.55)
        ..close();
      canvas.drawPath(arrowPath, Paint()..color = edgeColor);
      // Label pill at the curve midpoint.
      if (edge.label.isNotEmpty) {
        final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final text = TextPainter(
          text: TextSpan(
            text: edge.label,
            style: TextStyle(color: labelColor, fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final rect = Rect.fromCenter(
          center: mid,
          width: text.width + 12,
          height: text.height + 6,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          Paint()..color = labelBackground,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          Paint()
            ..color = edgeColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
        text.paint(canvas, mid - Offset(text.width / 2, text.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_BoardEdgePainter old) =>
      old.board != board || old.offset != offset || old.scale != scale;
}

// ---------------------------------------------------------------------------
// 33 · Estimate bias view + pad banner
// ---------------------------------------------------------------------------

class EstimateBiasView extends StatelessWidget {
  const EstimateBiasView({super.key, required this.bias});
  final EstimateBias bias;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = _locale(context);
    final overall = bias.overall;
    if (overall == null || overall.samples == 0) {
      return Text(l10n.p4BiasEmpty, style: t.bodySecondary);
    }
    final drift = overall.biasPercent;
    final verdict = drift.abs() < 5
        ? l10n.p4BiasAccurate
        : drift > 0
            ? l10n.p4BiasUnder
            : l10n.p4BiasOver;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.lg,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.p4BiasOverall, style: t.caption),
                Text(
                  '${drift >= 0 ? '+' : ''}${_num(drift.round(), locale)}'
                  '${isFaLocale(locale) ? '٪' : '%'}',
                  style: t.numericLarge,
                ),
                Text(verdict, style: t.bodySecondary),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.p4BiasPad, style: t.caption),
                Text('×${_num(overall.padFactor, locale)}',
                    style: t.numericLarge),
                Text(
                  l10n.p4BiasSamples(formatAppCount(overall.samples, locale)),
                  style: t.bodySecondary,
                ),
              ],
            ),
          ],
        ),
        if (bias.byProject.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          Text(l10n.p4BiasByProject, style: t.sectionTitle),
          for (final slice in bias.byProject) _BiasRow(slice: slice),
        ],
        if (bias.byTag.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          Text(l10n.p4BiasByTag, style: t.sectionTitle),
          for (final slice in bias.byTag) _BiasRow(slice: slice),
        ],
      ],
    );
  }
}

class _BiasRow extends StatelessWidget {
  const _BiasRow({required this.slice});
  final EstimateBiasSlice slice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    final drift = slice.biasPercent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(slice.label,
                style: t.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            flex: 4,
            child: ClipRRect(
              borderRadius: Radii.allFull,
              child: LinearProgressIndicator(
                value: (slice.ratio / 2).clamp(0, 1).toDouble(),
                minHeight: 7,
                backgroundColor: c.surfaceSunken,
                color: drift.abs() < 5
                    ? c.success
                    : drift > 0
                        ? c.warning
                        : c.info,
              ),
            ),
          ),
          const SizedBox(width: Space.sm),
          SizedBox(
            width: 150,
            child: Text(
              '${drift >= 0 ? '+' : ''}${_num(drift.round(), locale)}'
              '${isFaLocale(locale) ? '٪' : '%'} · '
              '${l10n.p4BiasPadOf(_percent(slice.padFactor - 1, locale))}',
              style: t.caption,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pad display for the ritual / schedule pages (33): renders nothing
/// until real bias data exists, so it never blocks planning.
class EstimatePadBanner extends ConsumerWidget {
  const EstimatePadBanner({super.key, this.exampleEstimateMinutes = 60});
  final int exampleEstimateMinutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final bias = ref.watch(estimateBiasProvider).value;
    if (bias == null || bias.isEmpty) return const SizedBox.shrink();
    final overall = bias.overall!;
    if (overall.biasPercent.abs() < 5) return const SizedBox.shrink();
    final padded = overall.padded(exampleEstimateMinutes);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: AppNotice(
        message: l10n.p4EstimatePadBanner(
          _percent(overall.biasPercent.abs() / 100, locale),
          overall.biasPercent > 0 ? l10n.p4DirectionMore : l10n.p4DirectionLess,
          phase4Minutes(padded, locale),
          phase4Minutes(exampleEstimateMinutes, locale),
        ),
        tone: BadgeTone.warning,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 45 · Habit shrink card
// ---------------------------------------------------------------------------

class HabitShrinkCard extends StatelessWidget {
  const HabitShrinkCard({
    super.key,
    required this.suggestion,
    this.onAccept,
    this.onDismiss,
  });

  final HabitSuggestion suggestion;
  final VoidCallback? onAccept;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    String target(double v) =>
        '${_num(v, locale)}${suggestion.unit.isEmpty ? '' : ' ${suggestion.unit}'}';
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.trending_down_rounded,
                  size: 18, color: context.colors.warning),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(l10n.p4HabitShrinkTitle,
                    style: context.type.sectionTitle),
              ),
              AppBadge(
                label: '×${_num(suggestion.missedStreak, locale)}',
                tone: BadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            l10n.p4HabitShrinkBody(
              suggestion.habitTitle,
              formatAppCount(suggestion.missedStreak, locale),
              target(suggestion.currentTarget),
              target(suggestion.suggestedTarget),
            ),
            style: context.type.bodySecondary,
          ),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            children: [
              AppButton(
                label: l10n.p4HabitShrinkAccept,
                icon: Icons.check_rounded,
                onPressed: onAccept,
              ),
              AppButton(
                label: l10n.p4HabitShrinkDismiss,
                variant: AppButtonVariant.ghost,
                onPressed: onDismiss,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 54 · Sankey + treemap
// ---------------------------------------------------------------------------

/// Node rects for the Sankey layout (pure, shared by paint + labels).
Map<String, Rect> sankeyLayout(SankeyData data, Size size) {
  const nodeWidth = 14.0;
  const gap = 10.0;
  final columns = <int, List<SankeyNode>>{};
  for (final node in data.nodes) {
    columns.putIfAbsent(node.column, () => []).add(node);
  }
  final maxColumn = columns.keys.isEmpty ? 0 : columns.keys.reduce(math.max);
  final rects = <String, Rect>{};
  columns.forEach((column, nodes) {
    final x =
        maxColumn == 0 ? 0.0 : column / maxColumn * (size.width - nodeWidth);
    final totals = {
      for (final n in nodes)
        n.id: math.max(
          data.totalFor(n.id, outgoing: true),
          data.totalFor(n.id, outgoing: false),
        ),
    };
    final total = totals.values.fold(0, (a, b) => a + b);
    if (total <= 0) return;
    final usable = size.height - gap * (nodes.length - 1);
    var y = 0.0;
    final sorted = [...nodes]
      ..sort((a, b) => totals[b.id]!.compareTo(totals[a.id]!));
    for (final node in sorted) {
      final h = math.max(4.0, usable * totals[node.id]! / total);
      rects[node.id] = Rect.fromLTWH(x, y, nodeWidth, h);
      y += h + gap;
    }
  });
  return rects;
}

class SankeyChart extends StatelessWidget {
  const SankeyChart({super.key, required this.data, this.height = 320});
  final SankeyData data;
  final double height;

  @override
  Widget build(BuildContext context) {
    final locale = _locale(context);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, height);
          final rects = sankeyLayout(data, size);
          final colors = {
            for (var i = 0; i < data.nodes.length; i++)
              data.nodes[i].id:
                  AppColors.chartSeries[i % AppColors.chartSeries.length],
          };
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _SankeyPainter(
                    data: data,
                    rects: rects,
                    colors: colors,
                  ),
                ),
              ),
              for (final node in data.nodes)
                if (rects[node.id] != null)
                  Positioned(
                    left: node.column == 2
                        ? rects[node.id]!.left - 168
                        : rects[node.id]!.right + 6,
                    top: rects[node.id]!.top,
                    width: 162,
                    child: Text(
                      '${node.label} · ${formatMoney(
                        math
                            .max(
                              data.totalFor(node.id, outgoing: true),
                              data.totalFor(node.id, outgoing: false),
                            )
                            .toString(),
                        defaultCurrencyCode,
                        locale,
                        unknown: '—',
                      )}',
                      style: context.type.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign:
                          node.column == 2 ? TextAlign.end : TextAlign.start,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _SankeyPainter extends CustomPainter {
  const _SankeyPainter({
    required this.data,
    required this.rects,
    required this.colors,
  });
  final SankeyData data;
  final Map<String, Rect> rects;
  final Map<String, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    // Bands first, stacked inside each node by link amount share.
    final sourceUsed = <String, double>{};
    final targetUsed = <String, double>{};
    final sortedLinks = [...data.links]
      ..sort((a, b) => b.amountRial.compareTo(a.amountRial));
    for (final link in sortedLinks) {
      final source = rects[link.sourceId];
      final target = rects[link.targetId];
      if (source == null || target == null) continue;
      final sourceTotal = data.totalFor(link.sourceId, outgoing: true);
      final targetTotal = data.totalFor(link.targetId, outgoing: false);
      if (sourceTotal <= 0 || targetTotal <= 0) continue;
      final sourceH = source.height * link.amountRial / sourceTotal;
      final targetH = target.height * link.amountRial / targetTotal;
      final sy = source.top + (sourceUsed[link.sourceId] ?? 0);
      final ty = target.top + (targetUsed[link.targetId] ?? 0);
      sourceUsed[link.sourceId] = (sourceUsed[link.sourceId] ?? 0) + sourceH;
      targetUsed[link.targetId] = (targetUsed[link.targetId] ?? 0) + targetH;
      final x1 = source.right;
      final x2 = target.left;
      final bend = (x2 - x1) / 2;
      final path = Path()
        ..moveTo(x1, sy)
        ..cubicTo(x1 + bend, sy, x2 - bend, ty, x2, ty)
        ..lineTo(x2, ty + targetH)
        ..cubicTo(
            x2 - bend, ty + targetH, x1 + bend, sy + sourceH, x1, sy + sourceH)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color =
              (colors[link.sourceId] ?? Colors.grey).withValues(alpha: 0.35),
      );
    }
    rects.forEach((id, rect) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = colors[id] ?? Colors.grey,
      );
    });
  }

  @override
  bool shouldRepaint(_SankeyPainter old) => old.data != data;
}

class TreemapChart extends StatelessWidget {
  const TreemapChart({super.key, required this.items, this.height = 300});
  final List<TreemapItem> items;
  final double height;

  @override
  Widget build(BuildContext context) {
    final locale = _locale(context);
    final total = items.fold(0, (a, e) => a + e.amountRial);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tiles = treemapLayout(items, constraints.maxWidth, height);
          return Stack(
            children: [
              for (var i = 0; i < tiles.length; i++)
                Positioned(
                  left: tiles[i].x + 1,
                  top: tiles[i].y + 1,
                  width: math.max(0, tiles[i].w - 2),
                  height: math.max(0, tiles[i].h - 2),
                  child: Container(
                    padding: const EdgeInsets.all(Space.xs),
                    decoration: BoxDecoration(
                      color: AppColors
                          .chartSeries[i % AppColors.chartSeries.length]
                          .withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: tiles[i].w < 70 || tiles[i].h < 44
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tiles[i].item.label,
                                style: context.type.label
                                    .copyWith(color: Colors.white),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${formatMoney(tiles[i].item.amountRial.toString(), defaultCurrencyCode, locale, unknown: '—')}'
                                '${total > 0 ? ' · ${_percent(tiles[i].item.amountRial / total, locale)}' : ''}',
                                style: context.type.caption
                                    .copyWith(color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 66 · Correlation + year heatmap; 67 · adherence trend
// ---------------------------------------------------------------------------

class CorrelationList extends StatelessWidget {
  const CorrelationList({super.key, required this.pairs});
  final List<CorrelationPair> pairs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    if (pairs.isEmpty) {
      return Text(l10n.p4CorrelationEmpty, style: context.type.bodySecondary);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final pair in pairs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${pair.leftLabel} ↔ ${pair.rightLabel}',
                          style: context.type.body),
                      if (pair.note.isNotEmpty)
                        Text(pair.note, style: context.type.caption),
                    ],
                  ),
                ),
                AppBadge(
                  label:
                      '${pair.coefficient >= 0 ? '+' : ''}${_num(pair.coefficient, locale)} · '
                      '${pair.strength >= 0.6 ? l10n.p4CorrelationStrong : pair.strength >= 0.35 ? l10n.p4CorrelationModerate : l10n.p4CorrelationWeak}',
                  tone: pair.strength >= 0.6
                      ? BadgeTone.accent
                      : BadgeTone.neutral,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Jalali year heatmap: Saturday-first week columns, one cell per day.
class YearHeatmapView extends StatelessWidget {
  const YearHeatmapView({super.key, required this.days});
  final List<HeatmapDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return Text(AppLocalizations.of(context).p4Empty,
          style: context.type.bodySecondary);
    }
    final locale = _locale(context);
    final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
    final byDate = {
      for (final d in sorted)
        DateTime(d.date.year, d.date.month, d.date.day): d,
    };
    final start = AdherenceWeek.saturdayOf(sorted.first.date);
    final end = sorted.last.date;
    final weekCount = (end.difference(start).inDays ~/ 7) + 1;
    const cell = 13.0;
    const gap = 3.0;
    final c = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Jalali month labels over the week columns they start in.
          SizedBox(
            width: weekCount * (cell + gap),
            height: 18,
            child: Stack(
              children: [
                for (var w = 0; w < weekCount; w++)
                  if (_isMonthStartWeek(start, w))
                    Positioned(
                      left: w * (cell + gap),
                      child: Text(
                        _monthLabel(start.add(Duration(days: w * 7)), locale),
                        style: context.type.caption,
                      ),
                    ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var w = 0; w < weekCount; w++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: gap),
                  child: Column(
                    children: [
                      for (var d = 0; d < 7; d++)
                        Builder(builder: (context) {
                          final date = start.add(Duration(days: w * 7 + d));
                          final day = byDate[date];
                          final intensity = day?.intensity ?? 0;
                          return Tooltip(
                            message: day == null
                                ? formatAppDate(date, locale)
                                : '${formatAppDate(date, locale)} · '
                                    '${_percent(intensity, locale)}',
                            child: Container(
                              width: cell,
                              height: cell,
                              margin: const EdgeInsets.only(bottom: gap),
                              decoration: BoxDecoration(
                                color: intensity <= 0
                                    ? c.surfaceSunken
                                    : c.accent.withValues(
                                        alpha: 0.15 + intensity * 0.85),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isMonthStartWeek(DateTime start, int week) {
    final date = start.add(Duration(days: week * 7));
    final jalali = JalaliDate.fromDateTime(date);
    return jalali.day <= 7;
  }

  String _monthLabel(DateTime date, String locale) {
    final jalali = JalaliDate.fromDateTime(date);
    return isFaLocale(locale)
        ? jalali.monthNameFa
        : formatAppMonthYear(date, locale).split(' ').first;
  }
}

class AdherenceTrend extends StatelessWidget {
  const AdherenceTrend({super.key, required this.weeks, this.height = 160});
  final List<AdherenceWeek> weeks;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    if (weeks.isEmpty) {
      return Text(l10n.p4Empty, style: context.type.bodySecondary);
    }
    final c = context.colors;
    final latest = weeks.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(_percent(latest.score, locale),
                style: context.type.numericLarge),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                '${l10n.p4AdherenceScore(_percent(latest.score, locale))} · '
                '${formatAppDate(latest.weekStart, locale)}',
                style: context.type.bodySecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: 1,
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (value, _) => Text(
                      _percent(value, locale),
                      style: context.type.caption,
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: math.max(1, weeks.length / 6).ceilToDouble(),
                    getTitlesWidget: (value, _) {
                      final i = value.round();
                      if (i < 0 || i >= weeks.length) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        formatAppMonthDay(weeks[i].weekStart, locale),
                        style: context.type.caption,
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < weeks.length; i++)
                      FlSpot(i.toDouble(), weeks[i].score),
                  ],
                  isCurved: true,
                  barWidth: 2.5,
                  color: c.accent,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: c.accent.withValues(alpha: 0.14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Age-of-Money headline + trend (54).
class AgeOfMoneyView extends StatelessWidget {
  const AgeOfMoneyView({super.key, required this.age});
  final AgeOfMoney age;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    if (age.isEmpty) {
      return Text(l10n.p4FlowEmpty, style: context.type.bodySecondary);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              l10n.p4AgeDays(_num(age.days.round(), locale)),
              style: context.type.numericLarge,
            ),
            const SizedBox(width: Space.sm),
            if (age.asOf != null)
              Text(formatAppDate(age.asOf!, locale),
                  style: context.type.caption),
          ],
        ),
        if (age.trend.length >= 2) ...[
          const SizedBox(height: Space.sm),
          Text(l10n.p4AgeTrend, style: context.type.caption),
          SizedBox(
            height: 72,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < age.trend.length; i++)
                        FlSpot(i.toDouble(), age.trend[i].days),
                    ],
                    isCurved: true,
                    barWidth: 2,
                    color: context.colors.accent,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: context.colors.accent.withValues(alpha: 0.14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
