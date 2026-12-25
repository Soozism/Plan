import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../../boards/presentation/module_boards.dart';
import '../../overview/presentation/overview_page.dart' show TaskRow;
import '../data/planner_repository.dart';
import '../domain/planner_task.dart';
import 'tasks_controller.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/entity_picker.dart';
import '../../relations/presentation/related_panel.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  TaskStatus? _status;
  ViewLayout _layout = ViewLayout.list;
  String _ordering = '-created_at';
  String? _areaId;
  static const _orderingOptions = {
    '-created_at': 'Newest',
    'due_date': 'Due date',
    '-priority': 'Priority',
    'title': 'Title',
  };

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _apply({int? page}) {
    ref.read(tasksControllerProvider.notifier).applyFilter(
          TaskQuery(
            search: _search.text.trim().isEmpty ? null : _search.text.trim(),
            statuses: _status == null ? const [] : [_status!],
            ordering: _ordering,
            areaId: _areaId,
            page: page ?? 1,
          ),
        );
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _apply);
  }

  Future<void> _delete(PlannerTask task) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.tasksDeleteTitle, style: ctx.type.sectionTitle),
        content: Text(
          l10n.tasksDeleteBody(task.title),
          style: ctx.type.bodySecondary,
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.delete,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error =
        await ref.read(tasksControllerProvider.notifier).delete(task.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (error != null) {
      messenger?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.tasksDeleted)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(tasksControllerProvider);
    final currentQueryState = tasks.value;
    final hasFilters = _search.text.trim().isNotEmpty || _status != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navTasks,
          subtitle: currentQueryState == null
              ? null
              : l10n.tasksTotal(currentQueryState.total),
          actions: [
            AppButton(
              label: l10n.p3RecurringTasks,
              icon: Icons.repeat_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/planner/recurring'),
            ),
            AppButton(
              label: l10n.tasksNew,
              icon: Icons.add_rounded,
              onPressed: () => showTaskEditor(context, ref),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        AreaFilterChips(
          selectedAreaId: _areaId,
          onChanged: (areaId) {
            setState(() => _areaId = areaId);
            _apply();
          },
        ),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SizedBox(
                width: 280,
                child: AppSearchField(
                  controller: _search,
                  hint: 'Search tasks…',
                  onChanged: _onSearchChanged,
                  onSubmitted: (_) => _apply(),
                ),
              ),
            ),
            _StatusFilter(
              value: _status,
              onChanged: (v) {
                setState(() => _status = v);
                _apply();
              },
            ),
            PopupMenuButton<String>(
              tooltip: 'Sort',
              color: context.colors.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: (v) {
                setState(() => _ordering = v);
                _apply();
              },
              itemBuilder: (ctx) => [
                for (final e in _orderingOptions.entries)
                  PopupMenuItem(
                    value: e.key,
                    height: 44,
                    child: Row(
                      children: [
                        Icon(
                          e.key == _ordering
                              ? Icons.check_rounded
                              : Icons.sort_rounded,
                          size: 15,
                          color: ctx.colors.textSecondary,
                        ),
                        const SizedBox(width: Space.sm),
                        Text(e.value, style: ctx.type.body),
                      ],
                    ),
                  ),
              ],
              child: Container(
                height: Space.controlHeight,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: Radii.allMd,
                  border: Border.all(color: context.colors.borderStrong),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sort_rounded,
                      size: 15,
                      color: context.colors.textSecondary,
                    ),
                    const SizedBox(width: Space.xs),
                    Text(
                      _orderingOptions[_ordering] ?? 'Sort',
                      style: context.type.bodySecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        ViewSwitcherBar(
          module: 'tasks',
          layout: _layout,
          groupBy: 'status',
          onLayoutChanged: (v) => setState(() => _layout = v),
        ),
        const SizedBox(height: Space.md),
        if (_layout == ViewLayout.board)
          Expanded(
            child: TasksBoard(
              onTapTask: (task) => showTaskEditor(context, ref, task: task),
            ),
          )
        else
          Expanded(
            child: AppPanel(
              flush: true,
              child: AsyncRegion<TaskListState>(
                value: tasks,
                loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 8),
                ),
                isEmpty: (s) => s.items.isEmpty,
                empty: EmptyState(
                  title: hasFilters
                      ? 'No tasks match these filters'
                      : 'No tasks yet',
                  body: hasFilters
                      ? 'Try a different search or clear the status filter.'
                      : 'Create your first task, or use Quick Capture from anywhere.',
                  icon: hasFilters
                      ? Icons.search_off_rounded
                      : Icons.check_circle_outline_rounded,
                  action: hasFilters
                      ? AppButton(
                          label: l10n.projectsClearFilters,
                          variant: AppButtonVariant.secondary,
                          onPressed: () {
                            _search.clear();
                            setState(() => _status = null);
                            _apply();
                          },
                        )
                      : AppButton(
                          label: l10n.tasksNew,
                          icon: Icons.add_rounded,
                          onPressed: () => showTaskEditor(context, ref),
                        ),
                ),
                onRetry: () =>
                    ref.read(tasksControllerProvider.notifier).refresh(),
                builder: (s) => Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => ref
                            .read(tasksControllerProvider.notifier)
                            .refresh(),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: s.items.length,
                          itemExtent: null,
                          itemBuilder: (context, index) {
                            final task = s.items[index];
                            return _TaskListRow(
                              task: task,
                              onTap: () =>
                                  showTaskEditor(context, ref, task: task),
                              onDelete: () => _delete(task),
                              onToggle: () async {
                                final error = await toggleTaskCompletion(
                                  ref,
                                  task,
                                );
                                if (error != null && context.mounted) {
                                  ScaffoldMessenger.maybeOf(context)
                                      ?.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        localizedErrorMessage(l10n, error),
                                      ),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    if (s.hasNext)
                      Padding(
                        padding: const EdgeInsets.all(Space.sm),
                        child: AppButton(
                          label: l10n.tasksLoadMore,
                          variant: AppButtonVariant.ghost,
                          onPressed: () => ref
                              .read(tasksControllerProvider.notifier)
                              .loadMore(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.value, required this.onChanged});
  final TaskStatus? value;
  final ValueChanged<TaskStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final options = <(TaskStatus?, String)>[
      (null, 'All'),
      (TaskStatus.inbox, 'Inbox'),
      (TaskStatus.todo, 'To do'),
      (TaskStatus.inProgress, 'In progress'),
      (TaskStatus.done, 'Done'),
    ];
    return Container(
      height: Space.controlHeight,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (status, label) in options)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Material(
                color: value == status ? c.surface : Colors.transparent,
                borderRadius: Radii.allSm,
                child: InkWell(
                  borderRadius: Radii.allSm,
                  onTap: () => onChanged(status),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: Text(
                      label,
                      style: t.label.copyWith(
                        color:
                            value == status ? c.textPrimary : c.textSecondary,
                        fontWeight:
                            value == status ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskListRow extends StatelessWidget {
  const _TaskListRow({
    required this.task,
    required this.onTap,
    required this.onDelete,
    required this.onToggle,
  });
  final PlannerTask task;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TaskRow(
      task: task,
      showDate: true,
      onTap: onTap,
      onToggle: onToggle,
      trailing: PopupMenuButton<String>(
        tooltip: AppLocalizations.of(context).navTasks,
        color: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        position: PopupMenuPosition.under,
        icon: Icon(Icons.more_horiz_rounded, size: 18, color: c.textTertiary),
        onSelected: (v) {
          if (v == 'edit') onTap();
          if (v == 'delete') onDelete();
        },
        itemBuilder: (ctx) => [
          PopupMenuItem(
            value: 'edit',
            height: 44,
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 15, color: c.textSecondary),
                const SizedBox(width: Space.sm),
                Text(AppLocalizations.of(ctx).edit, style: ctx.type.body),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            height: 44,
            child: Row(
              children: [
                Icon(Icons.delete_outline_rounded, size: 15, color: c.error),
                const SizedBox(width: Space.sm),
                Text(AppLocalizations.of(ctx).delete,
                    style: ctx.type.body.copyWith(color: c.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Create/edit task dialog. Desktop: dialog; mobile: bottom sheet.
Future<void> showTaskEditor(
  BuildContext context,
  WidgetRef ref, {
  PlannerTask? task,
  TaskStatus initialStatus = TaskStatus.todo,
  String? initialAreaId,
  EntityRef? initialProject,
  EntityRef? initialGoal,
  List<EntityRef> initialPeople = const [],
}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _TaskEditor(
    task: task,
    initialStatus: initialStatus,
    initialAreaId: initialAreaId,
    initialProject: initialProject,
    initialGoal: initialGoal,
    initialPeople: initialPeople,
  );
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
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(child: body),
          ),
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
        child: SingleChildScrollView(child: body),
      ),
    ),
  );
}

class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor({
    this.task,
    this.initialStatus = TaskStatus.todo,
    this.initialAreaId,
    this.initialProject,
    this.initialGoal,
    this.initialPeople = const [],
  });
  final PlannerTask? task;
  final TaskStatus initialStatus;
  final String? initialAreaId;
  final EntityRef? initialProject;
  final EntityRef? initialGoal;
  final List<EntityRef> initialPeople;

  @override
  ConsumerState<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends ConsumerState<_TaskEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _estimate;
  late TaskPriority _priority;
  late TaskStatus _status;
  DateTime? _dueDate;
  DateTime? _startDate;
  Horizon? _horizon;
  EntityRef? _project;
  String? _nodeId;
  EntityRef? _goal;
  List<EntityRef> _people = const [];
  List<String> _tagIds = const [];
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _estimate = TextEditingController(
      text: t?.estimatedMinutes?.toString() ?? '',
    );
    _priority = t?.priority ?? TaskPriority.medium;
    _status = t?.status ?? widget.initialStatus;
    _dueDate = t?.dueDate;
    _startDate = t?.startDate;
    _horizon = Horizon.fromWire(t?.horizon);
    _project = t?.projectId == null
        ? widget.initialProject
        : EntityRef(
            type: EntityTypes.project,
            id: t!.projectId!,
            title: t.projectName ?? '',
          );
    _nodeId = t?.projectNodeId;
    _goal = t?.goalId == null
        ? widget.initialGoal
        : EntityRef(
            type: EntityTypes.goal,
            id: t!.goalId!,
            title: t.goalTitle ?? '',
          );
    _people = t == null
        ? List.of(widget.initialPeople)
        : [
            for (final id in t.contactIds)
              EntityRef(type: EntityTypes.contact, id: id, title: ''),
          ];
    _tagIds = List.of(t?.tagIds ?? const []);
    _areaId = t?.areaId ?? widget.initialAreaId;
    _areaName = t?.areaName;
    _areaColor = t?.areaColor;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _estimate.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(
        () =>
            _dueDate = DateTime(picked.year, picked.month, picked.day, 23, 59),
      );
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'title': [l10n.tasksTitleRequired],
          },
        ),
      );
      return;
    }
    final estimateText = _estimate.text.trim();
    if (estimateText.isNotEmpty &&
        (int.tryParse(estimateText) == null || int.parse(estimateText) < 0)) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'estimate': [l10n.tasksEstimateInvalid],
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final estimate = int.tryParse(_estimate.text.trim());
    final existing = widget.task;
    final AppError? error;
    if (existing == null) {
      error = await ref.read(tasksControllerProvider.notifier).create(
            TaskDraft(
              title: _title.text,
              description: _description.text,
              priority: _priority,
              status: _status,
              startDate: _startDate,
              dueDate: _dueDate,
              horizon: _horizon?.wire,
              estimatedMinutes: estimate,
              projectId: _project?.id,
              projectNodeId: _nodeId,
              goalId: _goal?.id,
              contactIds: _people.map((e) => e.id).toList(),
              tagIds: _tagIds,
              areaId: _areaId,
            ),
          );
    } else {
      error = await ref.read(tasksControllerProvider.notifier).updateTask(
        existing.id,
        {
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'priority': _priority.wire,
          'status': _status.wire,
          'due_date': _dueDate?.toUtc().toIso8601String(),
          'start_date': _startDate?.toUtc().toIso8601String(),
          if (_horizon != null) 'horizon': _horizon!.wire,
          'estimated_duration': estimate,
          'project': _project?.id,
          'project_node': _nodeId,
          'goal': _goal?.id,
          'contacts': _people.map((e) => e.id).toList(),
          'contact_ids': _people.map((e) => e.id).toList(),
          'tags': _tagIds,
          'tag_ids': _tagIds,
          'area_id': _areaId,
        },
      );
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      // Today/overdue widgets must reflect the change.
      ref.invalidate(todayTasksProvider);
      ref.invalidate(overdueTasksProvider);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isEdit = widget.task != null;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(isEdit ? l10n.tasksEdit : l10n.tasksNew,
                  style: t.sectionTitle),
              const Spacer(),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: localizedErrorMessage(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.goalsTitleLabel,
            helper: l10n.tasksTitleRequired,
            controller: _title,
            autofocus: !isEdit,
            errorText: _error is ValidationError
                ? (_error as ValidationError).fieldErrors['title']?.first
                : null,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.calendarDescription,
            controller: _description,
            maxLines: 3,
            hint: l10n.tasksDescriptionHint,
          ),
          const SizedBox(height: Space.md),
          Text(l10n.p2Horizons, style: t.label),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final horizon in Horizon.values)
                ChoiceChip(
                  label: Text(horizonLabel(l10n, horizon)),
                  selected: _horizon == horizon,
                  onSelected: (on) =>
                      setState(() => _horizon = on ? horizon : null),
                ),
            ],
          ),
          if (widget.task != null && widget.task!.rolloverCount > 0) ...[
            const SizedBox(height: Space.sm),
            AppBadge(
              label: l10n.p2Rollover(
                  formatAppCount(widget.task!.rolloverCount, locale)),
              tone: BadgeTone.warning,
            ),
          ],
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.projectPriorityLabel, style: t.label),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      children: [
                        for (final p in TaskPriority.values)
                          _ChoiceChip(
                            label:
                                p.wire[0].toUpperCase() + p.wire.substring(1),
                            selected: _priority == p,
                            onTap: () => setState(() => _priority = p),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.projectStatusLabel, style: t.label),
                    const SizedBox(height: Space.xs),
                    DropdownButtonFormField<TaskStatus>(
                      initialValue: _status,
                      isDense: true,
                      dropdownColor: c.surfaceRaised,
                      style: t.body.copyWith(color: c.textPrimary),
                      items: [
                        for (final s in TaskStatus.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(s.wire.replaceAll('_', ' ')),
                          ),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? _status),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.tasksEstimateLabel,
                  controller: _estimate,
                  keyboardType: TextInputType.number,
                  hint: l10n.tasksEstimateHint,
                  errorText: _error is ValidationError
                      ? (_error as ValidationError)
                          .fieldErrors['estimate']
                          ?.first
                      : null,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tasksDueDate, style: t.label),
                    const SizedBox(height: Space.labelGap),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                            ),
                            label: Text(
                              _dueDate == null
                                  ? l10n.tasksNoDate
                                  : formatAppDate(_dueDate!, locale),
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, Space.controlHeight),
                              foregroundColor: c.textPrimary,
                              side: BorderSide(color: c.borderStrong),
                              shape: const RoundedRectangleBorder(
                                borderRadius: Radii.allSm,
                              ),
                              textStyle: t.body,
                            ),
                          ),
                        ),
                        if (_dueDate != null)
                          IconButton(
                            tooltip: l10n.tasksClearDate,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: c.textTertiary,
                            ),
                            onPressed: () => setState(() => _dueDate = null),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          EntityRefField(
            label: l10n.formProjectLabel,
            types: const [EntityTypes.project],
            value: _project,
            onChanged: (value) => setState(() {
              _project = value;
              _nodeId = null;
            }),
          ),
          const SizedBox(height: Space.md),
          ProjectNodeSelectorField(
            projectId: _project?.id,
            nodeId: _nodeId,
            onChanged: (value) => setState(() => _nodeId = value?.id),
          ),
          const SizedBox(height: Space.md),
          EntityRefField(
            label: l10n.formGoalLabel,
            types: const [EntityTypes.goal],
            value: _goal,
            onChanged: (value) => setState(() => _goal = value),
          ),
          const SizedBox(height: Space.md),
          EntityMultiRefField(
            label: l10n.formPeopleLabel,
            types: const [EntityTypes.contact],
            values: _people,
            onChanged: (values) => setState(() => _people = values),
          ),
          const SizedBox(height: Space.md),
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
          const SizedBox(height: Space.md),
          TagSelectorField(
            tagIds: _tagIds,
            onChanged: (ids) => setState(() => _tagIds = ids),
          ),
          if (isEdit) ...[
            const SizedBox(height: Space.lg),
            RelationsSection(
              entityType: EntityTypes.task,
              entityId: widget.task!.id,
            ),
          ],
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
              AppButton(
                label: isEdit ? l10n.save : l10n.tasksCreate,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: selected ? c.accentSubtle : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.allSm,
            side: BorderSide(color: selected ? c.accent : c.borderStrong),
          ),
          child: InkWell(
            borderRadius: Radii.allSm,
            focusColor: c.accentSubtle,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(
                  minHeight: Space.controlHeight,
                  minWidth: Space.controlHeight),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                label,
                style: t.label.copyWith(
                  color: selected ? c.accentText : c.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
