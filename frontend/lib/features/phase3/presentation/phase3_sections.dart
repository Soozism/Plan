/// Phase-3 embeddable sections: local graph panel for detail pages
/// (23), area balance (27), recurring tasks (34), project health
/// one-tap + roadmap sparkline (37), standing KPIs (41), KR check-in
/// + confidence (42), person events (48), contact groups + people
/// network (49), unassigned Rial + envelopes + sinking funds +
/// overspend cover (50–53), note convert menu (58).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../../core/utils/money.dart';
import '../../notes/domain/note.dart';
import '../../relations/presentation/entity_picker.dart';
import '../data/phase3_repository.dart';
import '../domain/phase3.dart';
import 'phase3_widgets.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));

// ---------------------------------------------------------------------------
// 23 · Local graph panel (detail pages)
// ---------------------------------------------------------------------------

class LocalGraphPanel extends ConsumerWidget {
  const LocalGraphPanel({
    super.key,
    required this.entityType,
    required this.entityId,
    this.onTapNode,
  });

  final String entityType;
  final String entityId;
  final ValueChanged<GraphNode>? onTapNode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final graph =
        ref.watch(localGraphProvider((type: entityType, id: entityId)));
    return AppPanel(
      title: l10n.p3LocalGraph,
      actions: [
        AppBadge(label: l10n.p3GraphDepth, tone: BadgeTone.info),
      ],
      child: graph.when(
        loading: () => const SizedBox(
            height: 200, child: Center(child: CircularProgressIndicator())),
        // Graph is an enhancement: never break the detail page.
        error: (_, __) => LocalGraphView(
          graph: const LocalGraph(),
          height: 200,
        ),
        data: (data) => LocalGraphView(
          graph: data,
          height: 320,
          onTapNode: onTapNode,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 27 · Area balance panel
// ---------------------------------------------------------------------------

class AreaBalancePanel extends ConsumerWidget {
  const AreaBalancePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final balance = ref.watch(areaBalanceProvider);
    return AppPanel(
      title: l10n.p3AreaBalance,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.p3AreaBalanceSub, style: context.type.bodySecondary),
          const SizedBox(height: Space.md),
          balance.when(
            loading: () => const SkeletonRows(rows: 4),
            error: (_, __) =>
                Text(l10n.p3Empty, style: context.type.bodySecondary),
            data: (data) => AreaRadarChart(balance: data),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 34 · Recurring tasks + occurrence status
// ---------------------------------------------------------------------------

class RecurringTasksSection extends ConsumerStatefulWidget {
  const RecurringTasksSection({super.key});

  @override
  ConsumerState<RecurringTasksSection> createState() =>
      _RecurringTasksSectionState();
}

class _RecurringTasksSectionState extends ConsumerState<RecurringTasksSection> {
  final Map<String, OccurrenceStatus> _localStatus = {};

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    final title = TextEditingController();
    final rule = TextEditingController(text: 'FREQ=WEEKLY;BYDAY=SA');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p3RecurringTasks, style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(label: l10n.p3KindTask, controller: title),
              const SizedBox(height: Space.md),
              AppTextField(label: l10n.p3Recurrence, controller: rule),
            ],
          ),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p3Save,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || title.text.trim().isEmpty || !mounted) return;
    final res = await ref.read(phase3RepositoryProvider).createRecurringTask(
          RecurringTaskRule(
              id: '', title: title.text.trim(), rule: rule.text.trim()),
        );
    if (!mounted) return;
    if (res.isSuccess) {
      ref.invalidate(recurringTasksProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final rules = ref.watch(recurringTasksProvider);
    return AppPanel(
      title: l10n.p3RecurringTasks,
      actions: [
        AppButton(
          label: l10n.p3RecurringTasks,
          icon: Icons.add_rounded,
          variant: AppButtonVariant.secondary,
          onPressed: _create,
        ),
      ],
      child: AsyncRegion<List<RecurringTaskRule>>(
        value: rules,
        loading: const SkeletonRows(rows: 3),
        isEmpty: (items) => items.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.repeat_rounded,
          title: l10n.p3Empty,
          body: l10n.p3Recurrence,
        ),
        onRetry: () => ref.invalidate(recurringTasksProvider),
        builder: (items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final rule in items) ...[
              Row(
                children: [
                  const Icon(Icons.repeat_rounded, size: 16),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(rule.title, style: context.type.heading),
                  ),
                  AppBadge(label: rule.rule, tone: BadgeTone.info),
                  if (rule.nextOccurrence != null) ...[
                    const SizedBox(width: Space.sm),
                    Text(formatAppDate(rule.nextOccurrence!, locale),
                        style: context.type.caption),
                  ],
                ],
              ),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  for (final occ in rule.occurrences)
                    _OccurrenceChip(
                      occurrence: occ.copyWith(
                          status: _localStatus[occ.id] ?? occ.status),
                      onSet: (status) async {
                        setState(() => _localStatus[occ.id] = status);
                        final res = await ref
                            .read(phase3RepositoryProvider)
                            .setOccurrenceStatus(rule.id, occ, status);
                        if (!context.mounted) return;
                        if (!res.isSuccess) {
                          setState(() => _localStatus.remove(occ.id));
                          _snack(context, l10n.p3SaveFailed);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: Space.md),
            ],
          ],
        ),
      ),
    );
  }
}

class _OccurrenceChip extends StatelessWidget {
  const _OccurrenceChip({required this.occurrence, required this.onSet});

  final TaskOccurrence occurrence;
  final ValueChanged<OccurrenceStatus> onSet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final (label, tone) = switch (occurrence.status) {
      OccurrenceStatus.pending => (l10n.p3OccPending, BadgeTone.neutral),
      OccurrenceStatus.done => (l10n.p3OccDone, BadgeTone.success),
      OccurrenceStatus.skipped => (l10n.p3OccSkipped, BadgeTone.warning),
      OccurrenceStatus.missed => (l10n.p3OccMissed, BadgeTone.error),
    };
    return PopupMenuButton<OccurrenceStatus>(
      tooltip: l10n.p3Occurrence,
      onSelected: onSet,
      itemBuilder: (ctx) => [
        PopupMenuItem(
            value: OccurrenceStatus.done, child: Text(l10n.p3OccDone)),
        PopupMenuItem(
            value: OccurrenceStatus.skipped, child: Text(l10n.p3Skip)),
        PopupMenuItem(
            value: OccurrenceStatus.pending, child: Text(l10n.p3OccPending)),
      ],
      child: AppBadge(
        label: '${formatAppMonthDay(occurrence.date, locale)} · $label',
        tone: tone,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 37 · Project health one-tap + roadmap sparkline
// ---------------------------------------------------------------------------

class ProjectHealthSection extends ConsumerStatefulWidget {
  const ProjectHealthSection({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectHealthSection> createState() =>
      _ProjectHealthSectionState();
}

class _ProjectHealthSectionState extends ConsumerState<ProjectHealthSection> {
  HealthLevel? _local;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _tap(HealthLevel level) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _local = level);
    final res = await ref.read(phase3RepositoryProvider).submitProjectHealth(
          widget.projectId,
          HealthCheckin(id: '', level: level, note: _note.text.trim()),
        );
    if (!mounted) return;
    if (res.isSuccess) {
      ref.invalidate(projectHealthProvider(widget.projectId));
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(projectHealthProvider(widget.projectId));
    final checkins = history.value ?? const <HealthCheckin>[];
    final current = _local ?? (checkins.isEmpty ? null : checkins.last.level);
    return AppPanel(
      title: l10n.p3ProjectHealth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (level, label, icon) in [
                (
                  HealthLevel.good,
                  l10n.p3HealthGood,
                  Icons.sentiment_satisfied_rounded
                ),
                (
                  HealthLevel.watch,
                  l10n.p3HealthWatch,
                  Icons.sentiment_neutral_rounded
                ),
                (
                  HealthLevel.bad,
                  l10n.p3HealthBad,
                  Icons.sentiment_dissatisfied_rounded
                ),
              ]) ...[
                ChoiceChip(
                  avatar: Icon(icon, size: 16),
                  label: Text(label),
                  selected: current == level,
                  onSelected: (_) => _tap(level),
                ),
                const SizedBox(width: Space.sm),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          AppTextField(label: l10n.p3HealthNote, controller: _note),
          const SizedBox(height: Space.md),
          Text(l10n.p3Roadmap, style: context.type.label),
          const SizedBox(height: Space.xs),
          Phase3Sparkline(
            values: [for (final c in checkins) c.sparkValue],
            height: 44,
            color: switch (current) {
              HealthLevel.bad => context.colors.error,
              HealthLevel.watch => context.colors.warning,
              _ => context.colors.success,
            },
          ),
          for (final c in checkins.reversed.take(3))
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${c.date == null ? '' : formatAppDate(c.date!, _locale(context))} · ${c.level.name}${c.note.isEmpty ? '' : ' · ${c.note}'}',
                style: context.type.caption,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 41 · Standing KPI area
// ---------------------------------------------------------------------------

class StandingKpiSection extends ConsumerWidget {
  const StandingKpiSection({super.key, this.areaId});

  final String? areaId;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    final value = TextEditingController();
    final target = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p3AddKpi, style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(label: l10n.p3KpiName, controller: name),
              const SizedBox(height: Space.md),
              AppTextField(
                  label: l10n.p3KpiValue,
                  controller: value,
                  keyboardType: TextInputType.number),
              const SizedBox(height: Space.md),
              AppTextField(
                  label: l10n.p3KpiTarget,
                  controller: target,
                  keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p3Save,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty || !context.mounted) return;
    final res = await ref.read(phase3RepositoryProvider).createStandingKpi(
          StandingKpi(
            id: '',
            name: name.text.trim(),
            areaId: areaId,
            currentValue: double.tryParse(value.text) ?? 0,
            targetValue: double.tryParse(target.text) ?? 0,
          ),
        );
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(standingKpisProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final kpis = ref.watch(standingKpisProvider);
    return AppPanel(
      title: l10n.p3StandingKpi,
      actions: [
        AppButton(
          label: l10n.p3AddKpi,
          icon: Icons.add_rounded,
          variant: AppButtonVariant.secondary,
          onPressed: () => _add(context, ref),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.p3StandingKpiSub, style: context.type.bodySecondary),
          const SizedBox(height: Space.md),
          AsyncRegion<List<StandingKpi>>(
            value: kpis,
            loading: const SkeletonRows(rows: 3),
            isEmpty: (items) => items.isEmpty,
            empty: EmptyState(
              compact: true,
              icon: Icons.speed_rounded,
              title: l10n.p3Empty,
              body: l10n.p3StandingKpiSub,
            ),
            onRetry: () => ref.invalidate(standingKpisProvider),
            builder: (items) => Wrap(
              spacing: Space.md,
              runSpacing: Space.md,
              children: [
                for (final kpi in items)
                  SizedBox(
                    width: 260,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(kpi.name,
                                  style: context.type.heading,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            Text(
                              '${kpi.currentValue.toStringAsFixed(kpi.currentValue % 1 == 0 ? 0 : 1)}${kpi.unit.isEmpty ? '' : ' ${kpi.unit}'} / ${kpi.targetValue.toStringAsFixed(kpi.targetValue % 1 == 0 ? 0 : 1)}',
                              style: context.type.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.xs),
                        LinearProgressIndicator(
                          value: kpi.fraction.clamp(0, 1).toDouble(),
                          minHeight: 7,
                          backgroundColor: context.colors.surfaceSunken,
                          color: context.colors.accent,
                        ),
                        if (kpi.trend.length >= 2)
                          Phase3Sparkline(values: kpi.trend, height: 32),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 42 · KR check-in + confidence
// ---------------------------------------------------------------------------

class KrCheckinButton extends ConsumerStatefulWidget {
  const KrCheckinButton({
    super.key,
    required this.keyResultId,
    required this.title,
    this.currentValue = 0,
    this.trend = const [],
  });

  final String keyResultId;
  final String title;
  final double currentValue;
  final List<ConfidencePoint> trend;

  @override
  ConsumerState<KrCheckinButton> createState() => _KrCheckinButtonState();
}

class _KrCheckinButtonState extends ConsumerState<KrCheckinButton> {
  double? _localConfidence;

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context);
    final value = TextEditingController(text: widget.currentValue.toString());
    var confidence = _localConfidence ??
        (widget.trend.isEmpty ? 0.7 : widget.trend.last.value);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text('${l10n.p3KrCheckin} · ${widget.title}',
              style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                    label: l10n.p3NewValue,
                    controller: value,
                    keyboardType: TextInputType.number),
                const SizedBox(height: Space.md),
                Text(
                  '${l10n.p3Confidence}: ${formatAppCount((confidence * 100).round(), _locale(context))}٪',
                  style: ctx.type.label,
                ),
                Slider(
                  value: confidence,
                  min: 0,
                  max: 1,
                  divisions: 20,
                  onChanged: (v) => setLocal(() => confidence = v),
                ),
                if (widget.trend.length >= 2) ...[
                  Text(l10n.p3ConfidenceTrend, style: ctx.type.label),
                  Phase3Sparkline(
                    values: [for (final p in widget.trend) p.value],
                    height: 40,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p3CheckIn,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ref.read(phase3RepositoryProvider).krCheckIn(
          widget.keyResultId,
          value: double.tryParse(value.text) ?? widget.currentValue,
          confidence: confidence,
        );
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() => _localConfidence = confidence);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final confidence = _localConfidence ??
        (widget.trend.isEmpty ? null : widget.trend.last.value);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (confidence != null)
          AppBadge(
            label:
                '${l10n.p3Confidence} ${formatAppCount((confidence * 100).round(), _locale(context))}٪',
            tone: switch (confidenceLevel(confidence)) {
              ConfidenceLevel.onTrack => BadgeTone.success,
              ConfidenceLevel.atRisk => BadgeTone.warning,
              ConfidenceLevel.offTrack => BadgeTone.error,
            },
          ),
        const SizedBox(width: Space.sm),
        AppButton(
          label: l10n.p3CheckIn,
          icon: Icons.fact_check_outlined,
          variant: AppButtonVariant.secondary,
          onPressed: _open,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 48 · Person events (birthday Jalali)
// ---------------------------------------------------------------------------

class PersonEventsSection extends ConsumerWidget {
  const PersonEventsSection({super.key, this.contactId, this.birthday});

  final String? contactId;
  final DateTime? birthday;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    if (contactId == null) return;
    final title = TextEditingController();
    var kind = 'birthday';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p3AddEvent, style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(label: l10n.p3EventTitle, controller: title),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final k in [
                      'birthday',
                      'job_change',
                      'city_change',
                      'anniversary',
                      'other',
                    ])
                      ChoiceChip(
                        label: Text(k == 'birthday' ? l10n.p3Birthday : k),
                        selected: kind == k,
                        onSelected: (_) => setLocal(() => kind = k),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p3Save,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty || !context.mounted) return;
    final res = await ref.read(phase3RepositoryProvider).createPersonEvent(
          PersonEvent(
            id: '',
            contactId: contactId!,
            title: title.text.trim(),
            kind: kind,
            date: DateTime.now(),
            recurringYearly: kind == 'birthday',
          ),
        );
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(personEventsProvider(contactId));
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final events = ref.watch(personEventsProvider(contactId));
    final items = events.value ?? const <PersonEvent>[];
    final now = DateTime.now();
    return AppPanel(
      title: l10n.p3PersonEvents,
      actions: [
        if (contactId != null)
          AppButton(
            label: l10n.p3AddEvent,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _add(context, ref),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (birthday != null)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cake_outlined, size: 18),
              title: Text(l10n.p3Birthday, style: context.type.body),
              subtitle: Text(
                '${formatAppDate(birthday!, locale)} · ${formatAppMonthDay(PersonEvent(id: '', contactId: '', title: '', kind: 'birthday', date: birthday).nextOccurrence(now)!, locale)}',
                style: context.type.caption,
              ),
            ),
          if (items.isEmpty && birthday == null)
            Text(l10n.p3Empty, style: context.type.bodySecondary),
          for (final e in items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                e.isBirthday ? Icons.cake_outlined : Icons.event_outlined,
                size: 18,
              ),
              title: Text(
                e.contactName.isEmpty
                    ? e.title
                    : '${e.contactName} · ${e.title}',
                style: context.type.body,
              ),
              subtitle: Text(
                [
                  e.kind,
                  if (e.date != null) formatAppDate(e.date!, locale),
                  if (e.nextOccurrence(now) != null)
                    formatAppMonthDay(e.nextOccurrence(now)!, locale),
                ].join(' · '),
                style: context.type.caption,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 49 · Contact groups UI + people network graph
// ---------------------------------------------------------------------------

class ContactGroupsSection extends ConsumerWidget {
  const ContactGroupsSection({super.key, this.contactNames = const {}});

  final Map<String, String> contactNames;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p3AddGroup, style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 380,
          child: AppTextField(label: l10n.p3GroupName, controller: name),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p3Save,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty || !context.mounted) return;
    final res =
        await ref.read(phase3RepositoryProvider).createContactGroup(name.text);
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(contactGroupsProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final groups = ref.watch(contactGroupsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPanel(
          title: l10n.p3ContactGroups,
          actions: [
            AppButton(
              label: l10n.p3AddGroup,
              icon: Icons.group_add_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => _add(context, ref),
            ),
          ],
          child: AsyncRegion<List<ContactGroupInfo>>(
            value: groups,
            loading: const SkeletonRows(rows: 3),
            isEmpty: (items) => items.isEmpty,
            empty: EmptyState(
              compact: true,
              icon: Icons.groups_outlined,
              title: l10n.p3Empty,
              body: l10n.p3ContactGroups,
            ),
            onRetry: () => ref.invalidate(contactGroupsProvider),
            builder: (items) => Wrap(
              spacing: Space.md,
              runSpacing: Space.md,
              children: [
                for (final g in items)
                  SizedBox(
                    width: 280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.groups_outlined, size: 17),
                            const SizedBox(width: Space.sm),
                            Expanded(
                              child: Text(g.name,
                                  style: context.type.heading,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            AppBadge(
                              label: l10n.p3Members(
                                  formatAppCount(g.memberCount, locale)),
                              tone: BadgeTone.info,
                            ),
                          ],
                        ),
                        if (g.memberNames.isNotEmpty)
                          Text(g.memberNames.join('، '),
                              style: context.type.bodySecondary),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.p3PeopleNetwork,
          child: groups.when(
            loading: () => const SkeletonRows(rows: 4),
            error: (_, __) =>
                Text(l10n.p3Empty, style: context.type.bodySecondary),
            data: (items) => LocalGraphView(
              graph: peopleNetworkGraph(items, contactNames),
              height: 340,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 50–53 · Unassigned Rial, envelope goals, sinking funds, cover
// ---------------------------------------------------------------------------

class EnvelopesPhase3Section extends ConsumerStatefulWidget {
  const EnvelopesPhase3Section({super.key});

  @override
  ConsumerState<EnvelopesPhase3Section> createState() =>
      _EnvelopesPhase3SectionState();
}

class _EnvelopesPhase3SectionState
    extends ConsumerState<EnvelopesPhase3Section> {
  final Map<String, Envelope> _local = {};
  int? _localUnassigned;

  Future<void> _allocate(Envelope envelope, int unassignedRial) async {
    final l10n = AppLocalizations.of(context);
    final amount = TextEditingController(
        text: envelope.computedMonthlyShareRial.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text('${l10n.p3Allocate} · ${envelope.name}',
            style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 380,
          child: AppTextField(
            label: l10n.p3AmountRial,
            controller: amount,
            keyboardType: TextInputType.number,
          ),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p3Allocate,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final value = int.tryParse(amount.text.replaceAll(',', '')) ?? 0;
    if (value <= 0) return;
    final res = await ref
        .read(phase3RepositoryProvider)
        .allocateToEnvelope(envelope.id, value);
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() {
        _local[envelope.id] = envelope.copyWith(
            balance: rialString(envelope.balanceRial + value));
        _localUnassigned = unassignedRial - value;
      });
      ref.invalidate(envelopesProvider);
      ref.invalidate(unassignedProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  Future<void> _cover(Envelope target, List<Envelope> all) async {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final sources =
        all.where((e) => e.id != target.id && e.balanceRial > 0).toList();
    if (sources.isEmpty) {
      _snack(context, l10n.p3Empty);
      return;
    }
    var source = sources.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p3OverspendCover, style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.p3CoverBody(
                    formatMoney(rialString(target.overspendRial), 'IRR', locale,
                        unknown: '—'),
                    source.name,
                    target.name,
                  ),
                  style: ctx.type.bodySecondary,
                ),
                const SizedBox(height: Space.md),
                Text(l10n.p3CoverFrom, style: ctx.type.label),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final s in sources)
                      ChoiceChip(
                        label: Text(
                            '${s.name} · ${formatMoney(s.balance, 'IRR', locale, unknown: '—')}'),
                        selected: source.id == s.id,
                        onSelected: (_) => setLocal(() => source = s),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p3Cover,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final result = coverOverspend(source: source, target: target);
    final res = await ref.read(phase3RepositoryProvider).coverEnvelope(
          targetEnvelopeId: target.id,
          sourceEnvelopeId: source.id,
          amountRial: result.movedRial,
        );
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() {
        _local[source.id] = result.source;
        _local[target.id] = result.target;
      });
      ref.invalidate(envelopesProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  Future<void> _addEnvelope() async {
    final l10n = AppLocalizations.of(context);
    final name = TextEditingController();
    final target = TextEditingController();
    var kind = EnvelopeKind.saveByDate;
    String? areaId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p3AddEnvelope, style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(label: l10n.p3EnvelopeName, controller: name),
                const SizedBox(height: Space.md),
                AppTextField(
                    label: l10n.p3AmountRial,
                    controller: target,
                    keyboardType: TextInputType.number),
                const SizedBox(height: Space.md),
                AreaSelectorField(
                  areaId: areaId,
                  onChanged: (area) => setLocal(() => areaId = area?.id),
                ),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final k in EnvelopeKind.values)
                      ChoiceChip(
                        label: Text(envelopeKindLabel(l10n, k)),
                        selected: kind == k,
                        onSelected: (_) => setLocal(() => kind = k),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p3Save,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty || !mounted) return;
    final res = await ref.read(phase3RepositoryProvider).createEnvelope(
          Envelope(
            id: '',
            name: name.text.trim(),
            kind: kind,
            targetAmount:
                target.text.trim().isEmpty ? null : target.text.trim(),
            targetDate: DateTime.now().add(const Duration(days: 180)),
            areaId: areaId,
          ),
        );
    if (!mounted) return;
    if (res.isSuccess) {
      ref.invalidate(envelopesProvider);
      _snack(context, l10n.p3Saved);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final envelopesAsync = ref.watch(envelopesProvider);
    final unassignedAsync = ref.watch(unassignedProvider);
    final unassignedRial =
        _localUnassigned ?? unassignedAsync.value?.amountRial ?? 0;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPanel(
            title: l10n.p3Unassigned,
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet_outlined,
                    size: 22,
                    color: unassignedRial < 0
                        ? context.colors.error
                        : context.colors.accent),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatMoney(rialString(unassignedRial), 'IRR', locale,
                            unknown: '—'),
                        style: context.type.numericLarge.copyWith(
                          color:
                              unassignedRial < 0 ? context.colors.error : null,
                        ),
                      ),
                      Text(l10n.p3UnassignedSub,
                          style: context.type.bodySecondary),
                    ],
                  ),
                ),
                AppButton(
                  label: l10n.p3AddEnvelope,
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: _addEnvelope,
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          AsyncRegion<List<Envelope>>(
            value: envelopesAsync,
            loading: const SkeletonRows(rows: 4),
            isEmpty: (items) => items.isEmpty,
            empty: EmptyState(
              icon: Icons.mail_outline_rounded,
              title: l10n.p3Empty,
              body: l10n.p3EnvelopesSub,
              action: AppButton(
                label: l10n.p3AddEnvelope,
                icon: Icons.add_rounded,
                onPressed: _addEnvelope,
              ),
            ),
            onRetry: () => ref.invalidate(envelopesProvider),
            builder: (serverItems) {
              final items = [
                for (final e in serverItems) _local[e.id] ?? e,
              ];
              final goals = items
                  .where((e) => e.kind != EnvelopeKind.sinkingFund)
                  .toList();
              final sinking = items
                  .where((e) => e.kind == EnvelopeKind.sinkingFund)
                  .toList();
              Widget grid(List<Envelope> list) => Wrap(
                    spacing: Space.md,
                    runSpacing: Space.md,
                    children: [
                      for (final e in list)
                        SizedBox(
                          width: 360,
                          child: EnvelopeCard(
                            envelope: e,
                            onAllocate: (env) => _allocate(env, unassignedRial),
                            onCover: (env) => _cover(env, items),
                          ),
                        ),
                    ],
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.p3Envelopes, style: context.type.sectionTitle),
                  Text(l10n.p3EnvelopesSub, style: context.type.bodySecondary),
                  const SizedBox(height: Space.md),
                  grid(goals),
                  const SizedBox(height: Space.lg),
                  Text(l10n.p3SinkingFunds, style: context.type.sectionTitle),
                  Text(l10n.p3SinkingSub, style: context.type.bodySecondary),
                  const SizedBox(height: Space.md),
                  if (sinking.isEmpty)
                    Text(l10n.p3Empty, style: context.type.bodySecondary)
                  else
                    grid(sinking),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 58 · Note convert menu
// ---------------------------------------------------------------------------

class NoteConvertMenu extends ConsumerWidget {
  const NoteConvertMenu({super.key, required this.note});

  final Note note;

  Future<void> _convert(
      BuildContext context, WidgetRef ref, ConvertKind kind) async {
    final l10n = AppLocalizations.of(context);
    final draft = parseNoteConvert(kind, title: note.title, body: note.body);
    final res =
        await ref.read(phase3RepositoryProvider).convertNote(note.id, draft);
    if (!context.mounted) return;
    if (res.isSuccess) {
      _snack(context, l10n.p3Converted);
    } else {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<ConvertKind>(
      tooltip: l10n.p3ConvertNote,
      color: context.colors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      position: PopupMenuPosition.under,
      onSelected: (kind) => _convert(context, ref, kind),
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: ConvertKind.task,
          child: Row(children: [
            const Icon(Icons.check_circle_outline_rounded, size: 16),
            const SizedBox(width: Space.sm),
            Text(l10n.p3ConvertTask),
          ]),
        ),
        PopupMenuItem(
          value: ConvertKind.project,
          child: Row(children: [
            const Icon(Icons.account_tree_outlined, size: 16),
            const SizedBox(width: Space.sm),
            Text(l10n.p3ConvertProject),
          ]),
        ),
        PopupMenuItem(
          value: ConvertKind.person,
          child: Row(children: [
            const Icon(Icons.person_outline_rounded, size: 16),
            const SizedBox(width: Space.sm),
            Text(l10n.p3ConvertPerson),
          ]),
        ),
        PopupMenuItem(
          value: ConvertKind.expense,
          child: Row(children: [
            const Icon(Icons.payments_outlined, size: 16),
            const SizedBox(width: Space.sm),
            Text(l10n.p3ConvertExpense),
          ]),
        ),
      ],
      child: Chip(
        avatar: const Icon(Icons.transform_rounded, size: 15),
        label: Text(l10n.p3ConvertNote),
              ),
    );
  }
}

// ---------------------------------------------------------------------------
// Standalone page wrappers for routes
// ---------------------------------------------------------------------------

class EnvelopesPage extends StatelessWidget {
  const EnvelopesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3Envelopes, subtitle: l10n.p3EnvelopesSub),
        const SizedBox(height: Space.md),
        const Expanded(child: EnvelopesPhase3Section()),
      ],
    );
  }
}

class PeopleGroupsPage extends StatelessWidget {
  const PeopleGroupsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3ContactGroups, subtitle: l10n.p3PeopleNetwork),
        const SizedBox(height: Space.md),
        const Expanded(
          child: SingleChildScrollView(child: ContactGroupsSection()),
        ),
      ],
    );
  }
}

class RecurringTasksPage extends StatelessWidget {
  const RecurringTasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p3RecurringTasks, subtitle: l10n.p3Recurrence),
        const SizedBox(height: Space.md),
        const Expanded(
          child: SingleChildScrollView(child: RecurringTasksSection()),
        ),
      ],
    );
  }
}
