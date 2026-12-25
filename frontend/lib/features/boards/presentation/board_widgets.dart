/// Generic phase-2 renderers driven by SavedView config (feature 15):
/// [KanbanBoard], [GenericListView], [ViewSwitcherBar], smart-filter
/// chips, fl_chart charts (22), Jalali-year heatmap (21), KPI cards (25)
/// and the money strip (10). Module boards compose these; no module
/// re-implements drag, grouping or chart plumbing.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../data/boards_repository.dart';
import '../domain/boards.dart';

// ---------------------------------------------------------------------------
// Labels
// ---------------------------------------------------------------------------

String horizonLabel(AppLocalizations l10n, Horizon h) => switch (h) {
      Horizon.inbox => l10n.p2HorizonInbox,
      Horizon.today => l10n.p2HorizonToday,
      Horizon.evening => l10n.p2HorizonEvening,
      Horizon.upcoming => l10n.p2HorizonUpcoming,
      Horizon.anytime => l10n.p2HorizonAnytime,
      Horizon.someday => l10n.p2HorizonSomeday,
      Horizon.logbook => l10n.p2HorizonLogbook,
    };

String cadenceLabel(AppLocalizations l10n, CadenceStatus s) => switch (s) {
      CadenceStatus.overdue => l10n.p2CadenceOverdue,
      CadenceStatus.thisWeek => l10n.p2CadenceThisWeek,
      CadenceStatus.good => l10n.p2CadenceGood,
      CadenceStatus.dormant => l10n.p2CadenceDormant,
    };

String healthLabel(AppLocalizations l10n, GoalHealth h) => switch (h) {
      GoalHealth.onTrack => l10n.p2HealthOnTrack,
      GoalHealth.atRisk => l10n.p2HealthAtRisk,
      GoalHealth.offTrack => l10n.p2HealthOffTrack,
      GoalHealth.done => l10n.p2HealthDone,
    };

String fundingLabel(AppLocalizations l10n, FundingStatus s) => switch (s) {
      FundingStatus.funded => l10n.p2FundingFunded,
      FundingStatus.partial => l10n.p2FundingPartial,
      FundingStatus.unfunded => l10n.p2FundingUnfunded,
      FundingStatus.overspent => l10n.p2FundingOverspent,
    };

String smartFilterLabel(AppLocalizations l10n, String key) => switch (key) {
      'next_actions' => l10n.p2FilterNextActions,
      'blocked' => l10n.p2FilterBlocked,
      'overdue' => l10n.p2FilterOverdue,
      'due_today' => l10n.p2FilterDueToday,
      'high_priority' => l10n.p2FilterHighPriority,
      'no_project' => l10n.p2FilterNoProject,
      'waiting' => l10n.p2FilterWaiting,
      _ => key,
    };

String paraLabel(AppLocalizations l10n, ParaBucket b) => switch (b) {
      ParaBucket.inbox => l10n.p2ParaInbox,
      ParaBucket.projects => l10n.p2ParaProjects,
      ParaBucket.areas => l10n.p2ParaAreas,
      ParaBucket.resources => l10n.p2ParaResources,
      ParaBucket.archives => l10n.p2ParaArchives,
    };

String templateLabel(AppLocalizations l10n, NoteTemplate t) => switch (t) {
      NoteTemplate.blank => l10n.p2TemplateBlank,
      NoteTemplate.meeting => l10n.p2TemplateMeeting,
      NoteTemplate.book => l10n.p2TemplateBook,
      NoteTemplate.decision => l10n.p2TemplateDecision,
      NoteTemplate.weeklyReview => l10n.p2TemplateWeeklyReview,
    };

String krSourceLabel(AppLocalizations l10n, String? type) => switch (type) {
      'habit_adherence' => l10n.p2KrSourceHabit,
      'envelope_balance' => l10n.p2KrSourceEnvelope,
      'tasks_completed' => l10n.p2KrSourceTasks,
      'project_completion' => l10n.p2KrSourceProject,
      'note_pages' => l10n.p2KrSourceNote,
      _ => l10n.p2KrSourceNone,
    };

// ---------------------------------------------------------------------------
// Kanban (16) + generic list (15)
// ---------------------------------------------------------------------------

class BoardColumn<T extends Object> {
  const BoardColumn({
    required this.key,
    required this.title,
    required this.items,
    this.tone = BadgeTone.neutral,
  });

  final String key;
  final String title;
  final List<T> items;
  final BadgeTone tone;
}

/// Horizontal kanban: long-press-drag a card to another column.
/// [onMove] performs the optimistic update + PATCH + rollback; this
/// widget only reports (item, fromColumnKey, toColumnKey).
class KanbanBoard<T extends Object> extends StatelessWidget {
  const KanbanBoard({
    super.key,
    required this.columns,
    required this.cardBuilder,
    required this.onMove,
    this.columnWidth = 272,
    this.emptyLabel,
  });

  final List<BoardColumn<T>> columns;
  final Widget Function(BuildContext context, T item) cardBuilder;
  final void Function(T item, String fromKey, String toKey) onMove;
  final double columnWidth;
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final column in columns) ...[
            SizedBox(
              width: columnWidth,
              child: DragTarget<T>(
                onWillAcceptWithDetails: (d) => true,
                onAcceptWithDetails: (d) {
                  // Find the source column by identity.
                  for (final col in columns) {
                    if (col.items.contains(d.data) && col.key != column.key) {
                      onMove(d.data, col.key, column.key);
                      return;
                    }
                  }
                },
                builder: (context, candidate, rejected) => Container(
                  decoration: BoxDecoration(
                    color:
                        candidate.isNotEmpty ? c.accentSubtle : c.canvas,
                    borderRadius: Radii.allLg,
                    border: Border.all(
                      color: candidate.isNotEmpty ? c.accent : c.border,
                    ),
                  ),
                  padding: const EdgeInsets.all(Space.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              column.title,
                              style: t.heading,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AppBadge(
                            label: formatAppCount(column.items.length, locale),
                            tone: column.tone,
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.sm),
                      Expanded(
                        child: column.items.isEmpty
                            ? Center(
                                child: Text(
                                  emptyLabel ?? '—',
                                  style: t.caption,
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.separated(
                                itemCount: column.items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: Space.sm),
                                itemBuilder: (context, i) {
                                  final item = column.items[i];
                                  final card = cardBuilder(context, item);
                                  return LongPressDraggable<T>(
                                    data: item,
                                    delay: const Duration(milliseconds: 120),
                                    feedback: Material(
                                      color: Colors.transparent,
                                      child: SizedBox(
                                        width: columnWidth - Space.lg,
                                        child: card,
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: 0.35,
                                      child: card,
                                    ),
                                    child: card,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: Space.md),
          ],
        ],
      ),
    );
  }
}

/// Card shell shared by every board.
class BoardCard extends StatelessWidget {
  const BoardCard({
    super.key,
    required this.title,
    this.subtitle,
    this.badges = const [],
    this.footer,
    this.onTap,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final List<Widget> badges;
  final Widget? footer;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        borderRadius: Radii.allMd,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: Space.sm),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: t.body.copyWith(fontWeight: FontWeight.w500),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: Space.xs),
                Text(
                  subtitle!,
                  style: t.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (badges.isNotEmpty) ...[
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: badges,
                ),
              ],
              if (footer != null) ...[
                const SizedBox(height: Space.sm),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Generic list renderer: same items, list layout (SavedView layout=list).
class GenericListView<T extends Object> extends StatelessWidget {
  const GenericListView({
    super.key,
    required this.items,
    required this.rowBuilder,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) rowBuilder;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
      itemBuilder: (context, i) => rowBuilder(context, items[i]),
    );
  }
}

/// Group [items] into columns by [keyOf], preserving [order] first.
List<BoardColumn<T>> groupColumns<T extends Object>(
  List<T> items, {
  required String Function(T item) keyOf,
  required List<(String, String)> order,
  BadgeTone Function(String key)? toneOf,
}) {
  final byKey = <String, List<T>>{};
  for (final item in items) {
    byKey.putIfAbsent(keyOf(item), () => []).add(item);
  }
  final columns = <BoardColumn<T>>[
    for (final (key, title) in order)
      BoardColumn(
        key: key,
        title: title,
        items: byKey.remove(key) ?? const [],
        tone: toneOf?.call(key) ?? BadgeTone.neutral,
      ),
  ];
  byKey.forEach((key, list) {
    columns.add(BoardColumn(key: key, title: key, items: list));
  });
  return columns;
}

// ---------------------------------------------------------------------------
// View switcher + saved views (15) + smart filters (35)
// ---------------------------------------------------------------------------

class ViewSwitcherBar extends ConsumerWidget {
  const ViewSwitcherBar({
    super.key,
    required this.module,
    required this.layout,
    required this.onLayoutChanged,
    this.groupBy,
    this.filter = const {},
    this.onSavedViewSelected,
    this.extra = const [],
  });

  final String module;
  final ViewLayout layout;
  final ValueChanged<ViewLayout> onLayoutChanged;
  final String? groupBy;
  final Map<String, dynamic> filter;
  final ValueChanged<SavedView>? onSavedViewSelected;
  final List<Widget> extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final views = ref.watch(savedViewsProvider(module));
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<ViewLayout>(
          segments: [
            ButtonSegment(
              value: ViewLayout.list,
              icon: const Icon(Icons.view_list_outlined, size: 16),
              label: Text(l10n.p2List),
            ),
            ButtonSegment(
              value: ViewLayout.board,
              icon: const Icon(Icons.view_column_outlined, size: 16),
              label: Text(l10n.p2Board),
            ),
          ],
          selected: {
            layout == ViewLayout.board ? ViewLayout.board : ViewLayout.list
          },
          onSelectionChanged: (s) => onLayoutChanged(s.first),
          style: ButtonStyle(
                        side: WidgetStatePropertyAll(BorderSide(color: c.borderStrong)),
          ),
        ),
        PopupMenuButton<SavedView>(
          tooltip: l10n.p2SavedViews,
          color: c.surfaceRaised,
          surfaceTintColor: Colors.transparent,
          position: PopupMenuPosition.under,
          onSelected: (view) {
            onLayoutChanged(view.layout);
            onSavedViewSelected?.call(view);
          },
          itemBuilder: (ctx) {
            final list = views.value ?? const <SavedView>[];
            if (list.isEmpty) {
              return [
                PopupMenuItem<SavedView>(
                  enabled: false,
                  child: Text(l10n.p2NoSavedViews, style: ctx.type.body),
                ),
              ];
            }
            return [
              for (final view in list)
                PopupMenuItem<SavedView>(
                  value: view,
                  child: Row(
                    children: [
                      Icon(
                        view.layout == ViewLayout.board
                            ? Icons.view_column_outlined
                            : Icons.view_list_outlined,
                        size: 15,
                        color: ctx.colors.textSecondary,
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(child: Text(view.name, style: ctx.type.body)),
                      IconButton(
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 15),
                        tooltip: l10n.p2DeleteView,
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await ref
                              .read(boardsRepositoryProvider)
                              .deleteSavedView(view.id);
                          ref.invalidate(savedViewsProvider(module));
                        },
                      ),
                    ],
                  ),
                ),
            ];
          },
          child: Chip(
            avatar: const Icon(Icons.bookmark_border_rounded, size: 15),
            label: Text(l10n.p2SavedViews),
                      ),
        ),
        AppButton(
          label: l10n.p2SaveView,
          variant: AppButtonVariant.ghost,
          icon: Icons.bookmark_add_outlined,
          onPressed: () => _saveDialog(context, ref),
        ),
        ...extra,
      ],
    );
  }

  Future<void> _saveDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p2SaveView, style: ctx.type.sectionTitle),
        content: AppTextField(
          label: l10n.p2ViewName,
          controller: controller,
          autofocus: true,
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: l10n.save,
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    final res = await ref.read(boardsRepositoryProvider).createSavedView(
          SavedView(
            name: name,
            module: module,
            layout: layout,
            groupBy: groupBy,
            filter: filter,
          ),
        );
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(savedViewsProvider(module));
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.p2MoveFailed)),
      );
    }
  }
}

/// Smart-filter chips (35): single-select saved boolean queries.
class SmartFilterChips extends StatelessWidget {
  const SmartFilterChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.filters = SmartFilter.presets,
  });

  final String? selected;
  final ValueChanged<SmartFilter?> onChanged;
  final List<SmartFilter> filters;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: Space.xs,
      runSpacing: Space.xs,
      children: [
        ChoiceChip(
          label: Text(l10n.p2All),
          selected: selected == null,
          onSelected: (_) => onChanged(null),
                  ),
        for (final filter in filters)
          ChoiceChip(
            label: Text(smartFilterLabel(l10n, filter.key)),
            selected: selected == filter.key,
            onSelected: (on) => onChanged(on ? filter : null),
                      ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Charts (22) + sparkline (25)
// ---------------------------------------------------------------------------

class SparklineChart extends StatelessWidget {
  const SparklineChart({super.key, required this.values, this.height = 36});

  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(height: height);
    final c = context.colors;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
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
              color: c.accent,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: c.accent.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Line chart over a dated series; x labels are Jalali month/day.
class SeriesLineChart extends StatelessWidget {
  const SeriesLineChart({
    super.key,
    required this.points,
    this.height = 220,
    this.showIncomeExpenses = false,
  });

  final List<SeriesPoint> points;
  final double height;
  final bool showIncomeExpenses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
            child: Text(l10n.p2NoChartData, style: context.type.caption)),
      );
    }
    List<FlSpot> spots(double? Function(SeriesPoint) pick) => [
          for (var i = 0; i < points.length; i++)
            FlSpot(i.toDouble(), pick(points[i]) ?? 0),
        ];
    LineChartBarData bar(List<FlSpot> s, Color color) => LineChartBarData(
          spots: s,
          isCurved: true,
          barWidth: 2,
          color: color,
          dotData: const FlDotData(show: false),
          belowBarData:
              BarAreaData(show: true, color: color.withValues(alpha: 0.10)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showIncomeExpenses)
          Wrap(
            spacing: Space.md,
            children: [
              _LegendDot(color: c.success, label: l10n.p2Income),
              _LegendDot(color: c.error, label: l10n.p2Expenses),
              _LegendDot(color: c.accent, label: l10n.p2Net),
            ],
          ),
        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: c.divider, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 56,
                    getTitlesWidget: (value, meta) => Text(
                      _compactNumber(value, locale),
                      style: context.type.caption,
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: (points.length / 6).ceilToDouble().clamp(1, 999),
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= points.length) {
                        return const SizedBox.shrink();
                      }
                      final point = points[i];
                      final label = point.date != null
                          ? formatAppMonthDay(point.date!, locale)
                          : point.label;
                      return Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: Text(label, style: context.type.caption),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: showIncomeExpenses
                  ? [
                      bar(spots((p) => p.income), c.success),
                      bar(spots((p) => p.expenses), c.error),
                      bar(spots((p) => p.net ?? p.value), c.accent),
                    ]
                  : [bar(spots((p) => p.value), c.accent)],
            ),
          ),
        ),
      ],
    );
  }
}

/// Bar chart for spend-by-category / spend-by-project (Rial values).
class CategoryBarChart extends StatelessWidget {
  const CategoryBarChart({super.key, required this.points, this.height = 220});

  final List<SeriesPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
            child: Text(l10n.p2NoChartData, style: context.type.caption)),
      );
    }
    final sorted = [...points]..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(10).toList();
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: c.divider, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                getTitlesWidget: (value, meta) => Text(
                  _compactNumber(value, locale),
                  style: context.type.caption,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= top.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: SizedBox(
                      width: 64,
                      child: Text(
                        top[i].label,
                        style: context.type.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < top.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: top[i].value,
                    width: 18,
                    color:
                        AppColors.chartSeries[i % AppColors.chartSeries.length],
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: Space.xs),
        Text(label, style: context.type.caption),
      ],
    );
  }
}

String _compactNumber(double value, String locale) {
  final abs = value.abs();
  final String body;
  if (abs >= 1000000000) {
    body = '${(value / 1000000000).toStringAsFixed(1)}B';
  } else if (abs >= 1000000) {
    body = '${(value / 1000000).toStringAsFixed(1)}M';
  } else if (abs >= 1000) {
    body = '${(value / 1000).toStringAsFixed(0)}K';
  } else {
    body = value.toStringAsFixed(0);
  }
  return isFaLocale(locale) ? toFaDigits(body) : body;
}

// ---------------------------------------------------------------------------
// KPI card (25) + money strip (10)
// ---------------------------------------------------------------------------

class KpiCard extends StatelessWidget {
  const KpiCard({super.key, required this.kpi, this.onTap});

  final Kpi kpi;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isMoney = kpi.currency != null;
    final valueText = isMoney
        ? formatMoney(kpi.value, kpi.currency, locale, unknown: kpi.value)
        : (isFaLocale(locale) ? toFaDigits(kpi.value) : kpi.value);
    final delta = kpi.delta;
    final deltaGood = delta == null ? null : (delta >= 0) == kpi.positiveIsGood;
    return AppPanel(
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.allMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              kpi.label.isEmpty ? kpi.key : kpi.label,
              style: t.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: Space.xs),
            Text(
              valueText,
              style: t.numericLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (delta != null || kpi.deltaLabel != null) ...[
              const SizedBox(height: Space.xs),
              Row(
                children: [
                  Icon(
                    (delta ?? 0) >= 0
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 13,
                    color: deltaGood == true ? c.success : c.error,
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      kpi.deltaLabel ??
                          '${delta!.abs().toStringAsFixed(1)}% ${l10n.p2KpiDelta}',
                      style: t.caption.copyWith(
                        color: deltaGood == true ? c.success : c.error,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Space.sm),
            SparklineChart(values: kpi.sparkline),
          ],
        ),
      ),
    );
  }
}

/// Spent vs budget in Rial (feature 10) for project/goal/person cards.
class MoneyStrip extends StatelessWidget {
  const MoneyStrip({
    super.key,
    this.spent,
    this.budget,
    this.currency,
  });

  final String? spent;
  final String? budget;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    if (spent == null && budget == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final spentNum = double.tryParse(spent ?? '');
    final budgetNum = double.tryParse(budget ?? '');
    final fraction = (spentNum != null && budgetNum != null && budgetNum > 0)
        ? (spentNum / budgetNum).clamp(0.0, 1.0).toDouble()
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: Space.md,
          children: [
            if (spent != null)
              Text(
                '${l10n.p2MoneySpent}: ${formatMoney(spent, currency, locale, unknown: spent!)}',
                style: t.caption,
              ),
            if (budget != null)
              Text(
                '${l10n.p2MoneyBudget}: ${formatMoney(budget, currency, locale, unknown: budget!)}',
                style: t.caption,
              ),
          ],
        ),
        if (fraction != null) ...[
          const SizedBox(height: Space.xs),
          LinearProgressIndicator(
            value: fraction,
            minHeight: 5,
            borderRadius: Radii.allFull,
            backgroundColor: c.border,
            color: fraction >= 1 ? c.error : c.accent,
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Habit heatmap — Jalali year (21)
// ---------------------------------------------------------------------------

/// 12 Jalali month rows × day cells for [jalaliYear]; intensity by count.
/// Streak + strength render beside it in [HabitHeatmapPanel].
class JalaliYearHeatmap extends StatelessWidget {
  const JalaliYearHeatmap({
    super.key,
    required this.heatmap,
    required this.jalaliYear,
  });

  final HabitHeatmap heatmap;
  final int jalaliYear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final counts = heatmap.countByDate;
    final maxCount = counts.values.fold<int>(1, (a, b) => b > a ? b : a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var month = 1; month <= 12; month++) ...[
          Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  jalaliMonthNamesFa[month - 1],
                  style: t.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                child: Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  children: [
                    for (var day = 1;
                        day <= jalaliMonthLength(jalaliYear, month);
                        day++)
                      Builder(builder: (context) {
                        final date =
                            JalaliDate(jalaliYear, month, day).toDateTime();
                        final key =
                            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                        final count = counts[key] ?? 0;
                        final step = count == 0
                            ? 0
                            : 1 + ((count / maxCount) * 3.99).floor().clamp(0, 3);
                        final isTodayCell = JalaliDate.fromDateTime(DateTime.now()) ==
                            JalaliDate(jalaliYear, month, day);
                        return Tooltip(
                          message:
                              '${jalaliMonthNamesFa[month - 1]} $day: $count',
                          child: Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              color: c.heatmap[step],
                              borderRadius: BorderRadius.circular(3),
                              border: isTodayCell
                                  ? Border.all(color: c.threadBright, width: 1.6)
                                  : null,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
        ],
      ],
    );
  }
}

class HabitHeatmapPanel extends StatelessWidget {
  const HabitHeatmapPanel({
    super.key,
    required this.title,
    required this.heatmap,
    this.jalaliYear,
  });

  final String title;
  final HabitHeatmap heatmap;
  final int? jalaliYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final year = jalaliYear ?? JalaliDate.fromDateTime(DateTime.now()).year;
    final strength = heatmap.strength ?? habitStrength(heatmap.days);
    return AppPanel(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: Space.lg,
            runSpacing: Space.sm,
            children: [
              Text(
                '${l10n.p2Streak}: ${formatAppCount(heatmap.streak, locale)} ${l10n.p2Days}',
                style: t.body.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${l10n.p2Strength}: ${formatAppCount((strength * 100).round(), locale)}%',
                style: t.body.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${l10n.p2Heatmap} ${formatAppCount(year, locale)}',
                style: t.caption,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          LinearProgressIndicator(
            value: strength.clamp(0.0, 1.0).toDouble(),
            minHeight: 6,
            borderRadius: Radii.allFull,
          ),
          const SizedBox(height: Space.md),
          JalaliYearHeatmap(heatmap: heatmap, jalaliYear: year),
        ],
      ),
    );
  }
}
