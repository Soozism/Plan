import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/motif.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/presentation/board_widgets.dart';
import '../domain/project.dart';
import 'project_hub.dart';
import 'project_labels.dart';
import 'projects_controller.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/presentation/related_panel.dart';
import '../../../app/widgets/orbit_composer.dart';

class ProjectDetailPage extends ConsumerStatefulWidget {
  const ProjectDetailPage({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends ConsumerState<ProjectDetailPage> {
  final Set<String> _collapsed = {};

  void _snack(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool?> _confirmDestructive(String title, String body) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(title, style: ctx.type.sectionTitle),
        content: Text(body, style: ctx.type.bodySecondary),
        actions: [
          AppButton(
              label: AppLocalizations.of(ctx).cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false)),
          AppButton(
              label: AppLocalizations.of(ctx).delete,
              variant: AppButtonVariant.danger,
              onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
  }

  Future<void> _confirmProjectAction(Project project,
      {required bool complete}) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(
            complete ? l10n.projectCompleteTitle : l10n.projectCancelTitle,
            style: ctx.type.sectionTitle),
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
              onPressed: () => Navigator.of(ctx).pop(false)),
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
    _snack(error == null ? fallback : localizedErrorMessage(l10n, error));
  }

  Future<void> _deleteNode(ProjectNode node) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(
        l10n.projectNodeDeleteTitle, l10n.projectNodeDeleteBody(node.name));
    if (ok != true || !mounted) return;
    final error =
        await deleteNode(ref, projectId: widget.projectId, nodeId: node.id);
    if (!mounted) return;
    _snack(error == null
        ? l10n.projectNodeDeleted
        : localizedErrorMessage(l10n, error));
  }

  Future<void> _toggleNodeActive(ProjectNode node) async {
    final l10n = AppLocalizations.of(context);
    final error = await setNodeActive(ref,
        projectId: widget.projectId, node: node, active: !node.isActive);
    if (!mounted || error == null) return;
    _snack(localizedErrorMessage(l10n, error));
  }

  Future<void> _milestoneAction(Milestone milestone, String action) async {
    final l10n = AppLocalizations.of(context);
    final error = await runMilestoneAction(ref,
        projectId: widget.projectId, milestoneId: milestone.id, action: action);
    if (!mounted) return;
    final okMsg = action == 'complete'
        ? l10n.projectMilestoneCompleted
        : l10n.projectMilestoneCancelled;
    _snack(error == null ? okMsg : localizedErrorMessage(l10n, error));
  }

  Future<void> _deleteMilestone(Milestone milestone) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(l10n.projectMilestoneDeleteTitle,
        l10n.projectMilestoneDeleteBody(milestone.title));
    if (ok != true || !mounted) return;
    final error = await deleteMilestone(ref,
        projectId: widget.projectId, milestoneId: milestone.id);
    if (!mounted) return;
    _snack(error == null
        ? l10n.projectMilestoneDeleted
        : localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(projectDetailProvider(widget.projectId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.projectBack,
            icon: Icons.arrow_back_rounded,
            variant: AppButtonVariant.ghost,
            onPressed: () => context.go('/projects'),
          ),
        ),
        const SizedBox(height: Space.sm),
        Expanded(
          child: AsyncRegion<ProjectDetailData>(
            value: detail,
            loading: const SkeletonRows(rows: 8),
            onRetry: () =>
                ref.invalidate(projectDetailProvider(widget.projectId)),
            builder: (data) => _buildContent(context, l10n, data),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
      BuildContext context, AppLocalizations l10n, ProjectDetailData data) {
    final p = data.project;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progressPanel = _buildProgressPanel(context, l10n, data.progress);
    final treePanel = _buildTreePanel(context, l10n, data);
    final milestonePanel = _buildMilestonePanel(context, l10n, data);

    final jewel = context.colors
        .jewelFor((p.areaColor ?? '').isEmpty ? p.title : p.areaColor!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: Radii.allMd,
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                jewel.withValues(alpha: 0.14),
                jewel.withValues(alpha: 0.0),
              ],
            ),
            border: Border.all(color: context.colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              PositionedDirectional(
                end: -24, top: -36,
                child: GirihStar(size: 180, color: jewel.withValues(alpha: 0.10)),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
        PageHeader(
          eyebrow: p.areaName,
          title: p.title,
          subtitle: p.outcome.isNotEmpty
              ? p.outcome
              : (p.description.isEmpty ? null : p.description),
          actions: [
            if (!p.isClosed)
              AppButton(
                label: l10n.projectCompleteAction,
                icon: Icons.task_alt_rounded,
                onPressed: () => _confirmProjectAction(p, complete: true),
              ),
            if (!p.isClosed)
              AppButton(
                label: l10n.projectCancelAction,
                icon: Icons.block_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: () => _confirmProjectAction(p, complete: false),
              ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppBadge(
                label: projectStatusLabel(l10n, p.status),
                tone: projectStatusTone(p.status),
                dot: true),
            AppBadge(
                label: projectPriorityLabel(l10n, p.priority),
                tone: projectPriorityTone(p.priority)),
            AreaChip(
                areaId: p.areaId, areaName: p.areaName, areaColor: p.areaColor),
            if (p.targetDate != null)
              AppBadge(
                label:
                    '${l10n.projectTargetDate}: ${formatAppDate(p.targetDate!, locale)}',
                tone: BadgeTone.neutral,
                icon: Icons.flag_outlined,
              ),
          ],
        ),
        const SizedBox(height: Space.sm),
        MoneyStrip(
          spent: p.rollup?.spentAmount,
          budget: p.rollup?.budgetAmount ?? p.budget?.toStringAsFixed(0),
          currency: p.rollup?.currencyCode ?? p.budgetCurrency,
        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        _ProjectLivingStrip(project: p),
        const SizedBox(height: Space.md),
        Expanded(
          child: ProjectHubTabs(
            project: p,
            progressPanel: progressPanel,
            treePanel: treePanel,
            milestonePanel: milestonePanel,
          ),
        ),
      ],
    );
  }

  Widget? _buildProgressPanel(
      BuildContext context, AppLocalizations l10n, ProjectProgress? progress) {
    if (progress == null) return null;
    final c = context.colors;
    final t = context.type;
    final fraction = progress.overallProgress.clamp(0, 100).toDouble() / 100;
    return AppPanel(
      title: l10n.projectProgressTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(l10n.projectOverallProgress,
                      style: t.bodySecondary)),
              Text('${progress.overallProgress.toStringAsFixed(0)}%',
                  style: t.numeric),
            ],
          ),
          const SizedBox(height: Space.sm),
          ClipRRect(
            borderRadius: Radii.allFull,
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 5,
              backgroundColor: c.border,
              color: c.accent,
            ),
          ),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              AppBadge(
                label: l10n.projectProgressNodes(
                    progress.completedNodes, progress.totalNodes),
                tone: BadgeTone.success,
              ),
              AppBadge(
                label: l10n.projectProgressMilestones(
                    progress.completedMilestones, progress.totalMilestones),
                tone: BadgeTone.info,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTreePanel(
      BuildContext context, AppLocalizations l10n, ProjectDetailData data) {
    final rows = _nodeRows(data.nodes, null, 0);
    return AppPanel(
      title: l10n.projectNodesTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.projectAddNode,
          onPressed: () => showNodeEditor(context, projectId: widget.projectId),
        ),
      ],
      child: rows.isEmpty
          ? EmptyState(
              title: l10n.projectNodesEmpty,
              body: l10n.projectNodesEmptyBody,
              icon: Icons.account_tree_outlined,
              compact: true,
            )
          : Column(children: rows),
    );
  }

  List<Widget> _nodeRows(List<ProjectNode> nodes, String? parentId, int depth) {
    final children = nodes.where((n) => n.parentId == parentId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final out = <Widget>[];
    for (final node in children) {
      final hasChildren = nodes.any((c) => c.parentId == node.id);
      out.add(
        _NodeRow(
          key: ValueKey('node-${node.id}'),
          node: node,
          depth: depth,
          hasChildren: hasChildren,
          collapsed: _collapsed.contains(node.id),
          onToggle: () => setState(() => _collapsed.contains(node.id)
              ? _collapsed.remove(node.id)
              : _collapsed.add(node.id)),
          onAddChild: () => showNodeEditor(context,
              projectId: widget.projectId, parentId: node.id),
          onEdit: () =>
              showNodeEditor(context, projectId: widget.projectId, node: node),
          onToggleActive: () => _toggleNodeActive(node),
          onDelete: () => _deleteNode(node),
        ),
      );
      if (hasChildren && !_collapsed.contains(node.id)) {
        out.addAll(_nodeRows(nodes, node.id, depth + 1));
      }
    }
    return out;
  }

  Widget _buildMilestonePanel(
      BuildContext context, AppLocalizations l10n, ProjectDetailData data) {
    return AppPanel(
      title: l10n.projectMilestonesTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.projectAddMilestone,
          onPressed: () =>
              showMilestoneEditor(context, projectId: widget.projectId),
        ),
      ],
      child: data.milestones.isEmpty
          ? EmptyState(
              title: l10n.projectMilestonesEmpty,
              body: l10n.projectMilestonesEmptyBody,
              icon: Icons.flag_outlined,
              compact: true,
            )
          : Column(
              children: [
                for (final m in data.milestones)
                  _MilestoneRow(
                    key: ValueKey('milestone-${m.id}'),
                    milestone: m,
                    onEdit: () => showMilestoneEditor(context,
                        projectId: widget.projectId, milestone: m),
                    onComplete: () => _milestoneAction(m, 'complete'),
                    onCancel: () => _milestoneAction(m, 'cancel'),
                    onDelete: () => _deleteMilestone(m),
                  ),
              ],
            ),
    );
  }
}

class _NodeRow extends StatelessWidget {
  const _NodeRow({
    super.key,
    required this.node,
    required this.depth,
    required this.hasChildren,
    required this.collapsed,
    required this.onToggle,
    required this.onAddChild,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final ProjectNode node;
  final int depth;
  final bool hasChildren;
  final bool collapsed;
  final VoidCallback onToggle;
  final VoidCallback onAddChild;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: 4.0 + depth * 16, end: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasChildren)
            AppIconButton(
              icon: collapsed
                  ? Icons.chevron_right_rounded
                  : Icons.expand_more_rounded,
              tooltip: collapsed ? l10n.projectExpand : l10n.projectCollapse,
              onPressed: onToggle,
              size: 32,
            )
          else
            const SizedBox(width: 32),
          const SizedBox(width: Space.xs),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.name,
                    style: t.body.copyWith(
                      color: node.isActive ? c.textPrimary : c.textTertiary,
                      decoration:
                          node.isActive ? null : TextDecoration.lineThrough,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: Space.xxs),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: [
                      AppBadge(
                          label: workflowStageLabel(l10n, node.workflowStage),
                          tone: workflowStageTone(node.workflowStage)),
                      if (!node.isActive)
                        AppBadge(
                            label: l10n.projectInactive,
                            tone: BadgeTone.warning),
                    ],
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: l10n.projectNodeActions,
            color: c.surfaceRaised,
            surfaceTintColor: Colors.transparent,
            position: PopupMenuPosition.under,
            icon:
                Icon(Icons.more_horiz_rounded, size: 18, color: c.textTertiary),
            onSelected: (v) {
              switch (v) {
                case 'add':
                  onAddChild();
                case 'edit':
                  onEdit();
                case 'toggle':
                  onToggleActive();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (ctx) => [
              _menuItem(ctx, 'add', Icons.subdirectory_arrow_right_rounded,
                  l10n.projectAddChildNode),
              _menuItem(ctx, 'edit', Icons.edit_outlined, l10n.projectEditNode),
              _menuItem(
                ctx,
                'toggle',
                node.isActive
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                node.isActive
                    ? l10n.projectNodeDeactivate
                    : l10n.projectNodeActivate,
              ),
              _menuItem(
                  ctx, 'delete', Icons.delete_outline_rounded, l10n.delete,
                  danger: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    super.key,
    required this.milestone,
    required this.onEdit,
    required this.onComplete,
    required this.onCancel,
    required this.onDelete,
  });

  final Milestone milestone;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final m = milestone;
    final overdue = m.isOverdue;
    final statusLabel = overdue
        ? l10n.milestoneStatusOverdue
        : milestoneStatusLabel(l10n, m.status);
    final statusTone =
        overdue ? BadgeTone.error : milestoneStatusTone(m.status);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.title,
                      style: t.body.copyWith(color: c.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: Space.xxs),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppBadge(label: statusLabel, tone: statusTone, dot: true),
                      if (m.dueDate != null)
                        Text(
                          '${l10n.projectMilestoneDueLabel}: ${formatAppDate(m.dueDate!, locale)}',
                          style: t.caption,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: l10n.projectMilestoneActions,
            color: c.surfaceRaised,
            surfaceTintColor: Colors.transparent,
            position: PopupMenuPosition.under,
            icon:
                Icon(Icons.more_horiz_rounded, size: 18, color: c.textTertiary),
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
              _menuItem(
                  ctx, 'edit', Icons.edit_outlined, l10n.projectEditMilestone),
              if (!m.status.isClosed)
                _menuItem(ctx, 'complete', Icons.task_alt_rounded,
                    l10n.projectMilestoneCompleteAction),
              if (!m.status.isClosed)
                _menuItem(ctx, 'cancel', Icons.block_rounded,
                    l10n.projectMilestoneCancelAction),
              _menuItem(
                  ctx, 'delete', Icons.delete_outline_rounded, l10n.delete,
                  danger: true),
            ],
          ),
        ],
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
        Text(label,
            style: context.type.body.copyWith(color: danger ? c.error : null)),
      ],
    ),
  );
}

/// Desktop: dialog; mobile: bottom sheet.
Future<void> _showEditorSheet(BuildContext context, Widget body) {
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
              SafeArea(top: false, child: SingleChildScrollView(child: body)),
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
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(child: body),
      ),
    ),
  );
}

Future<void> showNodeEditor(
  BuildContext context, {
  required String projectId,
  String? parentId,
  ProjectNode? node,
}) {
  return _showEditorSheet(context,
      _NodeEditor(projectId: projectId, parentId: parentId, node: node));
}

class _NodeEditor extends ConsumerStatefulWidget {
  const _NodeEditor({required this.projectId, this.parentId, this.node});

  final String projectId;
  final String? parentId;
  final ProjectNode? node;

  @override
  ConsumerState<_NodeEditor> createState() => _NodeEditorState();
}

class _NodeEditorState extends ConsumerState<_NodeEditor> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late WorkflowStage _stage;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final n = widget.node;
    _name = TextEditingController(text: n?.name ?? '');
    _description = TextEditingController(text: n?.description ?? '');
    _stage = n?.workflowStage ?? WorkflowStage.backlog;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = const ValidationError(fieldErrors: {
            'name': ['Name is required']
          }));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final n = widget.node;
    final error = await saveNode(
      ref,
      projectId: widget.projectId,
      existing: n,
      draft: NodeDraft(
        projectId: widget.projectId,
        parentId: n?.parentId ?? widget.parentId,
        name: _name.text,
        description: _description.text,
        color: n?.color ?? '',
        icon: n?.icon ?? '',
        isActive: n?.isActive ?? true,
        sortOrder: n?.sortOrder ?? 0,
        workflowStage: _stage,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.projectNodeSaved)));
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
    final isEdit = widget.node != null;
    final title = isEdit
        ? l10n.projectEditNode
        : widget.parentId != null
            ? l10n.projectAddChildNode
            : l10n.projectAddNode;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: t.sectionTitle)),
              AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).maybePop()),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
                message: localizedErrorMessage(l10n, _error!),
                tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.projectNodeNameLabel,
            controller: _name,
            autofocus: !isEdit,
            errorText: _error is ValidationError
                ? (_error as ValidationError).fieldErrors['name']?.first
                : null,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
              label: l10n.projectNodeDescriptionLabel,
              controller: _description,
              maxLines: 3),
          const SizedBox(height: Space.md),
          Text(l10n.projectNodeStageLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<WorkflowStage>(
            initialValue: _stage,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final s in WorkflowStage.values)
                DropdownMenuItem(
                    value: s, child: Text(workflowStageLabel(l10n, s))),
            ],
            onChanged: (v) => setState(() => _stage = v ?? _stage),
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
                  label: l10n.save,
                  loading: _saving,
                  onPressed: _saving ? null : _save),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showMilestoneEditor(
  BuildContext context, {
  required String projectId,
  Milestone? milestone,
}) {
  return _showEditorSheet(
      context, _MilestoneEditor(projectId: projectId, milestone: milestone));
}

class _MilestoneEditor extends ConsumerStatefulWidget {
  const _MilestoneEditor({required this.projectId, this.milestone});

  final String projectId;
  final Milestone? milestone;

  @override
  ConsumerState<_MilestoneEditor> createState() => _MilestoneEditorState();
}

class _MilestoneEditorState extends ConsumerState<_MilestoneEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late MilestoneStatus _status;
  DateTime? _dueDate;
  bool _saving = false;
  AppError? _error;

  static final _selectableStatuses = MilestoneStatus.values
      .where((s) => s != MilestoneStatus.overdue)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    final m = widget.milestone;
    _title = TextEditingController(text: m?.title ?? '');
    _description = TextEditingController(text: m?.description ?? '');
    _status = m?.status ?? MilestoneStatus.notStarted;
    _dueDate = m?.dueDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() =>
          _dueDate = DateTime(picked.year, picked.month, picked.day, 23, 59));
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      setState(() => _error = const ValidationError(fieldErrors: {
            'title': ['Title is required']
          }));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.milestone;
    final error = await saveMilestone(
      ref,
      projectId: widget.projectId,
      existing: existing,
      draft: MilestoneDraft(
        projectId: widget.projectId,
        projectNodeId: existing?.projectNodeId,
        title: _title.text,
        description: _description.text,
        dueDate: _dueDate,
      ),
      status: existing == null ? null : _status,
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger
          ?.showSnackBar(SnackBar(content: Text(l10n.projectMilestoneSaved)));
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
    final isEdit = widget.milestone != null;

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
                    isEdit
                        ? l10n.projectEditMilestone
                        : l10n.projectAddMilestone,
                    style: t.sectionTitle),
              ),
              AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).maybePop()),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
                message: localizedErrorMessage(l10n, _error!),
                tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.projectMilestoneTitleLabel,
            controller: _title,
            autofocus: !isEdit,
            errorText: _error is ValidationError
                ? (_error as ValidationError).fieldErrors['title']?.first
                : null,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
              label: l10n.projectNodeDescriptionLabel,
              controller: _description,
              maxLines: 3),
          const SizedBox(height: Space.md),
          Text(l10n.projectMilestoneDueLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 14),
                  label: Text(
                    _dueDate == null
                        ? l10n.projectNoDate
                        : formatAppDate(_dueDate!, locale),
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
              if (_dueDate != null)
                IconButton(
                  tooltip: l10n.projectClearDate,
                  icon: Icon(Icons.close_rounded,
                      size: 15, color: c.textTertiary),
                  onPressed: () => setState(() => _dueDate = null),
                ),
            ],
          ),
          if (isEdit) ...[
            const SizedBox(height: Space.md),
            Text(l10n.projectMilestoneStatusLabel, style: t.label),
            const SizedBox(height: Space.labelGap),
            DropdownButtonFormField<MilestoneStatus>(
              initialValue: _status,
              isDense: true,
              dropdownColor: c.surfaceRaised,
              style: t.body.copyWith(color: c.textPrimary),
              items: [
                for (final s in _selectableStatuses)
                  DropdownMenuItem(
                      value: s, child: Text(milestoneStatusLabel(l10n, s))),
              ],
              onChanged: (v) => setState(() => _status = v ?? _status),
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
                  label: l10n.save,
                  loading: _saving,
                  onPressed: _saving ? null : _save),
            ],
          ),
        ],
      ),
    );
  }
}


/// Project = one living workspace surface. Creation happens here,
/// scoped to this project (and its area), without leaving the room.
/// The tabs below are lenses on the same surface, not separate pages.
class _ProjectLivingStrip extends ConsumerWidget {
  const _ProjectLivingStrip({required this.project});
  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final kinds = <(OrbitKind, String)>[
      (OrbitKind.task, fa ? 'کار' : 'Task'),
      (OrbitKind.expense, fa ? 'هزینه' : 'Expense'),
      (OrbitKind.income, fa ? 'درآمد' : 'Income'),
      (OrbitKind.note, fa ? 'یادداشت' : 'Note'),
      (OrbitKind.goal, fa ? 'هدف' : 'Goal'),
      (OrbitKind.person, fa ? 'شخص' : 'Person'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allFull,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Icon(Icons.add_circle_outline_rounded, size: 18, color: c.accent),
          const SizedBox(width: Space.sm),
          Text(fa ? 'به این پروژه اضافه کن:' : 'Add to this project:',
              style: t.bodySecondary.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (kind, label) in kinds)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: Space.xs),
                      child: ActionChip(
                        avatar: Icon(kind.icon, size: 15),
                        label: Text(label),
                        onPressed: () => showOrbitComposer(
                          context,
                          ref,
                          initialKind: kind,
                          orbitContext: OrbitContext(
                            projectId: project.id,
                            areaId: project.areaId,
                            label: project.title,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
