import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../app/widgets/orbit_composer.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../habits/data/habits_repository.dart';
import '../../planner/presentation/tasks_controller.dart';
import '../domain/relations.dart';
import 'area_widgets.dart';
import 'direct_add.dart';
import 'related_panel.dart';
import 'relations_labels.dart';
import 'relations_providers.dart';

/// Rich Area room: identity header, explained pulse, next action +
/// attention, KPI strip, charts (12-week activity, 6 Jalali-month
/// money, task completion, distribution, habit heatmap) and lenses
/// (overview / work / money / life / timeline) with direct add scoped
/// to this area. Everything renders real aggregate data; empty
/// sections teach exactly one action. No seeded content, ever.
class AreaRoomPage extends ConsumerStatefulWidget {
  const AreaRoomPage({super.key, required this.areaId, required this.onEdit});

  final String areaId;
  final void Function(Area area) onEdit;

  @override
  ConsumerState<AreaRoomPage> createState() => _AreaRoomPageState();
}

class _AreaRoomPageState extends ConsumerState<AreaRoomPage> {
  int _lens = 0;

  void _refresh() {
    ref.invalidate(areaAggregateProvider(widget.areaId));
    ref.invalidate(areaProvider(widget.areaId));
    ref.invalidate(areasProvider);
  }

  Future<void> _add(OrbitKind kind, Area area) async {
    await showOrbitComposer(
      context,
      ref,
      initialKind: kind,
      orbitContext: OrbitContext(areaId: area.id, label: area.name),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final areaAsync = ref.watch(areaProvider(widget.areaId));
    final aggregate = ref.watch(areaAggregateProvider(widget.areaId));
    final entities = ref.watch(areaEntitiesProvider(widget.areaId));
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.areasBack,
            icon: Icons.arrow_back_rounded,
            variant: AppButtonVariant.ghost,
            onPressed: () {
              try {
                GoRouter.of(context).go('/areas');
              } on Object {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ),
        const SizedBox(height: Space.sm),
        Expanded(
          child: AsyncRegion<Area>(
            value: areaAsync,
            loading: const SkeletonRows(rows: 8),
            onRetry: () => ref.invalidate(areaProvider(widget.areaId)),
            builder: (area) {
              final agg = aggregate.value ??
                  AreaAggregate.fromEntities(area, entities.value ?? const []);
              final dash = agg.dashboard;
              return RefreshIndicator(
                onRefresh: () async => _refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _RoomHeader(
                      area: area,
                      dash: dash,
                      locale: locale,
                      onEdit: () => widget.onEdit(area),
                      onArchiveToggle: () => _toggleArchive(area),
                    ),
                    const SizedBox(height: Space.md),
                    _AddBar(
                        area: area,
                        onAdd: _add,
                        onNote: () async {
                          await showDirectAddNote(context, ref,
                              areaId: area.id,
                              parentType: EntityTypes.area,
                              parentId: area.id);
                          if (mounted) _refresh();
                        }),
                    const SizedBox(height: Space.lg),
                    _LensBar(
                      index: _lens,
                      onChanged: (i) => setState(() => _lens = i),
                    ),
                    const SizedBox(height: Space.lg),
                    ..._lensBody(area, agg, dash, locale),
                    const SizedBox(height: Space.xl),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _toggleArchive(Area area) async {
    final l10n = AppLocalizations.of(context);
    final res = await ref
        .read(relationsRepositoryProvider)
        .updateArea(area.id, {'archived': !area.archived});
    if (!mounted) return;
    if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(localizedErrorMessage(l10n, res.errorOrNull!))));
      return;
    }
    _refresh();
  }

  List<Widget> _lensBody(
      Area area, AreaAggregate agg, AreaDashboard? dash, String locale) {
    return switch (_lens) {
      1 => _workLens(area, agg, dash, locale),
      2 => _moneyLens(area, agg, dash, locale),
      3 => _lifeLens(area, agg, dash, locale),
      4 => _timelineLens(area, dash, locale),
      _ => _overviewLens(area, agg, dash, locale),
    };
  }

  // ---------------------------------------------------------------- overview
  List<Widget> _overviewLens(
      Area area, AreaAggregate agg, AreaDashboard? dash, String locale) {
    final l10n = AppLocalizations.of(context);
    return [
      if (dash?.nextAction != null) ...[
        _NextActionCard(action: dash!.nextAction!, locale: locale),
        const SizedBox(height: Space.lg),
      ],
      _KpiStrip(dash: dash, agg: agg, locale: locale),
      const SizedBox(height: Space.lg),
      _responsivePair(
        _AttentionPanel(dash: dash, locale: locale),
        _PulsePanel(dash: dash),
      ),
      const SizedBox(height: Space.lg),
      _responsivePair(
        AppPanel(
          title: l10n.areaChartActivity,
          child: _WeeklyBars(
            values: [for (final w in dash?.weekly ?? const []) w.$2],
            labels: [
              for (final w in dash?.weekly ?? const [])
                formatAppMonthDay(w.$1, locale)
            ],
          ),
        ),
        AppPanel(
          title: l10n.areaChartDistribution,
          child: _DistributionDonut(
              distribution: dash?.distribution ?? agg.counts),
        ),
      ),
      const SizedBox(height: Space.lg),
      _responsivePair(
        AppPanel(
          title: l10n.areaChartFinance,
          child: _FinanceBars(months: dash?.financeMonths ?? const []),
        ),
        AppPanel(
          title: l10n.areaChartTasks,
          child: _WeeklyBars(
            values: [for (final w in dash?.weekly ?? const []) w.$3],
            labels: [
              for (final w in dash?.weekly ?? const [])
                formatAppMonthDay(w.$1, locale)
            ],
            accent: true,
          ),
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------- work
  List<Widget> _workLens(
      Area area, AreaAggregate agg, AreaDashboard? dash, String locale) {
    final l10n = AppLocalizations.of(context);
    return [
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.project),
        addLabel: l10n.areasAddProject,
        onAdd: () => _add(OrbitKind.project, area),
        emptyText: l10n.areaEmptyProjects,
        isEmpty:
            (dash?.projects.isEmpty ?? agg.of(EntityTypes.project).isEmpty),
        child: Column(children: [
          for (final p in dash?.projects ?? const [])
            _ProjectRow(row: p, locale: locale),
          if (dash == null)
            for (final item in agg.of(EntityTypes.project))
              EntityRefTile(entity: item.ref),
        ]),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.goal),
        addLabel: l10n.areasAddGoal,
        onAdd: () => _add(OrbitKind.goal, area),
        emptyText: l10n.areaEmptyGoals,
        isEmpty: (dash?.goals.isEmpty ?? agg.of(EntityTypes.goal).isEmpty),
        child: Column(children: [
          for (final g in dash?.goals ?? const [])
            _GoalRow(row: g, locale: locale),
          if (dash == null)
            for (final item in agg.of(EntityTypes.goal))
              EntityRefTile(entity: item.ref),
        ]),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: l10n.areaTasksBoard,
        addLabel: l10n.areasAddTask,
        onAdd: () => _add(OrbitKind.task, area),
        emptyText: l10n.areaEmptyTasks,
        isEmpty: (dash?.openTasks.isEmpty ?? agg.of(EntityTypes.task).isEmpty),
        child: Column(children: [
          for (final t in dash?.openTasks ?? const [])
            _TaskRow(row: t, locale: locale, onDone: _refresh),
          if (dash == null)
            for (final item in agg.of(EntityTypes.task))
              EntityRefTile(entity: item.ref),
        ]),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.event),
        addLabel: l10n.areasAddTask,
        onAdd: () => _add(OrbitKind.event, area),
        emptyText: l10n.areaEmptyEvents,
        isEmpty: (dash?.events.isEmpty ?? agg.of(EntityTypes.event).isEmpty),
        child: Column(children: [
          for (final e in dash?.events ?? const [])
            EntityRefTile(
              entity: EntityRef(
                type: EntityTypes.event,
                id: '${e['id']}',
                title: '${e['title']}',
                subtitle: [
                  if (e['start'] != null)
                    formatAppDateTime(
                        DateTime.parse('${e['start']}').toLocal(), locale),
                  if ('${e['location'] ?? ''}'.isNotEmpty) '${e['location']}',
                ].join(' · '),
              ),
            ),
        ]),
      ),
    ];
  }

  // ---------------------------------------------------------------- money
  List<Widget> _moneyLens(
      Area area, AreaAggregate agg, AreaDashboard? dash, String locale) {
    final l10n = AppLocalizations.of(context);
    final currency = agg.currencyCode ?? defaultCurrencyCode;
    String money(String? v) =>
        formatMoney(v, currency, locale, unknown: v ?? '—');
    final income = double.tryParse(dash?.kpiString('month_income') ?? '') ?? 0;
    final expense =
        double.tryParse(dash?.kpiString('month_expense') ?? '') ?? 0;
    final pressure = dash?.kpiDouble('budget_pressure_percent');
    return [
      AppPanel(
        title: l10n.areaMoneyRiver,
        actions: [
          AppButton(
            label: l10n.areasAddTransaction,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _add(OrbitKind.expense, area),
          ),
        ],
        child: !agg.hasFinance && income == 0 && expense == 0
            ? _EmptyLine(text: l10n.areaEmptyFinance)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MoneyRiver(income: income, expense: expense),
                  const SizedBox(height: Space.md),
                  Wrap(spacing: Space.xl, runSpacing: Space.md, children: [
                    _Stat(
                        label: l10n.areaIncomeMonth,
                        value: money(
                            dash?.kpiString('month_income') ?? agg.income)),
                    _Stat(
                        label: l10n.areaExpenseMonth,
                        value: money(
                            dash?.kpiString('month_expense') ?? agg.expense)),
                    _Stat(
                        label: l10n.areaKpiMonthNet,
                        value:
                            money(dash?.kpiString('month_net') ?? agg.balance)),
                    _Stat(
                        label: l10n.areasBudget,
                        value: money(
                            dash?.kpiString('budget_total') ?? agg.budget)),
                  ]),
                  if (pressure != null) ...[
                    const SizedBox(height: Space.md),
                    Text(
                        '${l10n.areaBudgetPressure} · ${pressure.toStringAsFixed(0)}%',
                        style: context.type.caption),
                    const SizedBox(height: Space.xs),
                    _ProgressBar(
                      fraction: (pressure / 100).clamp(0, 1).toDouble(),
                      danger: pressure >= 100,
                      warning: pressure >= 80,
                    ),
                  ],
                ],
              ),
      ),
      const SizedBox(height: Space.lg),
      AppPanel(
        title: l10n.areaChartFinance,
        child: _FinanceBars(months: dash?.financeMonths ?? const []),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: l10n.areaEnvelopeProgress,
        addLabel: l10n.areasAddTransaction,
        onAdd: () => _add(OrbitKind.expense, area),
        emptyText: l10n.areaEmptyFinance,
        isEmpty:
            (dash?.envelopes.isEmpty ?? agg.of(EntityTypes.envelope).isEmpty),
        child: Column(children: [
          for (final e in dash?.envelopes ?? const [])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('${e['title']}', style: context.type.body)),
                    Text(
                        '${money('${e['balance']}')} / ${money('${e['target']}')}',
                        style: context.type.numeric),
                  ]),
                  const SizedBox(height: Space.xs),
                  _ProgressBar(
                      fraction: (((e['progress_percent'] as num?) ?? 0) / 100)
                          .clamp(0, 1)
                          .toDouble()),
                ],
              ),
            ),
        ]),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.transaction),
        addLabel: l10n.areasAddTransaction,
        onAdd: () => _add(OrbitKind.expense, area),
        emptyText: l10n.areaEmptyFinance,
        isEmpty: agg.of(EntityTypes.transaction).isEmpty,
        child: Column(children: [
          for (final item in agg.of(EntityTypes.transaction))
            EntityRefTile(
              entity: EntityRef(
                type: item.type,
                id: item.id,
                title: item.title,
                subtitle: [
                  if (item.status != null) item.status!,
                  if (item.date != null) formatAppDate(item.date!, locale),
                  if (item.amount != null)
                    formatMoney(item.amount, item.currencyCode, locale,
                        unknown: item.amount!),
                ].join(' · '),
              ),
            ),
        ]),
      ),
    ];
  }

  // ---------------------------------------------------------------- life
  List<Widget> _lifeLens(
      Area area, AreaAggregate agg, AreaDashboard? dash, String locale) {
    final l10n = AppLocalizations.of(context);
    return [
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.habit),
        addLabel: l10n.areasAddHabit,
        onAdd: () => _add(OrbitKind.habit, area),
        emptyText: l10n.areaEmptyHabits,
        isEmpty: (dash?.habits.isEmpty ?? agg.of(EntityTypes.habit).isEmpty),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final h in dash?.habits ?? const [])
              _HabitRow(row: h, onChecked: _refresh),
            if ((dash?.habitHeatmap.length ?? 0) > 0) ...[
              const SizedBox(height: Space.md),
              Text(l10n.areaChartHeatmap, style: context.type.caption),
              const SizedBox(height: Space.sm),
              _Heatmap(days: dash!.habitHeatmap),
            ],
          ],
        ),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.contact),
        addLabel: l10n.areasAddPerson,
        onAdd: () => _add(OrbitKind.person, area),
        emptyText: l10n.areaEmptyPeople,
        isEmpty: (dash?.people.isEmpty ?? agg.of(EntityTypes.contact).isEmpty),
        child: Column(children: [
          for (final p in dash?.people ?? const [])
            _PersonRow(row: p, locale: locale),
          if (dash == null)
            for (final item in agg.of(EntityTypes.contact))
              EntityRefTile(entity: item.ref),
        ]),
      ),
      const SizedBox(height: Space.lg),
      _SectionPanel(
        title: entityTypeLabel(l10n, EntityTypes.note),
        addLabel: l10n.areasAddNote,
        onAdd: () async {
          await showDirectAddNote(context, ref,
              areaId: area.id, parentType: EntityTypes.area, parentId: area.id);
          if (mounted) _refresh();
        },
        emptyText: l10n.areaEmptyNotes,
        isEmpty: agg.of(EntityTypes.note).isEmpty,
        child: Column(children: [
          for (final item in agg.of(EntityTypes.note))
            EntityRefTile(entity: item.ref),
        ]),
      ),
    ];
  }

  // ---------------------------------------------------------------- timeline
  List<Widget> _timelineLens(Area area, AreaDashboard? dash, String locale) {
    final l10n = AppLocalizations.of(context);
    return [
      AppPanel(
        title: l10n.areaLensTimeline,
        child: (dash?.timeline.isEmpty ?? true)
            ? _EmptyLine(text: l10n.areaEmptyTimeline)
            : Column(children: [
                for (final ev in dash!.timeline)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(entityTypeIcon(ev.entityType),
                        size: 18, color: context.colors.textSecondary),
                    title: Text(ev.title.isEmpty ? ev.verb : ev.title,
                        style: context.type.body),
                    subtitle: Text(
                      [
                        ev.verb.replaceAll('_', ' '),
                        if (ev.createdAt != null)
                          formatAppDateTime(ev.createdAt!.toLocal(), locale),
                      ].join(' · '),
                      style: context.type.caption,
                    ),
                  ),
              ]),
      ),
      const SizedBox(height: Space.lg),
      RelationsSection(entityType: EntityTypes.area, entityId: area.id),
    ];
  }

  Widget _responsivePair(Widget a, Widget b) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 900) {
        return Column(children: [a, const SizedBox(height: Space.lg), b]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: Space.lg),
          Expanded(child: b),
        ],
      );
    });
  }
}

// ===========================================================================
// Header / add bar / lenses
// ===========================================================================

class _RoomHeader extends StatelessWidget {
  const _RoomHeader({
    required this.area,
    required this.dash,
    required this.locale,
    required this.onEdit,
    required this.onArchiveToggle,
  });
  final Area area;
  final AreaDashboard? dash;
  final String locale;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final jewel = c.jewelFor(area.color.isEmpty ? area.name : area.color);
    return Container(
      decoration: BoxDecoration(
        borderRadius: Radii.allLg,
        gradient: LinearGradient(
          colors: [c.jewelSoft(jewel), c.surface],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.all(Space.xl),
      child: Wrap(
        spacing: Space.xl,
        runSpacing: Space.lg,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AreaIconDisc(area: area, size: 64),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(area.name, style: t.pageTitle),
                if (area.description.isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(area.description, style: t.bodySecondary),
                ],
                const SizedBox(height: Space.sm),
                Wrap(spacing: Space.xs, runSpacing: Space.xs, children: [
                  if (area.archived)
                    AppBadge(
                        label: l10n.areasArchived, tone: BadgeTone.warning),
                  if (dash?.sharePercent != null)
                    AppBadge(
                      label: l10n.areaRoomShare(
                          dash!.sharePercent!.toStringAsFixed(0)),
                      tone: BadgeTone.accent,
                      icon: Icons.pie_chart_outline_rounded,
                    ),
                  if (area.createdAt != null)
                    AppBadge(
                      label: l10n.areaRoomCreated(
                          formatAppDate(area.createdAt!.toLocal(), locale)),
                      tone: BadgeTone.neutral,
                      icon: Icons.calendar_today_outlined,
                    ),
                ]),
              ],
            ),
          ),
          _PulseRing(dash: dash, color: jewel),
          Column(mainAxisSize: MainAxisSize.min, children: [
            AppButton(
              label: l10n.areasEdit,
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: onEdit,
            ),
            const SizedBox(height: Space.sm),
            AppButton(
              label: area.archived ? l10n.areaUnarchive : l10n.areaArchive,
              icon: Icons.archive_outlined,
              variant: AppButtonVariant.ghost,
              onPressed: onArchiveToggle,
            ),
          ]),
        ],
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  const _PulseRing({required this.dash, required this.color});
  final AreaDashboard? dash;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final score = dash?.pulseScore;
    final label = switch (dash?.pulseLabel) {
      'thriving' => l10n.areaPulseThriving,
      'steady' => l10n.areaPulseSteady,
      'strained' => l10n.areaPulseStrained,
      'critical' => l10n.areaPulseCritical,
      _ => l10n.areaRoomPulse,
    };
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 84,
        height: 84,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: score == null ? 0 : score / 100,
              strokeWidth: 7,
              color: color,
              backgroundColor: context.colors.surfaceSunken,
            ),
          ),
          Text(score?.toString() ?? '—', style: t.numericLarge),
        ]),
      ),
      const SizedBox(height: Space.xs),
      Text('${l10n.areaRoomPulse} · $label', style: t.caption),
    ]);
  }
}

class _AddBar extends StatelessWidget {
  const _AddBar(
      {required this.area, required this.onAdd, required this.onNote});
  final Area area;
  final Future<void> Function(OrbitKind, Area) onAdd;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget btn(String label, IconData icon, OrbitKind kind) => AppButton(
          label: label,
          icon: icon,
          variant: AppButtonVariant.secondary,
          onPressed: () => onAdd(kind, area),
        );
    return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
      btn(l10n.areasAddTask, Icons.check_circle_outline_rounded,
          OrbitKind.task),
      btn(l10n.areasAddProject, Icons.account_tree_outlined, OrbitKind.project),
      btn(l10n.areasAddGoal, Icons.flag_outlined, OrbitKind.goal),
      btn(l10n.areasAddTransaction, Icons.account_balance_wallet_outlined,
          OrbitKind.expense),
      btn(l10n.areasAddHabit, Icons.repeat_rounded, OrbitKind.habit),
      btn(l10n.areasAddPerson, Icons.person_add_alt_1_rounded,
          OrbitKind.person),
      AppButton(
        label: l10n.areasAddNote,
        icon: Icons.sticky_note_2_outlined,
        variant: AppButtonVariant.secondary,
        onPressed: onNote,
      ),
    ]);
  }
}

class _LensBar extends StatelessWidget {
  const _LensBar({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [
      l10n.areaLensOverview,
      l10n.areaLensWork,
      l10n.areaLensMoney,
      l10n.areaLensLife,
      l10n.areaLensTimeline,
    ];
    final c = context.colors;
    return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
      for (var i = 0; i < labels.length; i++)
        ChoiceChip(
          label: Text(labels[i]),
          selected: index == i,
          onSelected: (_) => onChanged(i),
          selectedColor: c.accentSubtle,
          side: BorderSide(color: index == i ? c.accent : c.border),
          showCheckmark: false,
        ),
    ]);
  }
}

// ===========================================================================
// Overview widgets
// ===========================================================================

class _NextActionCard extends StatelessWidget {
  const _NextActionCard({required this.action, required this.locale});
  final AreaAttention action;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AppPanel(
      threadColor: c.thread,
      child: Row(children: [
        Icon(Icons.bolt_rounded, color: c.thread, size: 28),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.areaRoomNext, style: context.type.caption),
              Text(action.title, style: context.type.heading),
              Text(_attentionSubtitle(l10n, action, locale),
                  style: context.type.bodySecondary),
            ],
          ),
        ),
        AppBadge(
          label: _attentionKindLabel(l10n, action.kind),
          tone: action.severity == 'high' ? BadgeTone.error : BadgeTone.warning,
        ),
      ]),
    );
  }
}

String _attentionKindLabel(AppLocalizations l10n, String kind) =>
    switch (kind) {
      'overdue_task' => l10n.areaAttOverdue,
      'deadline_soon' => l10n.areaAttDeadline,
      'stalled_project' => l10n.areaAttStalled,
      'budget_pressure' => l10n.areaAttBudget,
      'stale_contact' => l10n.areaAttStaleContact,
      'kr_checkin' => l10n.areaAttKr,
      'task_due_today' => l10n.areaAttDueToday,
      _ => kind,
    };

String _attentionSubtitle(
    AppLocalizations l10n, AreaAttention a, String locale) {
  final parts = <String>[_attentionKindLabel(l10n, a.kind)];
  if (a.date != null) parts.add(formatAppDate(a.date!.toLocal(), locale));
  if (a.value != null) {
    parts.add(a.kind == 'budget_pressure'
        ? '${a.value!.toStringAsFixed(0)}%'
        : a.kind == 'deadline_soon'
            ? l10n.areaDaysLeft('${a.value!.toInt()}')
            : l10n.areaDaysAgo('${a.value!.toInt()}'));
  }
  return parts.join(' · ');
}

class _AttentionPanel extends StatelessWidget {
  const _AttentionPanel({required this.dash, required this.locale});
  final AreaDashboard? dash;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = dash?.attention ?? const <AreaAttention>[];
    return AppPanel(
      title: l10n.areaRoomAttention,
      child: items.isEmpty
          ? _EmptyLine(text: l10n.areaRoomAllClear)
          : Column(children: [
              for (final a in items)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    a.severity == 'high'
                        ? Icons.error_outline_rounded
                        : a.severity == 'medium'
                            ? Icons.schedule_rounded
                            : Icons.info_outline_rounded,
                    color: a.severity == 'high'
                        ? context.colors.error
                        : context.colors.warning,
                    size: 20,
                  ),
                  title: Text(a.title, style: context.type.body),
                  subtitle: Text(_attentionSubtitle(l10n, a, locale),
                      style: context.type.caption),
                ),
            ]),
    );
  }
}

class _PulsePanel extends StatelessWidget {
  const _PulsePanel({required this.dash});
  final AreaDashboard? dash;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String codeLabel(String code) => switch (code) {
          'tasks' => l10n.areaPulseTasks,
          'projects' => l10n.areaPulseProjects,
          'goals' => l10n.areaPulseGoals,
          'habits' => l10n.areaPulseHabits,
          'budget' => l10n.areaPulseBudget,
          _ => code,
        };
    final components = dash?.pulseComponents ?? const [];
    return AppPanel(
      title: l10n.areaRoomPulse,
      child: components.isEmpty
          ? _EmptyLine(text: l10n.areaPulseNone)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (code, score, _) in components) ...[
                  Row(children: [
                    Expanded(
                        child: Text(codeLabel(code), style: context.type.body)),
                    Text(score.toStringAsFixed(0), style: context.type.numeric),
                  ]),
                  const SizedBox(height: Space.xs),
                  _ProgressBar(
                    fraction: (score / 100).clamp(0, 1).toDouble(),
                    danger: score < 40,
                    warning: score < 60,
                  ),
                  const SizedBox(height: Space.md),
                ],
              ],
            ),
    );
  }
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip(
      {required this.dash, required this.agg, required this.locale});
  final AreaDashboard? dash;
  final AreaAggregate agg;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currency = agg.currencyCode ?? defaultCurrencyCode;
    final goalsPct = dash?.kpiDouble('goals_progress_percent');
    final kpis = <(String, String, IconData)>[
      (
        l10n.areaKpiProjects,
        '${dash?.kpiInt('active_projects') ?? 0}',
        Icons.account_tree_outlined
      ),
      (
        l10n.areaKpiOpenTasks,
        '${dash?.kpiInt('open_tasks') ?? 0}',
        Icons.check_circle_outline_rounded
      ),
      (
        l10n.areaKpiOverdue,
        '${dash?.kpiInt('overdue_tasks') ?? 0}',
        Icons.error_outline_rounded
      ),
      (
        l10n.areaKpiDueToday,
        '${dash?.kpiInt('due_today_tasks') ?? 0}',
        Icons.today_outlined
      ),
      (
        l10n.areaKpiGoals,
        goalsPct == null ? '—' : '${goalsPct.toStringAsFixed(0)}%',
        Icons.flag_outlined
      ),
      (
        l10n.areaKpiHabits,
        '${dash?.kpiInt('habits_done_today') ?? 0}/${dash?.kpiInt('habits_total') ?? 0}',
        Icons.repeat_rounded
      ),
      (
        l10n.areaKpiMonthNet,
        formatMoney(
            dash?.kpiString('month_net') ?? agg.balance, currency, locale,
            unknown: '—'),
        Icons.account_balance_wallet_outlined
      ),
      (
        l10n.areaKpiPeople,
        '${dash?.kpiInt('people_total') ?? 0}',
        Icons.people_outline_rounded
      ),
      (
        l10n.areaKpiNotes,
        '${dash?.kpiInt('notes_total') ?? 0}',
        Icons.sticky_note_2_outlined
      ),
      (
        l10n.areaKpiEvents,
        '${dash?.kpiInt('upcoming_events') ?? 0}',
        Icons.event_outlined
      ),
    ];
    return AppPanel(
      title: l10n.areaRoomKpis,
      child: LayoutBuilder(builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1100
            ? 5
            : constraints.maxWidth >= 700
                ? 3
                : 2;
        final width = (constraints.maxWidth - Space.lg * (cols - 1)) / cols;
        return Wrap(
          spacing: Space.lg,
          runSpacing: Space.lg,
          children: [
            for (final (label, value, icon) in kpis)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 18, color: context.colors.accentText),
                    const SizedBox(height: Space.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(value, style: context.type.numericLarge),
                    ),
                    Text(label, style: context.type.caption),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}

// ===========================================================================
// Rows
// ===========================================================================

class _SectionPanel extends StatelessWidget {
  const _SectionPanel({
    required this.title,
    required this.addLabel,
    required this.onAdd,
    required this.emptyText,
    required this.isEmpty,
    required this.child,
  });
  final String title;
  final String addLabel;
  final VoidCallback onAdd;
  final String emptyText;
  final bool isEmpty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      title: title,
      actions: [
        AppButton(
          label: addLabel,
          icon: Icons.add_rounded,
          variant: AppButtonVariant.ghost,
          onPressed: onAdd,
        ),
      ],
      child: isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _EmptyLine(text: emptyText),
                const SizedBox(height: Space.sm),
                AppButton(
                  label: addLabel,
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: onAdd,
                ),
              ],
            )
          : child,
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.type.bodySecondary);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: context.type.caption),
          const SizedBox(height: 2),
          Text(value, style: context.type.numeric),
        ],
      );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar(
      {required this.fraction, this.danger = false, this.warning = false});
  final double fraction;
  final bool danger;
  final bool warning;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: Radii.allFull,
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 7,
        color: danger
            ? c.error
            : warning
                ? c.warning
                : c.accent,
        backgroundColor: c.surfaceSunken,
      ),
    );
  }
}

void _openEntity(BuildContext context, String type, String id) {
  final route = switch (type) {
    EntityTypes.project => '/projects/$id',
    EntityTypes.goal => '/goals/$id',
    EntityTypes.contact => '/people/$id',
    _ => null,
  };
  if (route == null) return;
  try {
    GoRouter.of(context).push(route);
  } on Object {
    // No router in this subtree (tests).
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({required this.row, required this.locale});
  final Map<String, dynamic> row;
  final String locale;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pct = (row['progress_percent'] as num?)?.toDouble() ?? 0;
    final health = '${row['health'] ?? ''}';
    return InkWell(
      onTap: () => _openEntity(context, EntityTypes.project, '${row['id']}'),
      borderRadius: Radii.allSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                  child: Text('${row['title']}', style: context.type.body)),
              AppBadge(
                label: switch (health) {
                  'stalled' => l10n.areaStalledBadge('${row['idle_days']}'),
                  'at_risk' => l10n.areaHealthAtRisk,
                  'done' => l10n.areaHealthDone,
                  _ => l10n.areaHealthOnTrack,
                },
                tone: health == 'stalled' || health == 'at_risk'
                    ? BadgeTone.warning
                    : BadgeTone.success,
              ),
              const SizedBox(width: Space.sm),
              Text('${pct.toStringAsFixed(0)}%', style: context.type.numeric),
            ]),
            const SizedBox(height: Space.xs),
            _ProgressBar(fraction: (pct / 100).clamp(0, 1).toDouble()),
            const SizedBox(height: Space.xs),
            Text(
              [
                '${row['tasks_done']}/${row['tasks_total']}',
                if (row['budget'] != null)
                  '${formatMoney('${row['spent']}', '${row['currency_code']}', locale, unknown: '—')} / ${formatMoney('${row['budget']}', '${row['currency_code']}', locale, unknown: '—')}',
                if (row['next_deadline'] != null)
                  formatAppDate(
                      DateTime.parse('${row['next_deadline']}').toLocal(),
                      locale),
              ].join(' · '),
              style: context.type.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.row, required this.locale});
  final Map<String, dynamic> row;
  final String locale;
  @override
  Widget build(BuildContext context) {
    final pct = (row['progress_percent'] as num?)?.toDouble() ?? 0;
    return InkWell(
      onTap: () => _openEntity(context, EntityTypes.goal, '${row['id']}'),
      borderRadius: Radii.allSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.flag_outlined,
                  size: 18, color: context.colors.accentText),
              const SizedBox(width: Space.sm),
              Expanded(
                  child: Text('${row['title']}', style: context.type.body)),
              Text('${pct.toStringAsFixed(0)}%', style: context.type.numeric),
            ]),
            const SizedBox(height: Space.xs),
            _ProgressBar(fraction: (pct / 100).clamp(0, 1).toDouble()),
            const SizedBox(height: Space.xs),
            Text(
              [
                'KR ${row['kr_done']}/${row['kr_total']}',
                if (row['target_date'] != null)
                  formatAppDate(
                      DateTime.parse('${row['target_date']}'), locale),
              ].join(' · '),
              style: context.type.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow(
      {required this.row, required this.locale, required this.onDone});
  final Map<String, dynamic> row;
  final String locale;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overdue = row['overdue'] == true;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: IconButton(
        tooltip: l10n.areaCompleteTask,
        icon: Icon(Icons.radio_button_unchecked_rounded,
            color: overdue ? context.colors.error : context.colors.accentText),
        onPressed: () async {
          final res = await ref
              .read(plannerRepositoryProvider)
              .runTaskAction('${row['id']}', 'complete');
          if (!context.mounted) return;
          if (res.errorOrNull != null) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
                content: Text(localizedErrorMessage(l10n, res.errorOrNull!))));
            return;
          }
          onDone();
        },
      ),
      title: Text('${row['title']}', style: context.type.body),
      subtitle: Text(
        [
          '${row['status']}',
          if (row['due_date'] != null)
            formatAppDate(
                DateTime.parse('${row['due_date']}').toLocal(), locale),
        ].join(' · '),
        style: context.type.caption,
      ),
      trailing: overdue
          ? AppBadge(label: l10n.areaKpiOverdue, tone: BadgeTone.error)
          : null,
    );
  }
}

class _HabitRow extends ConsumerWidget {
  const _HabitRow({required this.row, required this.onChecked});
  final Map<String, dynamic> row;
  final VoidCallback onChecked;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final done = row['done_today'] == true;
    final adherence = (row['adherence_percent'] as num?)?.toDouble() ?? 0;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: IconButton(
        tooltip: l10n.areaHabitDoneToday,
        icon: Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: done ? context.colors.success : context.colors.accentText,
        ),
        onPressed: done
            ? null
            : () async {
                final res = await ref
                    .read(habitsRepositoryProvider)
                    .completeHabit('${row['id']}');
                if (!context.mounted) return;
                if (res.errorOrNull != null) {
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
                      content:
                          Text(localizedErrorMessage(l10n, res.errorOrNull!))));
                  return;
                }
                onChecked();
              },
      ),
      title: Text('${row['title']}', style: context.type.body),
      subtitle: Text(
        '${adherence.toStringAsFixed(0)}% · 🔥 ${row['current_streak']}',
        style: context.type.caption,
      ),
      trailing: done
          ? AppBadge(label: l10n.areaHabitDoneToday, tone: BadgeTone.success)
          : null,
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.row, required this.locale});
  final Map<String, dynamic> row;
  final String locale;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = row['last_contact_at'];
    final promises = (row['open_promises'] as num?)?.toInt() ?? 0;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: context.colors.accentSubtle,
        child: Text(
          ('${row['title']}'.isEmpty ? '?' : '${row['title']}'[0]),
          style: context.type.label,
        ),
      ),
      title: Text('${row['title']}', style: context.type.body),
      subtitle: Text(
        [
          if (last != null)
            l10n.areaLastContact(
                formatAppDate(DateTime.parse('$last').toLocal(), locale))
          else
            l10n.areaNeverContacted,
          if (promises > 0) l10n.areaOpenPromises('$promises'),
        ].join(' · '),
        style: context.type.caption,
      ),
      trailing: row['stale'] == true
          ? AppBadge(label: l10n.areaAttStaleContact, tone: BadgeTone.warning)
          : null,
      onTap: () => _openEntity(context, EntityTypes.contact, '${row['id']}'),
    );
  }
}

// ===========================================================================
// Charts (custom painters, token colors only)
// ===========================================================================

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars(
      {required this.values, required this.labels, this.accent = false});
  final List<int> values;
  final List<String> labels;
  final bool accent;
  @override
  Widget build(BuildContext context) {
    if (values.isEmpty || values.every((v) => v == 0)) {
      return _EmptyLine(text: AppLocalizations.of(context).areaEmptyTimeline);
    }
    final maxV = values.reduce(math.max).toDouble();
    final color = accent ? context.colors.thread : context.colors.accent;
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${values[i]}', style: context.type.caption),
                  const SizedBox(height: 2),
                  Container(
                    height: 64 * (values[i] / maxV) + 3,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(
                          alpha: i == values.length - 1 ? 1 : 0.55),
                      borderRadius: Radii.allSm,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    i < labels.length ? labels[i] : '',
                    style: context.type.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FinanceBars extends StatelessWidget {
  const _FinanceBars({required this.months});
  final List<(int, int, String, String)> months;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final parsed = [
      for (final m in months)
        (m.$1, m.$2, double.tryParse(m.$3) ?? 0, double.tryParse(m.$4) ?? 0),
    ];
    if (parsed.isEmpty || parsed.every((m) => m.$3 == 0 && m.$4 == 0)) {
      return _EmptyLine(text: l10n.areaEmptyFinance);
    }
    final maxV = parsed.map((m) => math.max(m.$3, m.$4)).reduce(math.max);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in parsed)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 12,
                            height: 72 * (m.$3 / maxV) + 3,
                            decoration: BoxDecoration(
                                color: c.success, borderRadius: Radii.allSm),
                          ),
                          const SizedBox(width: 3),
                          Container(
                            width: 12,
                            height: 72 * (m.$4 / maxV) + 3,
                            decoration: BoxDecoration(
                                color: c.error.withValues(alpha: 0.75),
                                borderRadius: Radii.allSm),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(jalaliMonthNamesFa[m.$2 - 1],
                          style: context.type.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        Wrap(spacing: Space.md, children: [
          _LegendDot(color: c.success, label: l10n.areasIncome),
          _LegendDot(color: c.error, label: l10n.areasExpense),
        ]),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: Space.xs),
          Text(label, style: context.type.caption),
        ],
      );
}

class _DistributionDonut extends StatelessWidget {
  const _DistributionDonut({required this.distribution});
  final Map<String, int> distribution;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = distribution.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) return _EmptyLine(text: l10n.areasLinkedEmpty);
    final total = entries.fold(0, (a, e) => a + e.value);
    final series = context.colors.vizSeries;
    return Row(children: [
      SizedBox(
        width: 110,
        height: 110,
        child: CustomPaint(
          painter: _DonutPainter(
            fractions: [for (final e in entries) e.value / total],
            colors: [
              for (var i = 0; i < entries.length; i++) series[i % series.length]
            ],
            track: context.colors.surfaceSunken,
          ),
          child:
              Center(child: Text('$total', style: context.type.numericLarge)),
        ),
      ),
      const SizedBox(width: Space.lg),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: _LegendDot(
                  color: series[i % series.length],
                  label:
                      '${entityTypeLabel(l10n, entries[i].key)} · ${entries[i].value}',
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(
      {required this.fractions, required this.colors, required this.track});
  final List<double> fractions;
  final List<Color> colors;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.butt;
    paint.color = track;
    canvas.drawArc(rect.deflate(8), 0, math.pi * 2, false, paint);
    var start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final sweep = fractions[i] * math.pi * 2;
      paint.color = colors[i];
      canvas.drawArc(rect.deflate(8), start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.fractions != fractions || old.colors != colors;
}

class _MoneyRiver extends StatelessWidget {
  const _MoneyRiver({required this.income, required this.expense});
  final double income;
  final double expense;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = income + expense;
    if (total == 0) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: Radii.allFull,
      child: Row(children: [
        Expanded(
          flex: (income / total * 1000).round().clamp(1, 1000),
          child: Container(height: 16, color: c.success),
        ),
        Expanded(
          flex: (expense / total * 1000).round().clamp(1, 1000),
          child: Container(height: 16, color: c.error.withValues(alpha: 0.8)),
        ),
      ]),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days});
  final List<(DateTime, int)> days;
  @override
  Widget build(BuildContext context) {
    final palette = context.colors.heatmap;
    final maxV = days.map((d) => d.$2).fold(0, math.max);
    return LayoutBuilder(builder: (context, constraints) {
      const cols = 12;
      final cell = (constraints.maxWidth - (cols - 1) * 4) / cols;
      final size = cell.clamp(10.0, 22.0);
      return Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final d in days)
            Tooltip(
              message:
                  '${formatAppDate(d.$1, Localizations.localeOf(context).toLanguageTag())} · ${d.$2}',
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: d.$2 == 0
                      ? palette.first
                      : palette[1 +
                          ((d.$2 / math.max(1, maxV)) * (palette.length - 2))
                              .floor()
                              .clamp(0, palette.length - 2)],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      );
    });
  }
}
