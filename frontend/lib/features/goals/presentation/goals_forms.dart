import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import 'goals_labels.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../../core/utils/money.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/entity_picker.dart';

/// Desktop: centered dialog; compact: bottom sheet.
Future<void> showGoalsSheet(BuildContext context, Widget child) {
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

Future<bool> confirmGoalsAction(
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

void showGoalsSnack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

Future<DateTime?> pickGoalsDate(BuildContext context, DateTime? initial) {
  final now = DateTime.now();
  return showAppDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 10),
  );
}

/// Menu entries shared by the list row and the detail header.
List<PopupMenuEntry<String>> goalActionMenu(BuildContext context, Goal goal) {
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
    if (goal.status == GoalStatus.notStarted ||
        goal.status == GoalStatus.onHold)
      item('start', l10n.goalsStartAction, Icons.play_arrow_rounded),
    if (goal.status == GoalStatus.inProgress) ...[
      item('complete', l10n.goalsCompleteAction, Icons.check_rounded),
      item('pause', l10n.goalsPauseAction, Icons.pause_rounded),
    ],
    item('edit', l10n.goalsEdit, Icons.edit_outlined),
    if (!goal.isClosed)
      item('cancel', l10n.goalsCancelAction, Icons.cancel_outlined),
    item('delete', l10n.delete, Icons.delete_outline_rounded),
  ];
}

/// Runs a goal menu action. Returns true when the goal was deleted.
Future<bool> handleGoalAction(
    BuildContext context, WidgetRef ref, Goal goal, String action) async {
  final l10n = AppLocalizations.of(context);
  switch (action) {
    case 'edit':
      await showGoalsSheet(context, GoalForm(existing: goal));
      return false;
    case 'delete':
      final ok = await confirmGoalsAction(
        context,
        title: l10n.goalsDeleteTitle,
        body: l10n.goalsDeleteBody(goal.title),
        confirmLabel: l10n.delete,
      );
      if (!ok || !context.mounted) return false;
      final error = await deleteGoal(ref, goal.id);
      if (!context.mounted) return true;
      showGoalsSnack(
          context,
          error == null
              ? l10n.goalsDeleted
              : localizedErrorMessage(l10n, error));
      return error == null;
    case 'complete' || 'cancel':
      final complete = action == 'complete';
      final ok = await confirmGoalsAction(
        context,
        title: complete ? l10n.goalsCompleteTitle : l10n.goalsCancelTitle,
        body: complete
            ? l10n.goalsCompleteBody(goal.title)
            : l10n.goalsCancelBody(goal.title),
        confirmLabel:
            complete ? l10n.goalsCompleteAction : l10n.goalsCancelAction,
        danger: !complete,
      );
      if (!ok || !context.mounted) return false;
      final error = await runGoalAction(ref, goal.id, action);
      if (!context.mounted) return false;
      final success = complete ? l10n.goalsCompleted : l10n.goalsCancelled;
      showGoalsSnack(context,
          error == null ? success : localizedErrorMessage(l10n, error));
      return false;
    case 'start' || 'pause':
      final error = await runGoalAction(ref, goal.id, action);
      if (!context.mounted) return false;
      final success = action == 'start' ? l10n.goalsStarted : l10n.goalsPaused;
      showGoalsSnack(context,
          error == null ? success : localizedErrorMessage(l10n, error));
      return false;
    default:
      return false;
  }
}

/// Horizontal bar driven only by the backend-computed goal percentage (0-100).
class GoalProgressBar extends StatelessWidget {
  const GoalProgressBar({super.key, required this.progress});

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final factor = (progress.percentage / 100).clamp(0.0, 1.0).toDouble();
    return Container(
      height: 6,
      decoration:
          BoxDecoration(color: c.surfaceSunken, borderRadius: Radii.allFull),
      clipBehavior: Clip.antiAlias,
      child: factor <= 0
          ? null
          : FractionallySizedBox(
              widthFactor: factor,
              alignment: AlignmentDirectional.centerStart,
              child:
                  Container(color: progress.isComplete ? c.success : c.accent),
            ),
    );
  }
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
  final T? value;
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
                      ? l10n.goalsNoDate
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
                tooltip: l10n.goalsClearDate,
                onPressed: onClear,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Create / edit form for a goal (`CreateGoalSerializer` / `UpdateGoalSerializer`).
class GoalForm extends ConsumerStatefulWidget {
  const GoalForm({
    super.key,
    this.existing,
    this.initialAreaId,
    this.initialProjectId,
    this.initialProjectTitle,
  });

  final Goal? existing;
  final String? initialAreaId;
  final String? initialProjectId;
  final String? initialProjectTitle;

  @override
  ConsumerState<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<GoalForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _parent;
  late final TextEditingController _outcome;
  String? _outcomeError;
  late GoalType _type;
  DateTime? _start;
  DateTime? _target;
  EntityRef? _project;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  List<String> _tagIds = const [];
  String? _titleError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _parent = TextEditingController(text: existing?.parentGoalId ?? '');
    _outcome = TextEditingController(text: existing?.outcome ?? '');
    _type = existing?.goalType ?? GoalType.longTerm;
    _start = existing?.startDate;
    _target = existing?.targetDate;
    final projectId = existing?.projectId ?? widget.initialProjectId;
    _project = projectId == null
        ? null
        : EntityRef(
            type: EntityTypes.project,
            id: projectId,
            title: widget.initialProjectTitle ?? '',
          );
    _areaId = existing?.areaId ?? widget.initialAreaId;
    _areaName = existing?.areaName;
    _areaColor = existing?.areaColor;
    _tagIds = List.of(existing?.tagIds ?? const []);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _parent.dispose();
    _outcome.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = l10n.goalsTitleRequired);
      return;
    }
    final strict = strictGoalErrors(
      outcome: _outcome.text,
      targetDate: _target,
    );
    if (strict.isNotEmpty) {
      setState(() => _outcomeError = l10n.p2GoalStrictHint);
      return;
    }
    setState(() {
      _titleError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final parent = _parent.text.trim();
    final draft = GoalDraft(
      title: title,
      goalType: _type,
      description: _description.text,
      startDate: _start,
      targetDate: _target,
      parentGoalId: parent.isEmpty ? null : parent,
      projectId: _project?.id,
      areaId: _areaId,
      tagIds: _tagIds,
      outcome: _outcome.text,
    );
    final error = await saveGoal(ref, existing: widget.existing, draft: draft);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(
        SnackBar(
            content: Text(
                widget.existing == null ? l10n.goalsCreated : l10n.goalsSaved)),
      );
      return;
    }
    setState(() => _saving = false);
    showGoalsSnack(context, localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
              title: widget.existing == null ? l10n.goalsNew : l10n.goalsEdit),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.goalsTitleLabel,
            controller: _title,
            autofocus: true,
            errorText: _titleError,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<GoalType>(
            label: l10n.goalsTypeLabel,
            value: _type,
            items: [
              for (final t in GoalType.values)
                DropdownMenuItem(value: t, child: Text(goalTypeLabel(l10n, t))),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _type = v);
            },
          ),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
              label: l10n.goalsDescriptionLabel,
              controller: _description,
              maxLines: 3),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
            label: l10n.p2Outcome,
            controller: _outcome,
            hint: l10n.p2OutcomeHint,
            helper: l10n.p2GoalStrictHint,
            errorText: _outcomeError,
          ),
          const SizedBox(height: Space.formRowGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _DateField(
                  label: l10n.goalsStartDateLabel,
                  value: _start,
                  onPick: () async {
                    final picked = await pickGoalsDate(context, _start);
                    if (picked != null && mounted) {
                      setState(() => _start = picked);
                    }
                  },
                  onClear: () => setState(() => _start = null),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _DateField(
                  label: l10n.goalsTargetDateLabel,
                  value: _target,
                  onPick: () async {
                    final picked = await pickGoalsDate(context, _target);
                    if (picked != null && mounted) {
                      setState(() => _target = picked);
                    }
                  },
                  onClear: () => setState(() => _target = null),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
            label: l10n.goalsParentLabel,
            controller: _parent,
            hint: l10n.goalsParentHint,
          ),
          const SizedBox(height: Space.formRowGap),
          EntityRefField(
            label: l10n.formProjectLabel,
            types: const [EntityTypes.project],
            value: _project,
            onChanged: (value) => setState(() => _project = value),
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

/// Create / edit form for a key result (`CreateKeyResultSerializer` /
/// `UpdateKeyResultSerializer`). Type is create-only: the update serializer
/// does not accept it, so the dropdown only shows when creating.
String _entityTypeForSource(String? sourceType) => switch (sourceType) {
      'habit_adherence' => EntityTypes.habit,
      'project_completion' => EntityTypes.project,
      'note_pages' => EntityTypes.note,
      'envelope_balance' => EntityTypes.transaction,
      _ => EntityTypes.task,
    };

class KeyResultForm extends ConsumerStatefulWidget {
  const KeyResultForm({super.key, required this.goalId, this.existing});

  final String goalId;
  final KeyResult? existing;

  @override
  ConsumerState<KeyResultForm> createState() => _KeyResultFormState();
}

class _KeyResultFormState extends ConsumerState<KeyResultForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _target;
  late final TextEditingController _unit;
  late final TextEditingController _weight;
  late KeyResultType _type;
  String? _sourceType;
  EntityRef? _source;
  String? _titleError;
  String? _numberError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final kr = widget.existing;
    _title = TextEditingController(text: kr?.title ?? '');
    _description = TextEditingController(text: kr?.description ?? '');
    _target = TextEditingController(
        text: kr == null ? '' : formatMetric(kr.targetValue));
    _unit = TextEditingController(text: kr?.unit ?? '');
    _weight = TextEditingController(text: kr?.weight.toString() ?? '1');
    _type = kr?.keyResultType ?? KeyResultType.number;
    _sourceType = kr?.sourceType;
    _source = kr?.sourceId == null
        ? null
        : EntityRef(
            type: _entityTypeForSource(kr!.sourceType),
            id: kr.sourceId!,
            title: kr.sourceLabel ?? '',
          );
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    _unit.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    final target = double.tryParse(_target.text.trim());
    final weight = int.tryParse(_weight.text.trim());
    if (title.isEmpty || target == null || weight == null) {
      setState(() {
        _titleError = title.isEmpty ? l10n.goalsTitleRequired : null;
        _numberError =
            target == null || weight == null ? l10n.goalsNumberRequired : null;
      });
      return;
    }
    setState(() {
      _titleError = null;
      _numberError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final error = await saveKeyResult(
      ref,
      goalId: widget.goalId,
      existing: widget.existing,
      draft: KeyResultDraft(
        goalId: widget.goalId,
        title: title,
        description: _description.text,
        keyResultType: _type,
        // New key results start at 0; progress is set via the progress form.
        initialValue: widget.existing?.initialValue ?? 0,
        targetValue: target,
        // Currency key results default to rial when no unit is typed.
        unit: _unit.text.trim().isEmpty && _type == KeyResultType.currency
            ? defaultCurrencyCode
            : _unit.text,
        weight: weight,
        sourceType: _sourceType,
        sourceId: _source?.id,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(widget.existing == null
              ? l10n.goalsKeyResultCreated
              : l10n.goalsKeyResultSaved),
        ),
      );
      return;
    }
    setState(() => _saving = false);
    showGoalsSnack(context, localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
              title: widget.existing == null
                  ? l10n.goalsKeyResultAdd
                  : l10n.goalsKeyResultEdit),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.goalsKeyResultTitleLabel,
            controller: _title,
            autofocus: true,
            errorText: _titleError,
          ),
          if (widget.existing == null) ...[
            const SizedBox(height: Space.formRowGap),
            _LabeledDropdown<KeyResultType>(
              label: l10n.goalsKeyResultTypeLabel,
              value: _type,
              items: [
                for (final t in KeyResultType.values)
                  DropdownMenuItem(
                      value: t, child: Text(keyResultTypeLabel(l10n, t))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
          ],
          const SizedBox(height: Space.formRowGap),
          AppTextField(
              label: l10n.goalsKeyResultDescriptionLabel,
              controller: _description,
              maxLines: 2),
          const SizedBox(height: Space.formRowGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.goalsKeyResultTargetLabel,
                  controller: _target,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  errorText: _numberError,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: AppTextField(
                    label: l10n.goalsKeyResultUnitLabel, controller: _unit),
              ),
            ],
          ),
          const SizedBox(height: Space.formRowGap),
          _LabeledDropdown<String?>(
            label: l10n.p2KrSource,
            value: _sourceType,
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(krSourceLabel(l10n, null)),
              ),
              for (final source in krSourceTypes)
                DropdownMenuItem<String?>(
                  value: source,
                  child: Text(krSourceLabel(l10n, source)),
                ),
            ],
            onChanged: (v) => setState(() {
              _sourceType = v;
              _source = null;
            }),
          ),
          if (_sourceType != null && _sourceType != 'tasks_completed') ...[
            const SizedBox(height: Space.formRowGap),
            EntityRefField(
              label: l10n.p2KrSourcePick,
              types: [_entityTypeForSource(_sourceType)],
              value: _source,
              onChanged: (value) => setState(() => _source = value),
            ),
          ],
          const SizedBox(height: Space.formRowGap),
          AppTextField(
            label: l10n.goalsKeyResultWeightLabel,
            controller: _weight,
            keyboardType: TextInputType.number,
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

/// Form for `POST /key-results/{id}/progress/`.
class KeyResultProgressForm extends ConsumerStatefulWidget {
  const KeyResultProgressForm(
      {super.key, required this.goalId, required this.keyResult});

  final String goalId;
  final KeyResult keyResult;

  @override
  ConsumerState<KeyResultProgressForm> createState() =>
      _KeyResultProgressFormState();
}

class _KeyResultProgressFormState extends ConsumerState<KeyResultProgressForm> {
  late final TextEditingController _value;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _value = TextEditingController(
        text: formatMetric(widget.keyResult.currentValue));
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final value = double.tryParse(_value.text.trim());
    if (value == null) {
      setState(() => _error = l10n.goalsNumberRequired);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final error = await updateKeyResultProgress(
      ref,
      goalId: widget.goalId,
      keyResultId: widget.keyResult.id,
      currentValue: value,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(
          SnackBar(content: Text(l10n.goalsKeyResultProgressUpdated)));
      return;
    }
    setState(() => _saving = false);
    showGoalsSnack(context, localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kr = widget.keyResult;
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(title: l10n.goalsKeyResultProgressTitle),
          const SizedBox(height: Space.md),
          Text(kr.title,
              style: context.type.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: Space.xs),
          Text(
            '${l10n.goalsKeyResultCurrent}: ${formatMetric(kr.currentValue)}  ·  '
                    '${l10n.goalsKeyResultTarget}: ${formatMetric(kr.targetValue)} ${kr.unit}'
                .trim(),
            style: context.type.caption,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.goalsKeyResultProgressLabel,
            controller: _value,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            errorText: _error,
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

/// Create / edit form for a milestone (`CreateMilestoneSerializer` /
/// `UpdateMilestoneSerializer`).
class MilestoneForm extends ConsumerStatefulWidget {
  const MilestoneForm({super.key, required this.goalId, this.existing});

  final String goalId;
  final GoalMilestone? existing;

  @override
  ConsumerState<MilestoneForm> createState() => _MilestoneFormState();
}

class _MilestoneFormState extends ConsumerState<MilestoneForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  DateTime? _due;
  String? _titleError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _description =
        TextEditingController(text: widget.existing?.description ?? '');
    _due = widget.existing?.dueDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = l10n.goalsTitleRequired);
      return;
    }
    setState(() {
      _titleError = null;
      _saving = true;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final error = await saveMilestone(
      ref,
      goalId: widget.goalId,
      existing: widget.existing,
      draft: MilestoneDraft(
        goalId: widget.goalId,
        title: title,
        description: _description.text,
        dueDate: _due,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(widget.existing == null
              ? l10n.goalsMilestoneCreated
              : l10n.goalsMilestoneSaved),
        ),
      );
      return;
    }
    setState(() => _saving = false);
    showGoalsSnack(context, localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
              title: widget.existing == null
                  ? l10n.goalsMilestoneAdd
                  : l10n.goalsMilestoneEdit),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.goalsMilestoneTitleLabel,
            controller: _title,
            autofocus: true,
            errorText: _titleError,
          ),
          const SizedBox(height: Space.formRowGap),
          AppTextField(
              label: l10n.goalsMilestoneDescriptionLabel,
              controller: _description,
              maxLines: 2),
          const SizedBox(height: Space.formRowGap),
          _DateField(
            label: l10n.goalsMilestoneDueLabel,
            value: _due,
            onPick: () async {
              final picked = await pickGoalsDate(context, _due);
              if (picked != null && mounted) setState(() => _due = picked);
            },
            onClear: () => setState(() => _due = null),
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
