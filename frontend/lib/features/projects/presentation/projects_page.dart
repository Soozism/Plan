import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/widgets/orbit_composer.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../data/projects_repository.dart';
import '../domain/project.dart';
import 'project_labels.dart';
import 'projects_controller.dart';
import '../../../core/utils/money.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../../boards/presentation/module_boards.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/entity_picker.dart';
import '../../relations/presentation/related_panel.dart';

class ProjectsPage extends ConsumerStatefulWidget {
  const ProjectsPage({super.key});

  @override
  ConsumerState<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends ConsumerState<ProjectsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  ProjectStatus? _status;
  String? _areaId;
  ViewLayout _layout = ViewLayout.list;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _apply() {
    ref.read(projectsControllerProvider.notifier).applyFilter(
          ProjectQuery(
            search: _search.text.trim().isEmpty ? null : _search.text.trim(),
            statuses: _status == null ? const [] : [_status!],
            ordering: '-created_at',
            areaId: _areaId,
          ),
        );
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _apply);
  }

  Future<void> _delete(Project project) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.projectsDeleteTitle, style: ctx.type.sectionTitle),
        content: Text(
          l10n.projectsDeleteBody(project.title),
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
    final error = await deleteProject(ref, project.id);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? l10n.projectsDeleted
              : localizedErrorMessage(l10n, error),
        ),
      ),
    );
  }

  Future<void> _confirmAction(Project project, {required bool complete}) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(
          complete ? l10n.projectCompleteTitle : l10n.projectCancelTitle,
          style: ctx.type.sectionTitle,
        ),
        content: Text(
          complete
              ? l10n.projectCompleteBody(project.title)
              : l10n.projectCancelBody(project.title),
          style: ctx.type.bodySecondary,
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: complete
                ? l10n.projectCompleteAction
                : l10n.projectCancelAction,
            variant:
                complete ? AppButtonVariant.primary : AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await runProjectAction(ref, project.id, complete: complete);
    if (!mounted) return;
    final fallback = complete ? l10n.projectCompleted : l10n.projectCancelled;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          error == null ? fallback : localizedErrorMessage(l10n, error),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final projects = ref.watch(projectsControllerProvider);
    final hasFilters = _search.text.trim().isNotEmpty || _status != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navProjects,
          subtitle: l10n.projectsSubtitle,
          actions: [
            AppButton(
              label: l10n.projectsNew,
              icon: Icons.add_rounded,
              onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.project),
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
                width: 260,
                child: AppSearchField(
                  controller: _search,
                  hint: l10n.projectsSearchHint,
                  onChanged: _onSearchChanged,
                  onSubmitted: (_) => _apply(),
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: l10n.projectStatusLabel,
              color: context.colors.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: (v) {
                setState(
                  () => _status = v == 'all' ? null : ProjectStatus.fromWire(v),
                );
                _apply();
              },
              itemBuilder: (ctx) => [
                for (final (value, label) in <(String, String)>[
                  ('all', l10n.projectsAllStatuses),
                  for (final s in ProjectStatus.values)
                    (s.wire, projectStatusLabel(l10n, s)),
                ])
                  PopupMenuItem(
                    value: value,
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          (_status == null && value == 'all') ||
                                  _status?.wire == value
                              ? Icons.check_rounded
                              : Icons.label_outline_rounded,
                          size: 15,
                          color: ctx.colors.textSecondary,
                        ),
                        const SizedBox(width: Space.sm),
                        Text(label, style: ctx.type.body),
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
                      Icons.filter_list_rounded,
                      size: 15,
                      color: context.colors.textSecondary,
                    ),
                    const SizedBox(width: Space.xs),
                    Text(
                      _status == null
                          ? l10n.projectsAllStatuses
                          : projectStatusLabel(l10n, _status!),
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
          module: 'projects',
          layout: _layout,
          groupBy: 'workflow_stage',
          onLayoutChanged: (v) => setState(() => _layout = v),
        ),
        const SizedBox(height: Space.md),
        if (_layout == ViewLayout.board)
          const Expanded(child: ProjectsBoard())
        else
          Expanded(
            child: AsyncRegion<ProjectListState>(
                value: projects,
                loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 6),
                ),
                isEmpty: (s) => s.items.isEmpty,
                empty: EmptyState(
                  title: hasFilters
                      ? l10n.projectsEmptyFilteredTitle
                      : l10n.projectsEmptyTitle,
                  body: hasFilters
                      ? l10n.projectsEmptyFilteredBody
                      : l10n.projectsEmptyBody,
                  icon: hasFilters
                      ? Icons.search_off_rounded
                      : Icons.folder_open_rounded,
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
                          label: l10n.projectsNew,
                          icon: Icons.add_rounded,
                          onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.project),
                        ),
                ),
                onRetry: () =>
                    ref.read(projectsControllerProvider.notifier).refresh(),
                builder: (s) => RefreshIndicator(
                  onRefresh: () =>
                      ref.read(projectsControllerProvider.notifier).refresh(),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 1100
                        ? 3
                        : constraints.maxWidth >= 680
                            ? 2
                            : 1;
                    final width =
                        (constraints.maxWidth - Space.lg * (cols - 1)) / cols;
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Wrap(
                        spacing: Space.lg,
                        runSpacing: Space.lg,
                        children: [
                          for (final project in s.items)
                            SizedBox(
                              width: width,
                              child: _ProjectRow(
                                project: project,
                                onTap: () =>
                                    context.go('/projects/${project.id}'),
                                onEdit: () => showProjectEditor(context, ref,
                                    project: project),
                                onDelete: () => _delete(project),
                                onComplete: () =>
                                    _confirmAction(project, complete: true),
                                onCancel: () =>
                                    _confirmAction(project, complete: false),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
          ),
      ],
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({
    required this.project,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onComplete,
    required this.onCancel,
  });

  final Project project;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = project;
    final jewel = c.jewelFor(
        (p.areaColor ?? '').isEmpty ? p.title : p.areaColor!);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
      hoverColor: c.surfaceHover,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 3, height: 72, decoration: BoxDecoration(color: jewel, borderRadius: Radii.allFull)),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    style: t.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (p.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      p.description,
                      style: t.bodySecondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppBadge(
                        label: projectStatusLabel(l10n, p.status),
                        tone: projectStatusTone(p.status),
                        dot: true,
                      ),
                      AppBadge(
                        label: projectPriorityLabel(l10n, p.priority),
                        tone: projectPriorityTone(p.priority),
                      ),
                      AppBadge(
                        label: l10n.projectNodeCount(p.nodeCount),
                        tone: BadgeTone.neutral,
                      ),
                      AppBadge(
                        label: l10n.projectMilestoneCount(p.milestoneCount),
                        tone: BadgeTone.neutral,
                      ),
                      AreaChip(
                        areaId: p.areaId,
                        areaName: p.areaName,
                        areaColor: p.areaColor,
                      ),
                    ],
                  ),
                  if (p.rollup != null) ...[
                    const SizedBox(height: Space.sm),
                    ProjectRollupSummary(
                      rollup: p.rollup,
                      budgetAmount: p.budget?.toString(),
                      currencyCode: p.budgetCurrency,
                    ),
                  ],
                  if (p.targetDate != null) ...[
                    const SizedBox(height: Space.xs),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          size: 13,
                          color: c.textTertiary,
                        ),
                        const SizedBox(width: Space.xs),
                        Flexible(
                          child: Text(
                            '${l10n.projectTargetDate}: ${formatAppDate(p.targetDate!, locale)}',
                            style: t.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            PopupMenuButton<String>(
              tooltip: l10n.projectActions,
              color: c.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 18,
                color: c.textTertiary,
              ),
              onSelected: (v) {
                switch (v) {
                  case 'edit':
                    onEdit();
                  case 'complete':
                    onComplete();
                  case 'cancel':
                    onCancel();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (ctx) => [
                _menuItem(ctx, 'edit', Icons.edit_outlined, l10n.projectEdit),
                if (!p.isClosed)
                  _menuItem(
                    ctx,
                    'complete',
                    Icons.task_alt_rounded,
                    l10n.projectCompleteAction,
                  ),
                if (!p.isClosed)
                  _menuItem(
                    ctx,
                    'cancel',
                    Icons.block_rounded,
                    l10n.projectCancelAction,
                  ),
                _menuItem(
                  ctx,
                  'delete',
                  Icons.delete_outline_rounded,
                  l10n.delete,
                  danger: true,
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

PopupMenuItem<String> _menuItem(
  BuildContext context,
  String value,
  IconData icon,
  String label, {
  bool danger = false,
}) {
  final c = context.colors;
  return PopupMenuItem(
    value: value,
    height: 36,
    child: Row(
      children: [
        Icon(icon, size: 15, color: danger ? c.error : c.textSecondary),
        const SizedBox(width: Space.sm),
        Text(
          label,
          style: context.type.body.copyWith(color: danger ? c.error : null),
        ),
      ],
    ),
  );
}

/// Create/edit project dialog. Desktop: dialog; mobile: bottom sheet.
Future<void> showProjectEditor(
  BuildContext context,
  WidgetRef ref, {
  Project? project,
  String? initialAreaId,
}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _ProjectEditor(project: project, initialAreaId: initialAreaId);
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

class _ProjectEditor extends ConsumerStatefulWidget {
  const _ProjectEditor({this.project, this.initialAreaId});
  final Project? project;
  final String? initialAreaId;

  @override
  ConsumerState<_ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState extends ConsumerState<_ProjectEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _outcome;
  late ProjectStatus _status;
  late ProjectPriority _priority;
  DateTime? _startDate;
  DateTime? _targetDate;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  List<String> _tagIds = const [];
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _areaId = p?.areaId ?? widget.initialAreaId;
    _areaName = p?.areaName;
    _areaColor = p?.areaColor;
    _tagIds = List.of(p?.tagIds ?? const []);
    _title = TextEditingController(text: p?.title ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _outcome = TextEditingController(text: p?.outcome ?? '');
    _status = p?.status ?? ProjectStatus.idea;
    _priority = p?.priority ?? ProjectPriority.medium;
    _startDate = p?.startDate;
    _targetDate = p?.targetDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _outcome.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final current = start ? _startDate : _targetDate;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _startDate = picked;
      } else {
        _targetDate = picked;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty ||
        _outcome.text.trim().isEmpty ||
        _targetDate == null) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            if (_title.text.trim().isEmpty)
              'title': const ['Title is required'],
            if (_outcome.text.trim().isEmpty)
              'outcome': [AppLocalizations.of(context).p2OutcomeHint],
            if (_targetDate == null)
              'target_date': [AppLocalizations.of(context).p2TargetDate],
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.project;
    final error = await saveProject(
      ref,
      existing: existing,
      draft: ProjectDraft(
        title: _title.text,
        description: _description.text,
        status: _status,
        priority: _priority,
        startDate: _startDate,
        targetDate: _targetDate,
        budget: existing?.budget,
        budgetCurrency: existing?.budgetCurrency ?? defaultCurrencyCode,
        color: existing?.color ?? '',
        icon: existing?.icon ?? '',
        workflowStages: existing?.workflowStages ?? const [],
        areaId: _areaId,
        tagIds: _tagIds,
        outcome: _outcome.text,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? l10n.projectCreated : l10n.projectSaved,
          ),
        ),
      );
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
    final isEdit = widget.project != null;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEdit ? l10n.projectEdit : l10n.projectsNew,
                  style: t.sectionTitle,
                ),
              ),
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
            label: l10n.projectTitleLabel,
            controller: _title,
            autofocus: !isEdit,
            errorText: _error is ValidationError
                ? (_error as ValidationError).fieldErrors['title']?.first
                : null,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.projectDescriptionLabel,
            controller: _description,
            maxLines: 3,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.p2Outcome,
            controller: _outcome,
            hint: l10n.p2OutcomeHint,
            errorText: _error is ValidationError
                ? (_error as ValidationError).fieldErrors['outcome']?.first
                : null,
          ),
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
                      runSpacing: Space.xs,
                      children: [
                        for (final p in ProjectPriority.values)
                          _ChoiceChip(
                            label: projectPriorityLabel(l10n, p),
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
                    const SizedBox(height: Space.labelGap),
                    DropdownButtonFormField<ProjectStatus>(
                      initialValue: _status,
                      isDense: true,
                      dropdownColor: c.surfaceRaised,
                      style: t.body.copyWith(color: c.textPrimary),
                      items: [
                        for (final s in ProjectStatus.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(projectStatusLabel(l10n, s)),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _DateField(
                  label: l10n.projectStartDate,
                  value: _startDate,
                  onPick: () => _pickDate(start: true),
                  onClear: () => setState(() => _startDate = null),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _DateField(
                  label: l10n.projectTargetDate,
                  value: _targetDate,
                  onPick: () => _pickDate(start: false),
                  onClear: () => setState(() => _targetDate = null),
                ),
              ),
            ],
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
                label: isEdit ? l10n.save : l10n.projectsCreate,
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

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.label),
        const SizedBox(height: Space.labelGap),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.calendar_today_rounded, size: 14),
                label: Text(
                  value == null
                      ? l10n.projectNoDate
                      : formatAppDate(value!, locale),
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
            if (value != null)
              IconButton(
                tooltip: l10n.projectClearDate,
                icon: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: c.textTertiary,
                ),
                onPressed: onClear,
              ),
          ],
        ),
      ],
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
    return Material(
      color: selected ? c.accentSubtle : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allSm,
        side: BorderSide(color: selected ? c.accent : c.borderStrong),
      ),
      child: InkWell(
        borderRadius: Radii.allSm,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Text(
            label,
            style: t.label.copyWith(
              color: selected ? c.accentText : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
