/// Phase-3 pages: Gantt (18), hourly calendar (19), goal tree (20),
/// daily page (26), morning/evening ritual (30), auto-schedule
/// proposal (31), workload (32), capture + inbox triage (63).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/parsing.dart';
import '../../planner/presentation/calendar_controller.dart';
import '../data/phase3_repository.dart';
import '../../phase4/presentation/phase4_widgets.dart';
import '../domain/phase3.dart';
import 'phase3_widgets.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

// ---------------------------------------------------------------------------
// 18 · Gantt page
// ---------------------------------------------------------------------------

class GanttPage extends ConsumerStatefulWidget {
  const GanttPage({super.key});

  @override
  ConsumerState<GanttPage> createState() => _GanttPageState();
}

class _GanttPageState extends ConsumerState<GanttPage> {
  GanttData? _optimistic;

  Future<void> _shift(GanttBar bar, int days, GanttData current) async {
    final l10n = AppLocalizations.of(context);
    final dependents = current.dependentsOf(bar.id);
    var includeDependents = false;
    if (dependents.isNotEmpty) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title:
              Text(l10n.p3ShiftDependentsTitle, style: ctx.type.sectionTitle),
          content: Text(
            l10n.p3ShiftDependentsBody(
              formatAppCount(dependents.length, _locale(context)),
              formatAppCount(days.abs(), _locale(context)),
            ),
            style: ctx.type.bodySecondary,
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(null),
            ),
            AppButton(
              label: l10n.p3ShiftOnly,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p3ShiftAll,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      includeDependents = choice;
    }
    final previous = _optimistic ?? current;
    setState(() => _optimistic =
        current.shifted(bar.id, days, includeDependents: includeDependents));
    final repo = ref.read(phase3RepositoryProvider);
    final bars = [bar, if (includeDependents) ...dependents];
    final res = await repo.shiftBars(bars, days);
    if (!mounted) return;
    if (res.isSuccess) {
      _snack(context, l10n.p3Moved);
      ref.invalidate(ganttProvider);
    } else {
      setState(() => _optimistic = previous);
      _snack(context, l10n.p3MoveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gantt = ref.watch(ganttProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3Gantt, subtitle: l10n.p3GanttSub),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            child: AsyncRegion<GanttData>(
              value: gantt,
              loading: const SkeletonRows(rows: 8),
              onRetry: () => ref.invalidate(ganttProvider),
              builder: (data) {
                final shown = _optimistic ?? data;
                return GanttView(
                  data: shown,
                  onShift: (bar, days) => _shift(bar, days, shown),
                  onTapBar: (bar) {
                    final route = switch (bar.kind) {
                      GanttKind.project => '/projects/${bar.id}',
                      GanttKind.goal => '/goals/${bar.id}',
                      _ => null,
                    };
                    if (route != null) {
                      try {
                        context.push(route);
                      } on Object {
                        // No router in tests.
                      }
                    }
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 19 · Hourly calendar page (day/week, drag time-blocking, capacity)
// ---------------------------------------------------------------------------

class HourlyCalendarPage extends ConsumerStatefulWidget {
  const HourlyCalendarPage(
      {super.key, this.initialAnchor, this.initialWeek = true});

  final DateTime? initialAnchor;
  final bool initialWeek;

  @override
  ConsumerState<HourlyCalendarPage> createState() => _HourlyCalendarPageState();
}

class _HourlyCalendarPageState extends ConsumerState<HourlyCalendarPage> {
  late DateTime _anchor;
  late bool _week;
  final Map<String, HourlyBlock> _moved = {};

  @override
  void initState() {
    super.initState();
    _anchor = _day(widget.initialAnchor ?? DateTime.now());
    _week = widget.initialWeek;
  }

  List<DateTime> get _days {
    if (!_week) return [_anchor];
    final saturday = startOfAppWeek(_anchor, 'fa');
    return [for (var i = 0; i < 7; i++) saturday.add(Duration(days: i))];
  }

  Future<void> _move(HourlyBlock block, DateTime start, DateTime end) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _moved[block.id] = HourlyBlock(
          id: block.id,
          title: block.title,
          start: start,
          end: end,
          kind: block.kind,
          done: block.done,
        ));
    final repo = ref.read(phase3RepositoryProvider);
    final res = block.kind == 'event'
        ? await repo.moveTimeBlock(block.id, start, end)
        : await repo.moveTimeBlock(block.id, start, end);
    if (!mounted) return;
    if (res.isSuccess) {
      _snack(context, l10n.p3Moved);
    } else {
      setState(() => _moved.remove(block.id));
      _snack(context, l10n.p3MoveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final days = _days;
    final range = CalendarRange(
      start: days.first,
      end: days.last.add(const Duration(days: 1)),
    );
    final data = ref.watch(calendarDataProvider(range));
    final capacities = <String, DayCapacity>{
      for (final day in days)
        if (ref.watch(capacityProvider(day)).value case final cap?)
          formatApiDate(day): cap,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p3Hourly,
          subtitle:
              '${formatAppDate(days.first, locale)}${days.length > 1 ? ' – ${formatAppDate(days.last, locale)}' : ''} · ${l10n.p3HourlySub}',
          actions: [
            AppButton(
              label: l10n.p3Day,
              variant:
                  _week ? AppButtonVariant.ghost : AppButtonVariant.secondary,
              onPressed: () => setState(() => _week = false),
            ),
            AppButton(
              label: l10n.p3Week,
              variant:
                  _week ? AppButtonVariant.secondary : AppButtonVariant.ghost,
              onPressed: () => setState(() => _week = true),
            ),
            AppIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.p3Prev,
              onPressed: () => setState(() =>
                  _anchor = _anchor.subtract(Duration(days: _week ? 7 : 1))),
            ),
            AppButton(
              label: l10n.p3Today,
              variant: AppButtonVariant.ghost,
              onPressed: () => setState(() => _anchor = _day(DateTime.now())),
            ),
            AppIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.p3Next,
              onPressed: () => setState(
                  () => _anchor = _anchor.add(Duration(days: _week ? 7 : 1))),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            child: AsyncRegion<CalendarData>(
              value: data,
              loading: const SkeletonRows(rows: 8),
              onRetry: () => ref.invalidate(calendarDataProvider(range)),
              builder: (calendar) {
                final blocks = <HourlyBlock>[
                  for (final b in calendar.timeBlocks)
                    if (b.start != null && b.end != null)
                      HourlyBlock(
                        id: b.id,
                        title: b.taskTitle ?? '',
                        start: b.start!,
                        end: b.end!,
                        done: b.isCompleted,
                      ),
                  for (final e in calendar.events)
                    if (e.start != null && e.end != null && !e.allDay)
                      HourlyBlock(
                        id: e.id,
                        title: e.title,
                        start: e.start!,
                        end: e.end!,
                        kind: 'event',
                      ),
                ].map((b) => _moved[b.id] ?? b).toList();
                return HourlyGrid(
                  days: days,
                  blocks: blocks,
                  capacities: capacities,
                  onMoveBlock: _move,
                  onSlotTap: (day, hour) async {
                    final start = DateTime(day.year, day.month, day.day, hour);
                    final res = await ref
                        .read(phase3RepositoryProvider)
                        .createTimeBlock(
                          title: l10n.p3Blocks,
                          start: start,
                          end: start.add(const Duration(hours: 1)),
                        );
                    if (!context.mounted) return;
                    if (res.isSuccess) {
                      ref.invalidate(calendarDataProvider(range));
                    } else {
                      _snack(context, l10n.p3SaveFailed);
                    }
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 20 · Goal tree page
// ---------------------------------------------------------------------------

class GoalTreePage extends ConsumerWidget {
  const GoalTreePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tree = ref.watch(goalTreeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3GoalTree, subtitle: l10n.p3GoalTreeSub),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<GoalTree>(
            value: tree,
            loading: const SkeletonRows(rows: 8),
            onRetry: () => ref.invalidate(goalTreeProvider),
            builder: (data) => GoalTreeView(
              tree: data,
              onTapNode: (node) {
                if (node.kind == 'goal' && node.id.isNotEmpty) {
                  try {
                    context.push('/goals/${node.id}');
                  } on Object {
                    // No router in tests.
                  }
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 26 · Daily page
// ---------------------------------------------------------------------------

class DailyPagePage extends ConsumerStatefulWidget {
  const DailyPagePage({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  ConsumerState<DailyPagePage> createState() => _DailyPagePageState();
}

class _DailyPagePageState extends ConsumerState<DailyPagePage> {
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _date = _day(widget.initialDate ?? DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final daily = ref.watch(dailyPageProvider(_date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p3DailyPage,
          subtitle: l10n.p3DailySub,
          actions: [
            AppIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.p3Prev,
              onPressed: () => setState(
                  () => _date = _date.subtract(const Duration(days: 1))),
            ),
            AppButton(
              label: l10n.p3Today,
              variant: AppButtonVariant.ghost,
              onPressed: () => setState(() => _date = _day(DateTime.now())),
            ),
            AppIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.p3Next,
              onPressed: () =>
                  setState(() => _date = _date.add(const Duration(days: 1))),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<DailyPageData>(
            value: daily,
            loading: const SkeletonRows(rows: 8),
            onRetry: () => ref.invalidate(dailyPageProvider(_date)),
            builder: (data) => DailyPageView(
              data: data,
              onSaveJournal: (text) async {
                final res = await ref
                    .read(phase3RepositoryProvider)
                    .saveJournal(_date, text);
                if (!context.mounted) return;
                _snack(
                    context, res.isSuccess ? l10n.p3Saved : l10n.p3SaveFailed);
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 30 · Morning ritual + evening shutdown
// ---------------------------------------------------------------------------

class RitualPage extends ConsumerStatefulWidget {
  const RitualPage({super.key, this.initialEvening = false});

  final bool initialEvening;

  @override
  ConsumerState<RitualPage> createState() => _RitualPageState();
}

class _RitualPageState extends ConsumerState<RitualPage> {
  late bool _evening;
  final DateTime _date = _day(DateTime.now());
  List<RitualCandidate>? _candidates;
  final Set<String> _rollOver = {};
  int _energy = 3;
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _evening = widget.initialEvening;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ritual = ref.watch(
        _evening ? eveningRitualProvider(_date) : morningRitualProvider(_date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p3Ritual,
          subtitle: _evening ? l10n.p3EveningSub : l10n.p3MorningSub,
          actions: [
            AppButton(
              label: l10n.p3Morning,
              icon: Icons.wb_sunny_outlined,
              variant: _evening
                  ? AppButtonVariant.ghost
                  : AppButtonVariant.secondary,
              onPressed: () => setState(() {
                _evening = false;
                _candidates = null;
              }),
            ),
            AppButton(
              label: l10n.p3Evening,
              icon: Icons.nightlight_outlined,
              variant: _evening
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.ghost,
              onPressed: () => setState(() {
                _evening = true;
                _candidates = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<RitualData>(
            value: ritual,
            loading: const SkeletonRows(rows: 6),
            onRetry: () => ref.invalidate(_evening
                ? eveningRitualProvider(_date)
                : morningRitualProvider(_date)),
            builder: (data) => _evening
                ? _eveningBody(context, data)
                : _morningBody(context, data),
          ),
        ),
      ],
    );
  }

  Widget _morningBody(BuildContext context, RitualData data) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final candidates = _candidates ??= List.of(data.candidates);
    final selected = candidates.where((c) => c.selected).toList();
    final selectedMinutes =
        selected.fold(0, (a, c) => a + (c.estimateMinutes ?? 60));
    final capacity = data.capacity ?? DayCapacity(date: _date);
    final over = selectedMinutes > capacity.capacityMinutes;

    void update(int i, RitualCandidate next) =>
        setState(() => candidates[i] = next);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.sm,
            children: [
              AppBadge(label: l10n.p3StepSelect, tone: BadgeTone.accent),
              AppBadge(label: l10n.p3StepEstimate, tone: BadgeTone.info),
              AppBadge(label: l10n.p3StepBlock, tone: BadgeTone.info),
              AppBadge(
                  label: l10n.p3StepCapacity,
                  tone: over ? BadgeTone.error : BadgeTone.success),
            ],
          ),
          const SizedBox(height: Space.md),
          const EstimatePadBanner(),
          AppPanel(
            title: l10n.p3StepSelect,
            flush: true,
            child: candidates.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Text(l10n.p3Empty, style: t.bodySecondary),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < candidates.length; i++)
                        _RitualRow(
                          candidate: candidates[i],
                          onChanged: (next) => update(i, next),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.p3StepCapacity,
            child: CapacityBar(
              capacity: DayCapacity(
                date: _date,
                capacityMinutes: capacity.capacityMinutes,
                plannedMinutes: selectedMinutes,
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(
              label: l10n.p3FinishRitual,
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _saving
                  ? null
                  : () async {
                      if (over) {
                        final keep = await _overcommitDialog(
                            context, selectedMinutes, capacity.capacityMinutes);
                        if (keep != true || !mounted) return;
                      }
                      setState(() => _saving = true);
                      final repo = ref.read(phase3RepositoryProvider);
                      final res = await repo.submitMorning(_date, selected);
                      // Materialize blocks for selected candidates.
                      if (res.isSuccess) {
                        for (final c in selected) {
                          final start = c.blockStart ??
                              DateTime(_date.year, _date.month, _date.day, 19);
                          await repo.createTimeBlock(
                            taskId: c.taskId,
                            title: c.title,
                            start: start,
                            end: start.add(
                                Duration(minutes: c.estimateMinutes ?? 60)),
                          );
                        }
                      }
                      if (!context.mounted) return;
                      setState(() => _saving = false);
                      _snack(
                          context,
                          res.isSuccess
                              ? l10n.p3RitualDone
                              : l10n.p3SaveFailed);
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _eveningBody(BuildContext context, RitualData data) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final open = data.candidates;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPanel(
            title: l10n.p3DoneToday,
            child: data.doneToday.isEmpty
                ? Text(l10n.p3Empty, style: t.bodySecondary)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final e in data.doneToday)
                        Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 16, color: context.colors.success),
                            const SizedBox(width: Space.sm),
                            Expanded(child: Text(e.title, style: t.body)),
                          ],
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.p3RollOver,
            flush: true,
            child: open.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Text(l10n.p3Empty, style: t.bodySecondary),
                  )
                : Column(
                    children: [
                      for (final c in open)
                        CheckboxListTile(
                          dense: true,
                          value: _rollOver.contains(c.taskId),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _rollOver.add(c.taskId);
                            } else {
                              _rollOver.remove(c.taskId);
                            }
                          }),
                          title: Row(
                            children: [
                              Expanded(child: Text(c.title, style: t.body)),
                              RolledBadge(count: c.rolloverCount),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.p3Energy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Slider(
                  value: _energy.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: formatAppCount(_energy, _locale(context)),
                  onChanged: (v) => setState(() => _energy = v.round()),
                ),
                AppTextField(
                  label: l10n.p3ShutdownNote,
                  controller: _note,
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(
              label: l10n.p3FinishRitual,
              icon: Icons.nightlight_round,
              loading: _saving,
              onPressed: _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      final res = await ref
                          .read(phase3RepositoryProvider)
                          .submitEvening(
                            _date,
                            rollOverTaskIds: _rollOver.toList(),
                            energy: _energy,
                            note: _note.text,
                          );
                      if (!context.mounted) return;
                      setState(() => _saving = false);
                      _snack(
                          context,
                          res.isSuccess
                              ? l10n.p3RitualDone
                              : l10n.p3SaveFailed);
                    },
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _overcommitDialog(
      BuildContext context, int needed, int available) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    String mins(int m) =>
        isFaLocale(locale) ? toFaDigits(formatMinutes(m)) : formatMinutes(m);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p3OvercommitTitle, style: ctx.type.sectionTitle),
        content: Text(
          l10n.p3OvercommitBody(mins(needed), mins(available)),
          style: ctx.type.bodySecondary,
        ),
        actions: [
          AppButton(
            label: l10n.p3TrimPlan,
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p3KeepAnyway,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
  }
}

class _RitualRow extends StatelessWidget {
  const _RitualRow({required this.candidate, required this.onChanged});

  final RitualCandidate candidate;
  final ValueChanged<RitualCandidate> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final estimate = candidate.estimateMinutes ?? 60;
    final blockHour = candidate.blockStart?.hour ?? 19;
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
      child: Row(
        children: [
          Checkbox(
            value: candidate.selected,
            onChanged: (v) =>
                onChanged(candidate.copyWith(selected: v ?? false)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(candidate.title,
                          style: context.type.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: Space.sm),
                    RolledBadge(count: candidate.rolloverCount),
                    if (candidate.deadlineAtRisk) ...[
                      const SizedBox(width: Space.sm),
                      AppBadge(
                          label: l10n.p3DeadlineAtRisk, tone: BadgeTone.error),
                    ],
                  ],
                ),
                Text(
                  '${l10n.p3EstimateMin}: ${formatAppCount(estimate, locale)} · ${l10n.p3BlockAt} ${formatAppTime(DateTime(2026, 1, 1, blockHour), locale)}',
                  style: context.type.caption,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
            tooltip: l10n.p3EstimateMin,
            onPressed: candidate.selected
                ? () => onChanged(candidate.copyWith(
                    estimateMinutes: (estimate - 15).clamp(15, 480)))
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            tooltip: l10n.p3EstimateMin,
            onPressed: candidate.selected
                ? () => onChanged(candidate.copyWith(
                    estimateMinutes: (estimate + 15).clamp(15, 480)))
                : null,
          ),
          DropdownButton<int>(
            value: blockHour.clamp(6, 23),
            items: [
              for (var h = 6; h <= 23; h++)
                DropdownMenuItem(
                  value: h,
                  child: Text(formatAppTime(DateTime(2026, 1, 1, h), locale)),
                ),
            ],
            onChanged: candidate.selected
                ? (h) {
                    if (h == null) return;
                    final now = DateTime.now();
                    onChanged(candidate.copyWith(
                        blockStart: DateTime(now.year, now.month, now.day, h)));
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 31 · Auto-schedule proposal
// ---------------------------------------------------------------------------

class ScheduleProposalPage extends ConsumerStatefulWidget {
  const ScheduleProposalPage({super.key});

  @override
  ConsumerState<ScheduleProposalPage> createState() =>
      _ScheduleProposalPageState();
}

class _ScheduleProposalPageState extends ConsumerState<ScheduleProposalPage> {
  final DateTime _date = _day(DateTime.now());
  ScheduleProposal? _local;

  Future<void> _decide(ScheduleProposal proposal, ProposedBlock block,
      ProposalDecision d) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _local = proposal.decide(block.id, d));
    final res =
        await ref.read(phase3RepositoryProvider).decideProposalBlock(block, d);
    if (!mounted) return;
    _snack(
        context,
        res.isSuccess
            ? (d == ProposalDecision.accepted
                ? l10n.p3Accepted
                : l10n.p3Rejected)
            : l10n.p3SaveFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final proposalAsync = ref.watch(scheduleProposalProvider(_date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
            title: l10n.p3ScheduleProposal, subtitle: l10n.p3ScheduleSub),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<ScheduleProposal>(
            value: proposalAsync,
            loading: const SkeletonRows(rows: 6),
            onRetry: () => ref.invalidate(scheduleProposalProvider(_date)),
            builder: (server) {
              final proposal = _local ?? server;
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const EstimatePadBanner(),
                    if (proposal.isOvercommitted)
                      AppNotice(
                        message: l10n.p3OvercommitBody(
                          formatMinutes(proposal.proposedMinutes),
                          formatMinutes(proposal.freeMinutes > 0
                              ? proposal.freeMinutes
                              : proposal.capacityMinutes),
                        ),
                        tone: BadgeTone.error,
                      ),
                    if (proposal.isOvercommitted)
                      const SizedBox(height: Space.md),
                    if (proposal.capacityMinutes > 0)
                      AppPanel(
                        child: CapacityBar(
                          capacity: DayCapacity(
                            date: _date,
                            capacityMinutes: proposal.capacityMinutes,
                            plannedMinutes: proposal.proposedMinutes,
                          ),
                        ),
                      ),
                    const SizedBox(height: Space.md),
                    if (proposal.blocks.isEmpty)
                      EmptyState(
                        icon: Icons.auto_awesome_outlined,
                        title: l10n.p3Empty,
                        body: l10n.p3ScheduleSub,
                      ),
                    for (final block in proposal.blocks) ...[
                      AppPanel(
                        child: Row(
                          children: [
                            Icon(
                              switch (block.decision) {
                                ProposalDecision.accepted =>
                                  Icons.check_circle_rounded,
                                ProposalDecision.rejected =>
                                  Icons.cancel_rounded,
                                ProposalDecision.pending =>
                                  Icons.schedule_rounded,
                              },
                              color: switch (block.decision) {
                                ProposalDecision.accepted =>
                                  context.colors.success,
                                ProposalDecision.rejected =>
                                  context.colors.error,
                                ProposalDecision.pending =>
                                  context.colors.textSecondary,
                              },
                            ),
                            const SizedBox(width: Space.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(block.title,
                                            style: context.type.heading,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                      if (block.deadlineAtRisk ||
                                          proposal.atRiskTaskIds
                                              .contains(block.taskId)) ...[
                                        const SizedBox(width: Space.sm),
                                        AppBadge(
                                          label: l10n.p3DeadlineAtRisk,
                                          tone: BadgeTone.error,
                                          icon: Icons.warning_amber_rounded,
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    '${formatAppDate(block.start, locale)} ${formatAppTime(block.start, locale)}–${formatAppTime(block.end, locale)} · ${formatMinutes(block.minutes)}'
                                    '${block.reason.isEmpty ? '' : ' · ${block.reason}'}',
                                    style: context.type.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            AppButton(
                              label: l10n.p3Accept,
                              icon: Icons.check_rounded,
                              variant:
                                  block.decision == ProposalDecision.accepted
                                      ? AppButtonVariant.primary
                                      : AppButtonVariant.secondary,
                              onPressed: () => _decide(
                                  proposal, block, ProposalDecision.accepted),
                            ),
                            const SizedBox(width: Space.sm),
                            AppButton(
                              label: l10n.p3Reject,
                              icon: Icons.close_rounded,
                              variant: AppButtonVariant.ghost,
                              onPressed: () => _decide(
                                  proposal, block, ProposalDecision.rejected),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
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
// 32 · Workload
// ---------------------------------------------------------------------------

class WorkloadPage extends ConsumerStatefulWidget {
  const WorkloadPage({super.key});

  @override
  ConsumerState<WorkloadPage> createState() => _WorkloadPageState();
}

class _WorkloadPageState extends ConsumerState<WorkloadPage> {
  DateTime _anchor = _day(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final workload = ref.watch(workloadProvider(_anchor));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p3Workload,
          subtitle: l10n.p3WorkloadSub,
          actions: [
            AppIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.p3Prev,
              onPressed: () => setState(
                  () => _anchor = _anchor.subtract(const Duration(days: 7))),
            ),
            AppButton(
              label: l10n.p3Today,
              variant: AppButtonVariant.ghost,
              onPressed: () => setState(() => _anchor = _day(DateTime.now())),
            ),
            AppIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.p3Next,
              onPressed: () => setState(
                  () => _anchor = _anchor.add(const Duration(days: 7))),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<WorkloadData>(
            value: workload,
            loading: const SkeletonRows(rows: 7),
            onRetry: () => ref.invalidate(workloadProvider(_anchor)),
            builder: (data) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPanel(
                    title: l10n.p3Week,
                    child: CapacityBar(
                      capacity: DayCapacity(
                        date: _anchor,
                        capacityMinutes: data.capacityTotal,
                        plannedMinutes: data.plannedTotal,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  for (final day in data.days) ...[
                    AppPanel(
                      child: Row(
                        children: [
                          SizedBox(
                            width: 170,
                            child: Text(
                              formatAppDayHeader(day.date, locale),
                              style: context.type.heading.copyWith(
                                color: day.overCapacity
                                    ? context.colors.error
                                    : null,
                              ),
                            ),
                          ),
                          Expanded(child: CapacityBar(capacity: day)),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 63 · Global capture bar + inbox triage
// ---------------------------------------------------------------------------

/// One-line capture bar for the shell header / pages (63).
class GlobalCaptureBar extends ConsumerStatefulWidget {
  const GlobalCaptureBar({super.key, this.compact = false});

  final bool compact;

  @override
  ConsumerState<GlobalCaptureBar> createState() => _GlobalCaptureBarState();
}

class _GlobalCaptureBarState extends ConsumerState<GlobalCaptureBar> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    final res = await ref.read(phase3RepositoryProvider).capture(text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.isSuccess) {
      _controller.clear();
      ref.invalidate(captureInboxProvider);
      _snack(context, l10n.p3Captured);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.compact ? 200 : 300,
          child: TextField(
            key: const ValueKey('global-capture-bar'),
            controller: _controller,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.p3CaptureBarHint,
              prefixIcon: const Icon(Icons.bolt_rounded, size: 17),
              border: OutlineInputBorder(borderRadius: Radii.allMd),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.md, vertical: Space.sm),
            ),
          ),
        ),
        const SizedBox(width: Space.xs),
        AppButton(
          label: l10n.p3Capture,
          icon: Icons.add_rounded,
          variant: AppButtonVariant.secondary,
          loading: _saving,
          onPressed: _saving ? null : _submit,
        ),
      ],
    );
  }
}

String captureKindLabel(AppLocalizations l10n, CaptureKind kind) =>
    switch (kind) {
      CaptureKind.task => l10n.p3KindTask,
      CaptureKind.note => l10n.p3KindNote,
      CaptureKind.expense => l10n.p3KindExpense,
      CaptureKind.person => l10n.p3KindPerson,
      CaptureKind.project => l10n.p3KindProject,
      CaptureKind.event => l10n.p3KindEvent,
    };

class CaptureInboxPage extends ConsumerWidget {
  const CaptureInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final inbox = ref.watch(captureInboxProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3InboxTriage, subtitle: l10n.p3TriageSub),
        const SizedBox(height: Space.md),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: GlobalCaptureBar(),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<List<InboxItem>>(
            value: inbox,
            loading: const SkeletonRows(rows: 6),
            isEmpty: (items) => items.isEmpty,
            empty: EmptyState(
              icon: Icons.inbox_outlined,
              title: l10n.p3InboxEmpty,
              body: l10n.p3TriageSub,
            ),
            onRetry: () => ref.invalidate(captureInboxProvider),
            builder: (items) => ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
              itemBuilder: (_, i) => _InboxTriageRow(item: items[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _InboxTriageRow extends ConsumerWidget {
  const _InboxTriageRow({required this.item});

  final InboxItem item;

  Future<void> _triage(
      BuildContext context, WidgetRef ref, CaptureKind kind) async {
    final l10n = AppLocalizations.of(context);
    final res =
        await ref.read(phase3RepositoryProvider).triageInboxItem(item, kind);
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(captureInboxProvider);
      _snack(context, l10n.p3Converted);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.text,
                    style: context.type.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
              AppBadge(
                label: l10n
                    .p3Suggested(captureKindLabel(l10n, item.suggestedKind)),
                tone: BadgeTone.accent,
                icon: Icons.auto_awesome_outlined,
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: l10n.p3Dismiss,
                danger: true,
                onPressed: () async {
                  final res = await ref
                      .read(phase3RepositoryProvider)
                      .dismissInboxItem(item);
                  if (!context.mounted) return;
                  if (res.isSuccess) ref.invalidate(captureInboxProvider);
                },
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final kind in CaptureKind.values)
                ChoiceChip(
                  label: Text(captureKindLabel(l10n, kind)),
                  selected: kind == item.suggestedKind,
                  onSelected: (_) => _triage(context, ref, kind),
                                  ),
            ],
          ),
        ],
      ),
    );
  }
}
