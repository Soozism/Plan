/// Phase-3 visual widgets: Jalali Gantt with dependency arrows +
/// critical path + drag-shift (18), hourly day/week grid with drag
/// time-blocking + capacity bar (19), goal tree/strategy map +
/// confidence trend (20), local graph depth 2 custom paint (23),
/// daily page (26), area balance radar (27), rolled ×N badge (29),
/// envelope card (51/52). Pure data-in/callback-out so widget tests
/// drive them at 1600×900 without a backend.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/parsing.dart';
import '../domain/phase3.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

Color kindColor(BuildContext context, GanttKind kind) {
  final c = context.colors;
  return switch (kind) {
    GanttKind.project => const Color(0xFF2456A6),
    GanttKind.goal => const Color(0xFFB45309),
    GanttKind.task => c.accent,
    GanttKind.milestone => const Color(0xFF6D4A7A),
    GanttKind.other => c.textTertiary,
  };
}

/// Rolled ×N badge (29) — shown wherever a task rolled over.
class RolledBadge extends StatelessWidget {
  const RolledBadge({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return AppBadge(
      label: l10n.p3Rolled(formatAppCount(count, _locale(context))),
      tone: count >= 3 ? BadgeTone.error : BadgeTone.warning,
      icon: Icons.replay_rounded,
    );
  }
}

/// Capacity bar (19/30/32): planned vs capacity, red when over.
class CapacityBar extends StatelessWidget {
  const CapacityBar({super.key, required this.capacity, this.compact = false});

  final DayCapacity capacity;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    final over = capacity.overCapacity;
    final fraction = capacity.fraction.clamp(0, 1).toDouble();
    String mins(int m) =>
        isFaLocale(locale) ? toFaDigits(formatMinutes(m)) : formatMinutes(m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(Icons.battery_charging_full_rounded,
                size: 14, color: over ? c.error : c.textSecondary),
            if (!compact) Text(l10n.p3Capacity, style: t.label),
            Text(
              l10n.p3CapacityOf(
                  mins(capacity.usedMinutes), mins(capacity.capacityMinutes)),
              style: t.caption.copyWith(color: over ? c.error : null),
            ),
            if (over)
              AppBadge(label: l10n.p3OverCapacity, tone: BadgeTone.error),
          ],
        ),
        const SizedBox(height: Space.xs),
        ClipRRect(
          borderRadius: Radii.allFull,
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: compact ? 6 : 9,
            backgroundColor: c.surfaceSunken,
            color: over ? c.error : (fraction > 0.85 ? c.warning : c.accent),
          ),
        ),
      ],
    );
  }
}

/// Small sparkline (37 roadmap / 20 confidence / 41 KPI).
class Phase3Sparkline extends StatelessWidget {
  const Phase3Sparkline({
    super.key,
    required this.values,
    this.height = 36,
    this.color,
  });

  final List<double> values;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            values.isEmpty ? '—' : values.first.toStringAsFixed(2),
            style: context.type.caption,
          ),
        ),
      );
    }
    final line = color ?? context.colors.accent;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: math.max(1, values.reduce(math.max)),
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < values.length; i++)
                  FlSpot(i.toDouble(), values[i]),
              ],
              isCurved: true,
              barWidth: 2,
              color: line,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: line.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 18 · Jalali Gantt
// ---------------------------------------------------------------------------

class GanttView extends StatelessWidget {
  const GanttView({
    super.key,
    required this.data,
    this.onShift,
    this.onTapBar,
    this.rowHeight = 38,
    this.labelWidth = 230,
  });

  final GanttData data;

  /// Drag ended: shift [bar] by [days] (page asks about dependents).
  final void Function(GanttBar bar, int days)? onShift;
  final ValueChanged<GanttBar>? onTapBar;
  final double rowHeight;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    if (data.isEmpty) {
      return EmptyState(
        icon: Icons.view_timeline_outlined,
        title: l10n.p3Empty,
        body: l10n.p3GanttSub,
      );
    }
    final (axisStart, axisEnd) = data.axisRange;
    final totalDays = axisEnd.difference(axisStart).inDays;
    final segments = jalaliMonthSegments(axisStart, axisEnd);
    final critical = data.criticalPathIds;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - labelWidth;
        final pxPerDay = math.max(12.0, available / math.max(1, totalDays));
        final timelineWidth = pxPerDay * totalDays;
        double xFor(DateTime d) => d.difference(axisStart).inDays * pxPerDay;
        final rowOf = {
          for (var i = 0; i < data.bars.length; i++) data.bars[i].id: i,
        };
        final byId = {for (final b in data.bars) b.id: b};

        Widget timeline() => Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                width: timelineWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Jalali month axis.
                    SizedBox(
                      height: 34,
                      child: Stack(
                        children: [
                          for (final seg in segments)
                            Positioned(
                              left: xFor(seg.start),
                              width: seg.end.difference(seg.start).inDays *
                                  pxPerDay,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: BorderDirectional(
                                    start: BorderSide(color: c.border),
                                    bottom: BorderSide(color: c.border),
                                  ),
                                  color: c.surfaceSunken,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  isFaLocale(locale)
                                      ? '${seg.labelFa} ${toFaDigits('${seg.year}')}'
                                      : '${seg.labelFa} ${seg.year}',
                                  style: t.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: rowHeight * data.bars.length,
                      child: Stack(
                        children: [
                          // Month gridlines + today line.
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _GanttGridPainter(
                                segments: [
                                  for (final s in segments) xFor(s.start),
                                ],
                                todayX: () {
                                  final now = DateTime.now();
                                  final today =
                                      DateTime(now.year, now.month, now.day);
                                  return today.isBefore(axisStart) ||
                                          !today.isBefore(axisEnd)
                                      ? null
                                      : xFor(today);
                                }(),
                                gridColor: c.divider,
                                todayColor: c.threadBright,
                              ),
                            ),
                          ),
                          // Dependency arrows.
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _DependencyPainter(
                                arrows: [
                                  for (final dep in data.dependencies)
                                    if (byId[dep.fromId] != null &&
                                        byId[dep.toId] != null)
                                      (
                                        from: Offset(
                                          xFor(byId[dep.fromId]!.end) +
                                              pxPerDay,
                                          rowOf[dep.fromId]! * rowHeight +
                                              rowHeight / 2,
                                        ),
                                        to: Offset(
                                          xFor(byId[dep.toId]!.start),
                                          rowOf[dep.toId]! * rowHeight +
                                              rowHeight / 2,
                                        ),
                                        critical:
                                            critical.contains(dep.fromId) &&
                                                critical.contains(dep.toId),
                                      ),
                                ],
                                color: c.textTertiary,
                                criticalColor: c.error,
                              ),
                            ),
                          ),
                          for (var i = 0; i < data.bars.length; i++)
                            _GanttBarWidget(
                              bar: data.bars[i],
                              left: xFor(data.bars[i].start),
                              width: math.max(
                                  26, data.bars[i].durationDays * pxPerDay - 4),
                              top: i * rowHeight + 6,
                              height: rowHeight - 12,
                              pxPerDay: pxPerDay,
                              isCritical: critical.contains(data.bars[i].id),
                              onShift: onShift,
                              onTap: onTapBar,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppBadge(
                  label: l10n.p3CriticalPath,
                  tone: BadgeTone.error,
                  icon: Icons.route_rounded,
                ),
                const SizedBox(width: Space.sm),
                AppBadge(
                  label: l10n.p3Dependency,
                  tone: BadgeTone.neutral,
                  icon: Icons.arrow_forward_rounded,
                ),
                const Spacer(),
                Text(
                  '${formatAppDate(axisStart, locale)} – ${formatAppDate(axisEnd.subtract(const Duration(days: 1)), locale)}',
                  style: t.caption,
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Expanded(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 34,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(l10n.p3Gantt, style: t.label),
                            ),
                          ),
                          for (final bar in data.bars)
                            SizedBox(
                              height: rowHeight,
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: kindColor(context, bar.kind),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: Space.sm),
                                  Expanded(
                                    child: Text(
                                      bar.title,
                                      style: t.body,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (critical.contains(bar.id))
                                    Icon(Icons.route_rounded,
                                        size: 13, color: c.error),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: timeline(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GanttBarWidget extends StatefulWidget {
  const _GanttBarWidget({
    required this.bar,
    required this.left,
    required this.width,
    required this.top,
    required this.height,
    required this.pxPerDay,
    required this.isCritical,
    this.onShift,
    this.onTap,
  });

  final GanttBar bar;
  final double left;
  final double width;
  final double top;
  final double height;
  final double pxPerDay;
  final bool isCritical;
  final void Function(GanttBar, int)? onShift;
  final ValueChanged<GanttBar>? onTap;

  @override
  State<_GanttBarWidget> createState() => _GanttBarWidgetState();
}

class _GanttBarWidgetState extends State<_GanttBarWidget> {
  double _dragDx = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = kindColor(context, widget.bar.kind);
    final days = (_dragDx / widget.pxPerDay).round();
    return Positioned(
      left: widget.left + _dragDx,
      top: widget.top,
      width: widget.width,
      height: widget.height,
      child: GestureDetector(
        key: ValueKey('gantt-bar-${widget.bar.id}'),
        onTap: () => widget.onTap?.call(widget.bar),
        onHorizontalDragUpdate: (d) => setState(() => _dragDx += d.delta.dx),
        onHorizontalDragEnd: (_) {
          final shift = days;
          setState(() => _dragDx = 0);
          if (shift != 0) widget.onShift?.call(widget.bar, shift);
        },
        onHorizontalDragCancel: () => setState(() => _dragDx = 0),
        child: Tooltip(
          message:
              '${widget.bar.title} · ${formatAppDate(widget.bar.start, _locale(context))} – ${formatAppDate(widget.bar.end, _locale(context))}'
              '${days != 0 ? ' · ${days > 0 ? '+' : ''}$days' : ''}',
          child: Container(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.22),
              borderRadius: Radii.allSm,
              border: Border.all(
                color: widget.isCritical ? c.error : color,
                width: widget.isCritical ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: widget.bar.progress.clamp(0, 1).toDouble(),
                  child: Container(color: color.withValues(alpha: 0.75)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.bar.title,
                      style:
                          context.type.caption.copyWith(color: c.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GanttGridPainter extends CustomPainter {
  const _GanttGridPainter({
    required this.segments,
    required this.todayX,
    required this.gridColor,
    required this.todayColor,
  });

  final List<double> segments;
  final double? todayX;
  final Color gridColor;
  final Color todayColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final x in segments) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    if (todayX != null) {
      canvas.drawLine(
        Offset(todayX!, 0),
        Offset(todayX!, size.height),
        Paint()
          ..color = todayColor
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_GanttGridPainter old) =>
      old.segments != segments || old.todayX != todayX;
}

class _DependencyPainter extends CustomPainter {
  const _DependencyPainter({
    required this.arrows,
    required this.color,
    required this.criticalColor,
  });

  final List<({Offset from, Offset to, bool critical})> arrows;
  final Color color;
  final Color criticalColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (final arrow in arrows) {
      final paint = Paint()
        ..color = arrow.critical ? criticalColor : color
        ..strokeWidth = arrow.critical ? 2 : 1.3
        ..style = PaintingStyle.stroke;
      final midX = math.max(arrow.from.dx + 10, arrow.to.dx - 10);
      final path = Path()
        ..moveTo(arrow.from.dx, arrow.from.dy)
        ..lineTo(midX, arrow.from.dy)
        ..lineTo(midX, arrow.to.dy)
        ..lineTo(arrow.to.dx, arrow.to.dy);
      canvas.drawPath(path, paint);
      // Arrowhead.
      final head = Path()
        ..moveTo(arrow.to.dx, arrow.to.dy)
        ..lineTo(arrow.to.dx - 7, arrow.to.dy - 4)
        ..lineTo(arrow.to.dx - 7, arrow.to.dy + 4)
        ..close();
      canvas.drawPath(
          head,
          Paint()
            ..color = arrow.critical ? criticalColor : color
            ..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(_DependencyPainter old) => old.arrows != arrows;
}

// ---------------------------------------------------------------------------
// 19 · Hourly day/week grid
// ---------------------------------------------------------------------------

class HourlyBlock {
  const HourlyBlock({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.kind = 'block',
    this.done = false,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String kind;
  final bool done;

  int get minutes => end.difference(start).inMinutes;

  factory HourlyBlock.fromJson(Map<String, dynamic> j,
      [String kind = 'block']) {
    final start = parseApiDateTime(firstOfJson(j, ['start', 'start_at'])) ??
        DateTime.now();
    final end = parseApiDateTime(firstOfJson(j, ['end', 'end_at'])) ??
        start.add(const Duration(hours: 1));
    return HourlyBlock(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? j['task_title'] ?? j['name'] ?? '').toString(),
      start: start,
      end: end,
      kind: (j['kind'] ?? j['type'] ?? kind).toString(),
      done: j['is_completed'] == true || j['status'] == 'done',
    );
  }
}

dynamic firstOfJson(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    if (j[k] != null) return j[k];
  }
  return null;
}

class HourlyGrid extends StatelessWidget {
  const HourlyGrid({
    super.key,
    required this.days,
    required this.blocks,
    this.capacities = const {},
    this.onMoveBlock,
    this.onSlotTap,
    this.startHour = 6,
    this.endHour = 24,
    this.hourHeight = 46,
  });

  /// 1 day (day view) or 7 Saturday-first days (week view).
  final List<DateTime> days;
  final List<HourlyBlock> blocks;
  final Map<String, DayCapacity> capacities;
  final void Function(HourlyBlock block, DateTime start, DateTime end)?
      onMoveBlock;
  final void Function(DateTime day, int hour)? onSlotTap;
  final int startHour;
  final int endHour;
  final double hourHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    final hours = endHour - startHour;
    final gridHeight = hours * hourHeight;
    const gutter = 52.0;

    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnWidth =
            math.max(120.0, (constraints.maxWidth - gutter) / days.length);
        final gridWidth = gutter + columnWidth * days.length;
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                width: gridWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Day headers + capacity bars.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: gutter),
                        for (final day in days)
                          SizedBox(
                            width: columnWidth,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  Space.sm, 0, Space.sm, Space.sm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    formatAppDayHeader(day, locale),
                                    style: t.heading,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (capacities[formatApiDate(day)]
                                      case final cap?) ...[
                                    const SizedBox(height: Space.xs),
                                    CapacityBar(capacity: cap, compact: true),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(
                      height: gridHeight,
                      child: Stack(
                        children: [
                          // Hour gutter + gridlines + slot taps.
                          for (var h = 0; h < hours; h++) ...[
                            Positioned(
                              left: 0,
                              top: h * hourHeight,
                              width: gutter - 8,
                              child: Text(
                                formatAppTime(
                                    DateTime(2026, 1, 1, startHour + h),
                                    locale),
                                style: t.caption,
                                textAlign: TextAlign.right,
                              ),
                            ),
                            Positioned(
                              left: gutter,
                              right: 0,
                              top: h * hourHeight,
                              child: Divider(height: 1, color: c.divider),
                            ),
                          ],
                          for (var d = 0; d < days.length; d++)
                            Positioned(
                              left: gutter + d * columnWidth,
                              top: 0,
                              bottom: 0,
                              child:
                                  VerticalDivider(width: 1, color: c.divider),
                            ),
                          // Work window shading 09–18 on Sat–Wed.
                          for (var d = 0; d < days.length; d++)
                            if (days[d].weekday == DateTime.saturday ||
                                days[d].weekday == DateTime.sunday ||
                                days[d].weekday <= DateTime.wednesday)
                              Positioned(
                                left: gutter + d * columnWidth,
                                width: columnWidth,
                                top: (9 - startHour) * hourHeight,
                                height: 9 * hourHeight,
                                child: Container(
                                  color: c.infoSubtle.withValues(alpha: 0.35),
                                ),
                              ),
                          if (onSlotTap != null)
                            for (var d = 0; d < days.length; d++)
                              for (var h = 0; h < hours; h++)
                                Positioned(
                                  left: gutter + d * columnWidth,
                                  top: h * hourHeight,
                                  width: columnWidth,
                                  height: hourHeight,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: () =>
                                        onSlotTap!(days[d], startHour + h),
                                  ),
                                ),
                          for (final block in blocks)
                            if (days.indexWhere(
                                    (d) => sameDay(d, block.start)) >=
                                0)
                              _HourlyBlockWidget(
                                block: block,
                                left: gutter +
                                    days.indexWhere(
                                            (d) => sameDay(d, block.start)) *
                                        columnWidth +
                                    4,
                                width: columnWidth - 8,
                                top: ((block.start.hour - startHour) +
                                        block.start.minute / 60) *
                                    hourHeight,
                                height: math.max(
                                    24, block.minutes / 60 * hourHeight - 3),
                                hourHeight: hourHeight,
                                columnWidth: columnWidth,
                                dayCount: days.length,
                                onMove: onMoveBlock,
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HourlyBlockWidget extends StatefulWidget {
  const _HourlyBlockWidget({
    required this.block,
    required this.left,
    required this.width,
    required this.top,
    required this.height,
    required this.hourHeight,
    required this.columnWidth,
    required this.dayCount,
    this.onMove,
  });

  final HourlyBlock block;
  final double left;
  final double width;
  final double top;
  final double height;
  final double hourHeight;
  final double columnWidth;
  final int dayCount;
  final void Function(HourlyBlock, DateTime, DateTime)? onMove;

  @override
  State<_HourlyBlockWidget> createState() => _HourlyBlockWidgetState();
}

class _HourlyBlockWidgetState extends State<_HourlyBlockWidget> {
  Offset _drag = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final locale = _locale(context);
    final color = switch (widget.block.kind) {
      'event' || 'calendar_event' => const Color(0xFF2456A6),
      'habit' => const Color(0xFF5F7028),
      _ => c.accent,
    };
    return Positioned(
      left: widget.left + _drag.dx,
      top: widget.top + _drag.dy,
      width: widget.width,
      height: widget.height,
      child: GestureDetector(
        key: ValueKey('hourly-block-${widget.block.id}'),
        onPanUpdate: (d) => setState(() => _drag += d.delta),
        onPanEnd: (_) {
          // Snap: 15-minute vertical, whole-day horizontal.
          final minutes =
              ((_drag.dy / widget.hourHeight) * 60 / 15).round() * 15;
          final dayShift =
              widget.dayCount > 1 ? (_drag.dx / widget.columnWidth).round() : 0;
          setState(() => _drag = Offset.zero);
          if (minutes == 0 && dayShift == 0) return;
          final shift = Duration(days: dayShift, minutes: minutes);
          widget.onMove?.call(
            widget.block,
            widget.block.start.add(shift),
            widget.block.end.add(shift),
          );
        },
        onPanCancel: () => setState(() => _drag = Offset.zero),
        child: Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: widget.block.done ? 0.35 : 0.85),
            borderRadius: Radii.allSm,
            border: Border.all(color: color),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: ClipRect(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.block.title,
                  style: context.type.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    decoration:
                        widget.block.done ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: widget.height < 44 ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.height >= 44)
                  Text(
                    '${formatAppTime(widget.block.start, locale)}–${formatAppTime(widget.block.end, locale)}',
                    style: context.type.caption.copyWith(color: Colors.white70),
                    maxLines: 1,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 20 · Goal tree / strategy map + confidence trend
// ---------------------------------------------------------------------------

IconData goalKindIcon(String kind) => switch (kind.toLowerCase()) {
      'life' => Icons.public_rounded,
      'year' || 'annual' => Icons.calendar_month_rounded,
      'season' || 'quarter' => Icons.eco_outlined,
      'key_result' || 'kr' => Icons.track_changes_rounded,
      'project' => Icons.account_tree_outlined,
      'habit' => Icons.repeat_rounded,
      _ => Icons.flag_outlined,
    };

class GoalTreeView extends StatelessWidget {
  const GoalTreeView({super.key, required this.tree, this.onTapNode});

  final GoalTree tree;
  final ValueChanged<GoalTreeNode>? onTapNode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (tree.isEmpty) {
      return EmptyState(
        icon: Icons.account_tree_outlined,
        title: l10n.p3Empty,
        body: l10n.p3GoalTreeSub,
      );
    }
    return ListView(
      children: [
        for (final root in tree.roots)
          _GoalTreeNodeWidget(node: root, depth: 0, onTapNode: onTapNode),
      ],
    );
  }
}

class _GoalTreeNodeWidget extends StatefulWidget {
  const _GoalTreeNodeWidget({
    required this.node,
    required this.depth,
    this.onTapNode,
  });

  final GoalTreeNode node;
  final int depth;
  final ValueChanged<GoalTreeNode>? onTapNode;

  @override
  State<_GoalTreeNodeWidget> createState() => _GoalTreeNodeWidgetState();
}

class _GoalTreeNodeWidgetState extends State<_GoalTreeNodeWidget> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    final node = widget.node;
    final confidence = node.confidence;
    final level = confidence == null ? null : confidenceLevel(confidence);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
              start: widget.depth * 28.0, top: 3, bottom: 3),
          child: Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: Radii.allMd,
              side: BorderSide(color: c.border),
            ),
            child: InkWell(
              borderRadius: Radii.allMd,
              onTap: () => widget.onTapNode?.call(node),
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Row(
                  children: [
                    if (node.children.isNotEmpty)
                      AppIconButton(
                        icon: _expanded
                            ? Icons.expand_more_rounded
                            : Icons.chevron_right_rounded,
                        tooltip: node.title,
                        onPressed: () => setState(() => _expanded = !_expanded),
                      )
                    else
                      const SizedBox(width: 36),
                    Icon(goalKindIcon(node.kind), size: 18, color: c.accent),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(node.title,
                              style: t.heading,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: Radii.allFull,
                            child: LinearProgressIndicator(
                              value: node.progress.clamp(0, 1).toDouble(),
                              minHeight: 6,
                              backgroundColor: c.surfaceSunken,
                              color: c.accent,
                            ),
                          ),
                          if (node.targetDate != null)
                            Text(
                              formatAppDate(node.targetDate!, locale),
                              style: t.caption,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    if (node.confidenceTrend.length >= 2)
                      SizedBox(
                        width: 90,
                        child: Phase3Sparkline(
                          values: [
                            for (final p in node.confidenceTrend) p.value,
                          ],
                          height: 30,
                        ),
                      ),
                    if (level != null) ...[
                      const SizedBox(width: Space.sm),
                      AppBadge(
                        label:
                            '${l10n.p3Confidence} ${formatAppCount((confidence! * 100).round(), locale)}٪ · ${switch (level) {
                          ConfidenceLevel.onTrack => l10n.p3OnTrack,
                          ConfidenceLevel.atRisk => l10n.p3AtRisk,
                          ConfidenceLevel.offTrack => l10n.p3OffTrack,
                        }}',
                        tone: switch (level) {
                          ConfidenceLevel.onTrack => BadgeTone.success,
                          ConfidenceLevel.atRisk => BadgeTone.warning,
                          ConfidenceLevel.offTrack => BadgeTone.error,
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_expanded)
          for (final child in node.children)
            _GoalTreeNodeWidget(
              node: child,
              depth: widget.depth + 1,
              onTapNode: widget.onTapNode,
            ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 23 · Local graph depth 2 (custom paint, module colours)
// ---------------------------------------------------------------------------

class LocalGraphView extends StatelessWidget {
  const LocalGraphView({
    super.key,
    required this.graph,
    this.onTapNode,
    this.height = 340,
  });

  final LocalGraph graph;
  final ValueChanged<GraphNode>? onTapNode;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    if (graph.isEmpty) {
      return SizedBox(
        height: height,
        child: EmptyState(
          compact: true,
          icon: Icons.hub_outlined,
          title: l10n.p3GraphEmpty,
          body: l10n.p3GraphDepth,
        ),
      );
    }
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final center =
              Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);
          final positions = <String, Offset>{};
          final centerNode = graph.center;
          if (centerNode != null) positions[centerNode.key] = center;
          void ring(List<GraphNode> nodes, double radius, double phase) {
            for (var i = 0; i < nodes.length; i++) {
              final angle = phase +
                  (nodes.length == 1
                      ? -math.pi / 2
                      : i * 2 * math.pi / nodes.length);
              positions[nodes[i].key] = Offset(
                center.dx + radius * math.cos(angle),
                center.dy + radius * math.sin(angle) * 0.78,
              );
            }
          }

          final r1 =
              math.min(constraints.maxWidth, constraints.maxHeight) * 0.30;
          final r2 =
              math.min(constraints.maxWidth, constraints.maxHeight) * 0.46;
          ring(graph.atDepth(1), r1, -math.pi / 2);
          ring(graph.atDepth(2), r2, -math.pi / 2 + 0.35);
          // Any node without a depth (people network hubs) joins ring 1.
          final unplaced =
              graph.nodes.where((n) => !positions.containsKey(n.key)).toList();
          if (unplaced.isNotEmpty) ring(unplaced, r1, 0.4);

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _GraphEdgePainter(
                    edges: [
                      for (final e in graph.edges)
                        if (positions[e.fromKey] != null &&
                            positions[e.toKey] != null)
                          (positions[e.fromKey]!, positions[e.toKey]!),
                    ],
                    color: c.borderStrong,
                  ),
                ),
              ),
              for (final node in graph.nodes)
                if (positions[node.key] != null)
                  Positioned(
                    left: positions[node.key]!.dx - 62,
                    top: positions[node.key]!.dy - 26,
                    width: 124,
                    child: GestureDetector(
                      key: ValueKey('graph-node-${node.key}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTapNode?.call(node),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: node.depth == 0 ? 34 : 24,
                            height: node.depth == 0 ? 34 : 24,
                            decoration: BoxDecoration(
                              color: Color(moduleColorValue(node.type)),
                              shape: BoxShape.circle,
                              border: Border.all(color: c.surface, width: 2),
                            ),
                            child: Icon(
                              Icons.circle,
                              size: 8,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.surface.withValues(alpha: 0.92),
                              borderRadius: Radii.allSm,
                              border: Border.all(color: c.border),
                            ),
                            child: Text(
                              node.title.isEmpty ? node.type : node.title,
                              style: t.caption.copyWith(color: c.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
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

class _GraphEdgePainter extends CustomPainter {
  const _GraphEdgePainter({required this.edges, required this.color});

  final List<(Offset, Offset)> edges;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    for (final (from, to) in edges) {
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_GraphEdgePainter old) => old.edges != edges;
}

// ---------------------------------------------------------------------------
// 26 · Daily page
// ---------------------------------------------------------------------------

class DailyPageView extends StatefulWidget {
  const DailyPageView({
    super.key,
    required this.data,
    this.onSaveJournal,
    this.onToggleHabit,
  });

  final DailyPageData data;
  final ValueChanged<String>? onSaveJournal;
  final ValueChanged<DailyEntry>? onToggleHabit;

  @override
  State<DailyPageView> createState() => _DailyPageViewState();
}

class _DailyPageViewState extends State<DailyPageView> {
  late final TextEditingController _journal =
      TextEditingController(text: widget.data.journal);

  @override
  void dispose() {
    _journal.dispose();
    super.dispose();
  }

  Widget _section(
    BuildContext context,
    String title,
    IconData icon,
    List<DailyEntry> entries, {
    bool checkable = false,
  }) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = _locale(context);
    return AppPanel(
      title: title,
      child: entries.isEmpty
          ? Text(l10n.p3Empty, style: t.bodySecondary)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        if (checkable)
                          Checkbox(
                            value: e.done,
                            onChanged: (_) => widget.onToggleHabit?.call(e),
                          )
                        else
                          Icon(icon,
                              size: 15, color: context.colors.textSecondary),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Text(
                            e.title,
                            style: t.body.copyWith(
                              decoration:
                                  e.done ? TextDecoration.lineThrough : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (e.time != null)
                          Text(formatAppTime(e.time!, locale),
                              style: t.caption),
                        if (e.amount != null)
                          Text(
                            formatMoney(e.amount, 'IRR', locale, unknown: '—'),
                            style: t.caption,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final data = widget.data;
    final sections = <Widget>[
      if (data.capacity != null)
        AppPanel(child: CapacityBar(capacity: data.capacity!)),
      _section(context, l10n.p3Blocks, Icons.timelapse_rounded, data.blocks),
      _section(context, l10n.p3Habits, Icons.repeat_rounded, data.habits,
          checkable: true),
      _section(context, l10n.p3KindTask, Icons.check_circle_outline_rounded,
          data.tasks,
          checkable: true),
      _section(context, l10n.p3KindEvent, Icons.event_outlined, data.events),
      _section(
          context, l10n.p3Spending, Icons.payments_outlined, data.spending),
      _section(
          context, l10n.p3PeopleTouched, Icons.group_outlined, data.people),
      AppPanel(
        title: l10n.p3Journal,
        actions: [
          if (widget.onSaveJournal != null)
            AppButton(
              label: l10n.p3Save,
              icon: Icons.save_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => widget.onSaveJournal!(_journal.text),
            ),
        ],
        child: TextField(
          controller: _journal,
          minLines: 4,
          maxLines: 10,
          decoration: InputDecoration(
            hintText: l10n.p3JournalHint,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(formatAppFullDate(data.date, locale),
            style: context.type.sectionTitle),
        if (data.spentTotal != null)
          Text(
            '${l10n.p3Spending}: ${formatMoney(data.spentTotal, 'IRR', locale, unknown: '—')}',
            style: context.type.bodySecondary,
          ),
        const SizedBox(height: Space.md),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 900) {
                return ListView.separated(
                  itemCount: sections.length,
                  separatorBuilder: (_, __) => const SizedBox(height: Space.md),
                  itemBuilder: (_, i) => sections[i],
                );
              }
              final half = (sections.length + 1) ~/ 2;
              return SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < half; i++) ...[
                            sections[i],
                            const SizedBox(height: Space.md),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = half; i < sections.length; i++) ...[
                            sections[i],
                            const SizedBox(height: Space.md),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 27 · Area balance radar
// ---------------------------------------------------------------------------

class AreaRadarChart extends StatelessWidget {
  const AreaRadarChart({super.key, required this.balance, this.height = 300});

  final List<AreaBalance> balance;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    if (balance.isEmpty) {
      return SizedBox(
        height: height,
        child: EmptyState(
          compact: true,
          icon: Icons.radar_rounded,
          title: l10n.p3Empty,
          body: l10n.p3AreaBalanceSub,
        ),
      );
    }
    final chart = balance.length >= 3
        ? RadarChart(
            RadarChartData(
              radarShape: RadarShape.polygon,
              tickCount: 4,
              ticksTextStyle: t.caption,
              tickBorderData: BorderSide(color: c.divider),
              gridBorderData: BorderSide(color: c.border),
              radarBorderData: BorderSide(color: c.border),
              titlePositionPercentageOffset: 0.18,
              getTitle: (index, angle) => RadarChartTitle(
                text: balance[index].name,
                angle: angle,
              ),
              dataSets: [
                RadarDataSet(
                  dataEntries: [
                    for (final a in balance)
                      RadarEntry(value: a.score.clamp(0, 1).toDouble()),
                  ],
                  fillColor: c.accent.withValues(alpha: 0.28),
                  borderColor: c.accent,
                  borderWidth: 2,
                  entryRadius: 3,
                ),
              ],
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final a in balance)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Row(
                    children: [
                      SizedBox(width: 110, child: Text(a.name, style: t.body)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: a.score.clamp(0, 1).toDouble(),
                          minHeight: 8,
                          backgroundColor: c.surfaceSunken,
                          color: a.neglected ? c.error : c.accent,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: SizedBox(height: height, child: chart)),
        const SizedBox(width: Space.lg),
        SizedBox(
          width: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final a in balance)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(a.name,
                            style: t.body,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text(
                        '${formatAppCount((a.score * 100).round(), locale)}٪',
                        style: t.caption,
                      ),
                      if (a.neglected) ...[
                        const SizedBox(width: Space.sm),
                        AppBadge(
                            label: l10n.p3Neglected, tone: BadgeTone.error),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 51/52 · Envelope card
// ---------------------------------------------------------------------------

String envelopeKindLabel(AppLocalizations l10n, EnvelopeKind kind) =>
    switch (kind) {
      EnvelopeKind.refill => l10n.p3KindRefill,
      EnvelopeKind.saveByDate => l10n.p3KindSaveBy,
      EnvelopeKind.debtPayoff => l10n.p3KindDebt,
      EnvelopeKind.sinkingFund => l10n.p3KindSinking,
    };

class EnvelopeCard extends StatelessWidget {
  const EnvelopeCard({
    super.key,
    required this.envelope,
    this.onAllocate,
    this.onCover,
  });

  final Envelope envelope;
  final ValueChanged<Envelope>? onAllocate;
  final ValueChanged<Envelope>? onCover;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = _locale(context);
    final e = envelope;
    String money(String? v) =>
        formatMoney(v, e.currencyCode, locale, unknown: '—');
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                e.kind == EnvelopeKind.sinkingFund
                    ? Icons.savings_outlined
                    : Icons.mail_outline_rounded,
                size: 18,
                color: c.accent,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(e.name,
                    style: t.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              AppBadge(
                  label: envelopeKindLabel(l10n, e.kind), tone: BadgeTone.info),
              if (e.isOverspent) ...[
                const SizedBox(width: Space.sm),
                AppBadge(label: l10n.p3Overspent, tone: BadgeTone.error),
              ],
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            e.targetAmount != null
                ? l10n.p3FundedOf(money(e.balance), money(e.targetAmount))
                : money(e.balance),
            style: t.numeric,
          ),
          const SizedBox(height: Space.xs),
          ClipRRect(
            borderRadius: Radii.allFull,
            child: LinearProgressIndicator(
              value: e.fundedFraction.clamp(0, 1).toDouble(),
              minHeight: 8,
              backgroundColor: c.surfaceSunken,
              color: e.isOverspent ? c.error : c.accent,
            ),
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.md,
            runSpacing: Space.xs,
            children: [
              Text(
                '${l10n.p3MonthlyShare}: ${money(rialString(e.computedMonthlyShareRial))}',
                style: t.caption.copyWith(color: c.accentText),
              ),
              if (e.targetDate != null)
                Text(
                  '${l10n.p3TargetDate}: ${formatAppDate(e.targetDate!, locale)}',
                  style: t.caption,
                ),
              if (e.isOverspent)
                Text(
                  '${l10n.p3Overspent}: ${money(rialString(e.overspendRial))}',
                  style: t.caption.copyWith(color: c.error),
                ),
            ],
          ),
          if (onAllocate != null || (e.isOverspent && onCover != null)) ...[
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                if (onAllocate != null)
                  AppButton(
                    label: l10n.p3Allocate,
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => onAllocate!(e),
                  ),
                if (e.isOverspent && onCover != null)
                  AppButton(
                    label: l10n.p3OverspendCover,
                    icon: Icons.swap_horiz_rounded,
                    onPressed: () => onCover!(e),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
