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
import '../../boards/domain/boards.dart';
import '../domain/habit.dart';
import 'habits_controller.dart';
import 'habits_labels.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/presentation/entity_picker.dart';

/// Desktop: centered dialog; compact: bottom sheet.
Future<void> showHabitsSheet(BuildContext context, Widget child) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: BoxDecoration(
            color: ctx.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child:
              SafeArea(top: false, child: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(child: child),
      ),
    ),
  );
}

Future<bool> confirmHabitsAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool danger = true,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(title, style: ctx.type.sectionTitle),
      content: Text(body, style: ctx.type.bodySecondary),
      actions: [
        AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false)),
        AppButton(
          label: confirmLabel,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showHabitsSnack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

Future<DateTime?> pickHabitsDate(BuildContext context, DateTime? initial) {
  final now = DateTime.now();
  return showAppDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 10),
  );
}

/// Menu entries for one habit row.
List<PopupMenuEntry<String>> habitActionMenu(
    BuildContext context, Habit habit) {
  final l10n = AppLocalizations.of(context);
  PopupMenuItem<String> item(String value, String label, IconData icon) =>
      PopupMenuItem(
        value: value,
        height: 36,
        child: Row(
          children: [
            Icon(icon, size: 15, color: context.colors.textSecondary),
            const SizedBox(width: Space.sm),
            Text(label, style: context.type.body),
          ],
        ),
      );
  return [
    if (habit.status == HabitStatus.paused ||
        habit.status == HabitStatus.completed)
      item('activate', l10n.habitsActivateAction, Icons.play_arrow_rounded),
    if (habit.status == HabitStatus.active)
      item('pause', l10n.habitsPauseAction, Icons.pause_rounded),
    if (habit.status == HabitStatus.archived)
      item('unarchive', l10n.habitsUnarchiveAction, Icons.unarchive_outlined)
    else
      item('archive', l10n.habitsArchiveAction, Icons.archive_outlined),
    item('edit', l10n.habitsEdit, Icons.edit_outlined),
    item('delete', l10n.delete, Icons.delete_outline_rounded),
  ];
}

String _formatMetric(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(title, style: context.type.sectionTitle)),
        AppIconButton(
          icon: Icons.close_rounded,
          tooltip: l10n.close,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        DropdownButtonFormField<T>(
          initialValue: value,
          isDense: true,
          isExpanded: true,
          dropdownColor: c.surfaceRaised,
          style: t.body.copyWith(color: c.textPrimary),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.calendar_today_rounded, size: 14),
                label: Text(
                  value == null
                      ? l10n.habitsNoDate
                      : formatAppDate(value!, locale),
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, Space.controlHeight),
                  foregroundColor: c.textPrimary,
                  side: BorderSide(color: c.borderStrong),
                  shape:
                      const RoundedRectangleBorder(borderRadius: Radii.allSm),
                  textStyle: t.body,
                ),
              ),
            ),
            if (value != null && onClear != null) ...[
              const SizedBox(width: Space.xs),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.habitsClearDate,
                onPressed: onClear,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Create / edit form for a habit (`CreateHabitSerializer` / `UpdateHabitSerializer`).
class HabitForm extends ConsumerStatefulWidget {
  const HabitForm({super.key, this.existing, this.initialAreaId});

  final Habit? existing;
  final String? initialAreaId;

  @override
  ConsumerState<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<HabitForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _interval;
  late final TextEditingController _target;
  late final TextEditingController _cue;
  late String _kind;
  String? _stackPeriod;
  late bool _waitlisted;
  late HabitScheduleType _scheduleType;
  late HabitFrequency _frequency;
  late String _goalTypeWire;
  late Set<int> _weekdays;
  late List<int> _monthDays;
  late String _rrule;
  String? _reminderTime;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _goalTargetDate;
  String? _titleError;
  String? _numberError;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  List<String> _tagIds = const [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final schedule = existing?.schedule;
    final goal = existing?.goal;
    _title = TextEditingController(text: existing?.title ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _cue = TextEditingController(text: existing?.cue ?? '');
    _kind = existing?.kind ?? 'build';
    _stackPeriod = existing?.stackPeriod;
    _waitlisted = existing?.isWaitlisted ?? false;
    _interval =
        TextEditingController(text: (schedule?.interval ?? 1).toString());
    _scheduleType = schedule?.scheduleType ?? HabitScheduleType.daily;
    _frequency = schedule?.frequency ?? HabitFrequency.daily;
    _weekdays = {...?schedule?.weekdays};
    _monthDays = schedule?.monthDays ?? const [];
    _rrule = schedule?.rrule ?? '';
    _reminderTime = schedule?.reminderTime;
    _startDate = existing?.startDate;
    _endDate = existing?.endDate;
    _areaId = existing?.areaId ?? widget.initialAreaId;
    _areaName = existing?.areaName;
    _areaColor = existing?.areaColor;
    _tagIds = List.of(existing?.tagIds ?? const []);
    _goalTypeWire = goal == null ? '' : goal.goalType.wire;
    _goalTargetDate = goal?.targetDate;
    _target = TextEditingController(
      text: goal != null && goal.targetValue > 0
          ? goal.targetValue.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _interval.dispose();
    _target.dispose();
    _cue.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    final interval = int.tryParse(_interval.text.trim());
    final targetText = _target.text.trim();
    final target = targetText.isEmpty ? null : int.tryParse(targetText);
    final badInterval = interval == null || interval < 1;
    final badTarget = targetText.isNotEmpty && target == null;
    if (title.isEmpty || badInterval || badTarget) {
      setState(() {
        _titleError = title.isEmpty ? l10n.habitsTitleRequired : null;
        _numberError =
            badInterval || badTarget ? l10n.habitsNumberInvalid : null;
      });
      return;
    }
    setState(() {
      _titleError = null;
      _numberError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final goalType =
        _goalTypeWire.isEmpty ? null : HabitGoalType.fromWire(_goalTypeWire);
    final draft = HabitDraft(
      title: title,
      description: _description.text,
      scheduleType: _scheduleType,
      frequency: _frequency,
      interval: interval,
      weekdays: _scheduleType == HabitScheduleType.weekly
          ? (_weekdays.toList()..sort())
          : const [],
      monthDays: _monthDays,
      rrule: _rrule,
      reminderTime: _reminderTime,
      goalType: goalType,
      goalTargetValue: goalType == null ? null : (target ?? 0),
      goalTargetDate: goalType == null ? null : _goalTargetDate,
      startDate: _startDate,
      endDate: _endDate,
      areaId: _areaId,
      tagIds: _tagIds,
      kind: _kind,
      cue: _cue.text,
      stackPeriod: _stackPeriod,
      // Cap: a brand-new habit beyond the active cap joins the waitlist.
      isWaitlisted: _waitlisted ||
          (widget.existing == null &&
              habitCapReached(
                (ref.read(habitsControllerProvider).value?.items ?? const [])
                    .where((h) =>
                        h.status == HabitStatus.active && !h.isWaitlisted)
                    .length,
              )),
    );
    final error = await saveHabit(ref, existing: widget.existing, draft: draft);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(
        SnackBar(
            content: Text(widget.existing == null
                ? l10n.habitsCreated
                : l10n.habitsSaved)),
      );
      return;
    }
    setState(() => _saving = false);
    showHabitsSnack(context, localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hintStyle = context.type.bodySecondary;
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
              title:
                  widget.existing == null ? l10n.habitsNew : l10n.habitsEdit),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.habitsTitleLabel,
            controller: _title,
            autofocus: true,
            errorText: _titleError,
          ),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
              label: l10n.habitsDescriptionLabel,
              controller: _description,
              maxLines: 2),
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<String>(
            label: l10n.p2HabitKind,
            value: _kind,
            items: [
              DropdownMenuItem(value: 'build', child: Text(l10n.p2HabitBuild)),
              DropdownMenuItem(value: 'break', child: Text(l10n.p2HabitBreak)),
              DropdownMenuItem(
                  value: 'maintain', child: Text(l10n.p2HabitMaintain)),
            ],
            onChanged: (v) => setState(() => _kind = v ?? 'build'),
          ),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
            label: l10n.p2HabitCue,
            controller: _cue,
            hint: l10n.p2HabitCueHint,
          ),
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<String?>(
            label: l10n.p2HabitStack,
            value: _stackPeriod,
            items: [
              DropdownMenuItem<String?>(
                  value: null, child: Text(l10n.p2HabitStackNone)),
              DropdownMenuItem<String?>(
                  value: 'morning', child: Text(l10n.p2HabitStackMorning)),
              DropdownMenuItem<String?>(
                  value: 'evening', child: Text(l10n.p2HabitStackEvening)),
            ],
            onChanged: (v) => setState(() => _stackPeriod = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.p2HabitWaitlisted, style: hintStyle),
            value: _waitlisted,
            onChanged: (v) => setState(() => _waitlisted = v),
          ),
          if (widget.existing == null &&
              habitCapReached(
                (ref.watch(habitsControllerProvider).value?.items ?? const [])
                    .where((h) =>
                        h.status == HabitStatus.active && !h.isWaitlisted)
                    .length,
              ))
            AppNotice(message: l10n.p2HabitCapReached, tone: BadgeTone.warning),
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<HabitScheduleType>(
            label: l10n.habitsScheduleTypeLabel,
            value: _scheduleType,
            items: [
              for (final s in HabitScheduleType.values)
                DropdownMenuItem(
                    value: s, child: Text(habitScheduleTypeLabel(l10n, s))),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _scheduleType = v);
            },
          ),
          const SizedBox(height: Space.formRowGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _LabeledDropdown<HabitFrequency>(
                  label: l10n.habitsFrequencyLabel,
                  value: _frequency,
                  items: [
                    for (final f in HabitFrequency.values)
                      DropdownMenuItem(
                          value: f, child: Text(habitFrequencyLabel(l10n, f))),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _frequency = v);
                  },
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: AppTextField(
                  label: l10n.habitsIntervalLabel,
                  controller: _interval,
                  keyboardType: TextInputType.number,
                  errorText: _numberError,
                ),
              ),
            ],
          ),
          if (_scheduleType == HabitScheduleType.weekly) ...[
            const SizedBox(height: Space.formRowGap),
            Text(l10n.habitsWeekdaysLabel, style: hintStyle),
            const SizedBox(height: Space.xs),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                // Backend weekdays are 0=Monday..6=Sunday; the week is
                // always shown Saturday-first without changing values.
                for (final d in const [5, 6, 0, 1, 2, 3, 4])
                  FilterChip(
                    label: Text(habitWeekdayLabel(l10n, d)),
                    selected: _weekdays.contains(d),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _weekdays.add(d);
                      } else {
                        _weekdays.remove(d);
                      }
                    }),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<String>(
            label: l10n.habitsGoalTypeLabel,
            value: _goalTypeWire,
            items: [
              DropdownMenuItem(value: '', child: Text(l10n.habitsNone)),
              for (final g in HabitGoalType.values)
                DropdownMenuItem(
                    value: g.wire, child: Text(habitGoalTypeLabel(l10n, g))),
            ],
            onChanged: (v) => setState(() => _goalTypeWire = v ?? ''),
          ),
          if (_goalTypeWire.isNotEmpty) ...[
            const SizedBox(height: Space.formRowGap),
            AppTextField(
              label: l10n.habitsGoalTargetLabel,
              controller: _target,
              hint: l10n.habitsGoalTargetHint,
              keyboardType: TextInputType.number,
            ),
          ],
          const SizedBox(height: Space.formRowGap),
          _DateField(
            label: l10n.habitsStartDateLabel,
            value: _startDate,
            onPick: () async {
              final picked = await pickHabitsDate(context, _startDate);
              if (picked != null && mounted) {
                setState(() => _startDate = picked);
              }
            },
            onClear: () => setState(() => _startDate = null),
          ),
          const SizedBox(height: Space.formRowGap),
          AreaSelectorField(
            areaId: _areaId,
            areaName: _areaName,
            areaColor: _areaColor,
            onChanged: (area) => setState(() {
              _areaId = area?.id;
              _areaName = area?.name;
              _areaColor = area?.color;
            }),
          ),
          const SizedBox(height: Space.formRowGap),
          TagSelectorField(
            tagIds: _tagIds,
            onChanged: (ids) => setState(() => _tagIds = ids),
          ),
          const SizedBox(height: Space.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: l10n.cancel,
                variant: AppButtonVariant.ghost,
                onPressed:
                    _saving ? null : () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: Space.sm),
              AppButton(label: l10n.save, loading: _saving, onPressed: _save),
            ],
          ),
        ],
      ),
    );
  }
}

/// Server statistics and recent completions for one habit
/// (`GET /habits/{id}/statistics/` + `GET /habits/{id}/completions/`).
class HabitHistoryPanel extends ConsumerWidget {
  const HabitHistoryPanel({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final detail = ref.watch(habitDetailProvider(habitId));

    return AsyncRegion<HabitDetailData>(
      value: detail,
      loading: const SkeletonRows(rows: 3),
      onRetry: () => ref.invalidate(habitDetailProvider(habitId)),
      builder: (data) {
        final s = data.statistics;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.sm,
              children: [
                _Stat(
                    label: l10n.habitsTotalCompletions,
                    value: '${s.totalCompletions}'),
                _Stat(
                    label: l10n.habitsTotalScheduled,
                    value: '${s.totalScheduled}'),
                _Stat(
                    label: l10n.habitsCurrentStreak,
                    value: '${s.currentStreak}'),
                _Stat(
                    label: l10n.habitsLongestStreakLabel,
                    value: '${s.longestStreak}'),
                _Stat(
                  label: l10n.habitsCompletionRate,
                  value: l10n.habitsRateValue(_formatMetric(s.completionRate)),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            if (data.completions.isEmpty)
              EmptyState(
                compact: true,
                title: l10n.habitsCompletionsEmpty,
                body: l10n.habitsCompletionsEmptyBody,
              )
            else
              for (final c in data.completions.take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.completionDate == null
                              ? '—'
                              : formatAppDate(c.completionDate!, locale),
                          style: t.body,
                        ),
                      ),
                      AppBadge(
                          label: completionStatusLabel(l10n, c.status),
                          tone: completionStatusTone(c.status)),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.caption),
        const SizedBox(height: 2),
        Text(value, style: t.heading),
      ],
    );
  }
}
