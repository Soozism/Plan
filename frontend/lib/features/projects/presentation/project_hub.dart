import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../attachments/presentation/attachments_section.dart';
import '../../finance/domain/finance.dart';
import '../../finance/presentation/budgets_section.dart';
import '../../finance/presentation/transactions_section.dart';
import '../../goals/presentation/goals_forms.dart';
import '../../people/presentation/people_page.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../../planner/presentation/tasks_page.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/direct_add.dart';
import '../../relations/presentation/related_panel.dart';
import '../../relations/presentation/relations_providers.dart';
import '../domain/project.dart';
import 'project_labels.dart';

/// Project hub tabs. Everything for a project lives here and every
/// tab can add its own items inline (prefilled with this project and
/// its area) — the user never leaves the project to create a task,
/// transaction, goal, person or note for it.
///
/// [progressPanel]/[treePanel]/[milestonePanel] are built by the
/// detail page (node tree + milestone CRUD live there).
class ProjectHubTabs extends ConsumerStatefulWidget {
  const ProjectHubTabs({
    super.key,
    required this.project,
    required this.progressPanel,
    required this.treePanel,
    required this.milestonePanel,
  });

  final Project project;
  final Widget? progressPanel;
  final Widget treePanel;
  final Widget milestonePanel;

  @override
  ConsumerState<ProjectHubTabs> createState() => _ProjectHubTabsState();
}

class _ProjectHubTabsState extends ConsumerState<ProjectHubTabs> {
  bool _taskBoard = false;

  Project get p => widget.project;

  EntityRef get _projectRef =>
      EntityRef(type: EntityTypes.project, id: p.id, title: p.title);

  void _refreshHub() {
    ref.invalidate(projectOverviewProvider(p.id));
    if (p.areaId != null) ref.invalidate(areaAggregateProvider(p.areaId!));
  }

  Future<void> _after(Future<void> future) async {
    await future;
    if (mounted) _refreshHub();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(projectOverviewProvider(p.id));
    final data = overview.value;
    final tabs = <(String, IconData)>[
      (l10n.hubTabOverview, Icons.dashboard_outlined),
      (l10n.hubTabTasks, Icons.check_circle_outline_rounded),
      (l10n.hubTabMilestones, Icons.flag_outlined),
      (l10n.hubTabFinance, Icons.account_balance_wallet_outlined),
      (l10n.hubTabGoals, Icons.track_changes_rounded),
      (l10n.hubTabPeople, Icons.people_outline_rounded),
      (l10n.hubTabNotesFiles, Icons.sticky_note_2_outlined),
      (l10n.hubTabTimeline, Icons.timeline_rounded),
      (l10n.hubTabRelated, Icons.link_rounded),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              for (final (label, icon) in tabs)
                Tab(
                  height: 44,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16),
                      const SizedBox(width: Space.xs),
                      Text(label),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          Expanded(
            child: TabBarView(
              children: [
                _scroll(_overviewTab(context, data)),
                _scroll(_tasksTab(context, data)),
                _scroll([
                  widget.milestonePanel,
                  const SizedBox(height: Space.lg),
                  widget.treePanel,
                ]),
                _scroll(_financeTab(context, data)),
                _scroll(_goalsTab(context, data)),
                _scroll(_peopleTab(context, data)),
                _scroll(_notesFilesTab(context, data)),
                _scroll([
                  ActivityTimeline(
                    entityType: EntityTypes.project,
                    entityId: p.id,
                  ),
                ]),
                _scroll([
                  RelationsSection(
                    entityType: EntityTypes.project,
                    entityId: p.id,
                    showAttachments: false,
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _taskStatusLabel(AppLocalizations l10n, String wire) => switch (wire) {
        'inbox' => l10n.navInbox,
        'todo' => l10n.workflowStageTodo,
        'in_progress' => l10n.workflowStageInProgress,
        'done' => l10n.workflowStageDone,
        'cancelled' => l10n.projectStatusCancelled,
        _ => wire.replaceAll('_', ' '),
      };

  Widget _scroll(List<Widget> children) => ListView(
        padding: const EdgeInsets.only(bottom: Space.xl),
        children: children,
      );

  // -- Overview ---------------------------------------------------------------

  List<Widget> _overviewTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final t = context.type;
    final spent = data?.moneySpent ?? p.rollup?.spentAmount;
    final budget = data?.moneyBudget ??
        p.rollup?.budgetAmount ??
        p.budget?.toStringAsFixed(0);
    final currency =
        data?.moneyCurrency ?? p.rollup?.currencyCode ?? p.budgetCurrency;
    return [
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.hubAddTask,
            icon: Icons.add_task_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _after(showTaskEditor(context, ref,
                initialAreaId: p.areaId, initialProject: _projectRef)),
          ),
          AppButton(
            label: l10n.hubAddExpense,
            icon: Icons.remove_circle_outline_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _after(showTransactionEditor(context, ref,
                initialType: FinanceTransactionType.expense,
                initialAreaId: p.areaId,
                initialProject: _projectRef)),
          ),
          AppButton(
            label: l10n.hubCreateNote,
            icon: Icons.note_add_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => _after(showDirectAddNote(context, ref,
                areaId: p.areaId,
                projectId: p.id,
                parentType: EntityTypes.project,
                parentId: p.id)),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      if (widget.progressPanel != null) ...[
        widget.progressPanel!,
        const SizedBox(height: Space.lg),
      ],
      AppPanel(
        title: l10n.hubTabOverview,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                if (p.health != null && p.health!.isNotEmpty)
                  AppBadge(
                    label: '${l10n.hubHealth}: ${p.health}',
                    tone: BadgeTone.info,
                    icon: Icons.favorite_outline_rounded,
                  ),
                AreaChip(
                  areaId: p.areaId,
                  areaName: p.areaName,
                  areaColor: p.areaColor,
                ),
              ],
            ),
            if (p.rollup != null) ...[
              const SizedBox(height: Space.md),
              ProjectRollupSummary(
                rollup: p.rollup,
                budgetAmount: budget,
                currencyCode: currency,
              ),
            ],
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.lg,
              runSpacing: Space.sm,
              children: [
                if (p.startDate != null)
                  _Meta(
                    label: l10n.hubStartDate,
                    value: formatAppDate(p.startDate!, locale),
                  ),
                if (p.targetDate != null)
                  _Meta(
                    label: l10n.hubTargetDate,
                    value: formatAppDate(p.targetDate!, locale),
                  ),
                if (p.outcome.isNotEmpty)
                  _Meta(label: l10n.p2Outcome, value: p.outcome),
              ],
            ),
            if (p.description.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Text(p.description, style: t.body),
            ],
          ],
        ),
      ),
      const SizedBox(height: Space.lg),
      _BudgetVsActual(
        spent: data?.moneyExpense ?? spent,
        budget: budget,
        income: data?.moneyIncome,
        net: data?.moneyNet,
        remaining: data?.moneyRemaining,
        utilizationPercent: data?.budgetUtilizationPercent,
        currency: currency,
        locale: locale,
      ),
      if (data != null && data.tasksByStatus.isNotEmpty) ...[
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.hubTasksByStatus,
          child: Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final e in data.tasksByStatus.entries)
                AppBadge(label: '${_taskStatusLabel(l10n, e.key)}: ${e.value}'),
            ],
          ),
        ),
      ],
      const SizedBox(height: Space.lg),
      ProjectHealthSection(projectId: p.id),
    ];
  }

  // -- Tasks ------------------------------------------------------------------

  List<Widget> _tasksTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final tasks = data?.tasks ?? const <OverviewItem>[];
    return [
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppButton(
            label: l10n.hubAddTask,
            icon: Icons.add_rounded,
            onPressed: () => _after(showTaskEditor(context, ref,
                initialAreaId: p.areaId, initialProject: _projectRef)),
          ),
          ChoiceChip(
            label: Text(l10n.hubTaskList),
            selected: !_taskBoard,
            onSelected: (_) => setState(() => _taskBoard = false),
          ),
          ChoiceChip(
            label: Text(l10n.hubTaskBoard),
            selected: _taskBoard,
            onSelected: (_) => setState(() => _taskBoard = true),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      if (data == null)
        const AppPanel(child: SkeletonRows(rows: 3))
      else if (tasks.isEmpty)
        AppPanel(
          title: l10n.hubTabTasks,
          child: EmptyState(
            compact: true,
            icon: Icons.check_circle_outline_rounded,
            title: l10n.projSecEmpty,
            body: '',
          ),
        )
      else if (!_taskBoard)
        _itemsPanel(l10n.hubTabTasks, tasks, locale)
      else
        _taskBoardView(context, tasks, locale),
    ];
  }

  Widget _taskBoardView(
      BuildContext context, List<OverviewItem> tasks, String locale) {
    final grouped = <String, List<OverviewItem>>{};
    for (final task in tasks) {
      grouped.putIfAbsent(task.status ?? 'todo', () => []).add(task);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in grouped.entries) ...[
            SizedBox(
              width: 280,
              child: _itemsPanel(entry.key, entry.value, locale),
            ),
            const SizedBox(width: Space.md),
          ],
        ],
      ),
    );
  }

  // -- Finance ----------------------------------------------------------------

  List<Widget> _financeTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final spent = data?.moneySpent ?? p.rollup?.spentAmount;
    final budget = data?.moneyBudget ??
        p.rollup?.budgetAmount ??
        p.budget?.toStringAsFixed(0);
    final currency =
        data?.moneyCurrency ?? p.rollup?.currencyCode ?? p.budgetCurrency;
    return [
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.hubAddIncome,
            icon: Icons.add_circle_outline_rounded,
            onPressed: () => _after(showTransactionEditor(context, ref,
                initialType: FinanceTransactionType.income,
                initialAreaId: p.areaId,
                initialProject: _projectRef)),
          ),
          AppButton(
            label: l10n.hubAddExpense,
            icon: Icons.remove_circle_outline_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _after(showTransactionEditor(context, ref,
                initialType: FinanceTransactionType.expense,
                initialAreaId: p.areaId,
                initialProject: _projectRef)),
          ),
          AppButton(
            label: l10n.hubAddBudget,
            icon: Icons.pie_chart_outline_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _after(showBudgetEditor(context, ref,
                initialAreaId: p.areaId, initialProjectId: p.id)),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      _BudgetVsActual(
        spent: data?.moneyExpense ?? spent,
        budget: budget,
        income: data?.moneyIncome,
        net: data?.moneyNet,
        remaining: data?.moneyRemaining,
        utilizationPercent: data?.budgetUtilizationPercent,
        currency: currency,
        locale: locale,
      ),
      if (data != null && data.tasksByStatus.isNotEmpty) ...[
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.hubTasksByStatus,
          child: Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final e in data.tasksByStatus.entries)
                AppBadge(label: '${_taskStatusLabel(l10n, e.key)}: ${e.value}'),
            ],
          ),
        ),
      ],
      const SizedBox(height: Space.lg),
      if (data != null && data.budgets.isNotEmpty) ...[
        _itemsPanel(l10n.areasBudgets, data.budgets, locale),
        const SizedBox(height: Space.lg),
      ],
      if (data == null)
        const AppPanel(child: SkeletonRows(rows: 3))
      else if (data.transactions.isEmpty)
        AppPanel(
          title: l10n.hubRecentTransactions,
          child: EmptyState(
            compact: true,
            icon: Icons.account_balance_wallet_outlined,
            title: l10n.hubNoTransactions,
            body: '',
          ),
        )
      else
        _itemsPanel(l10n.hubRecentTransactions, data.transactions, locale),
    ];
  }

  // -- Goals / people ---------------------------------------------------------

  List<Widget> _goalsTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return [
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.hubCreateGoal,
            icon: Icons.add_rounded,
            onPressed: () => _after(showGoalsSheet(
              context,
              GoalForm(
                initialAreaId: p.areaId,
                initialProjectId: p.id,
                initialProjectTitle: p.title,
              ),
            )),
          ),
          AppButton(
            label: l10n.hubLinkGoal,
            icon: Icons.link_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => linkExistingEntity(
              context,
              ref,
              title: l10n.hubLinkGoal,
              types: const [EntityTypes.goal],
              sourceType: EntityTypes.project,
              sourceId: p.id,
              relationType: RelationType.serves,
              projectIdToRefresh: p.id,
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      if (data == null)
        const AppPanel(child: SkeletonRows(rows: 3))
      else
        _itemsPanel(l10n.hubTabGoals, data.goals, locale),
    ];
  }

  List<Widget> _peopleTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return [
      Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.hubAddPerson,
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => _after(
                showContactEditor(context, ref, initialAreaId: p.areaId)),
          ),
          AppButton(
            label: l10n.hubLinkPerson,
            icon: Icons.link_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => linkExistingEntity(
              context,
              ref,
              title: l10n.hubLinkPerson,
              types: const [EntityTypes.contact],
              sourceType: EntityTypes.project,
              sourceId: p.id,
              relationType: RelationType.involves,
              projectIdToRefresh: p.id,
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      if (data == null)
        const AppPanel(child: SkeletonRows(rows: 3))
      else
        _itemsPanel(l10n.hubTabPeople, data.people, locale),
    ];
  }

  // -- Notes & files ----------------------------------------------------------

  List<Widget> _notesFilesTab(BuildContext context, ProjectOverview? data) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return [
      AppButton(
        label: l10n.hubCreateNote,
        icon: Icons.note_add_outlined,
        onPressed: () => _after(showDirectAddNote(context, ref,
            areaId: p.areaId,
            projectId: p.id,
            parentType: EntityTypes.project,
            parentId: p.id)),
      ),
      const SizedBox(height: Space.lg),
      if (data == null)
        const AppPanel(child: SkeletonRows(rows: 3))
      else
        _itemsPanel(l10n.projSecNotes, data.notes, locale),
      const SizedBox(height: Space.lg),
      // Upload + list + delete for files attached to this project.
      AttachmentsSection(entityType: EntityTypes.project, entityId: p.id),
    ];
  }

  Widget _itemsPanel(String title, List<OverviewItem> items, String locale) {
    final l10n = AppLocalizations.of(context);
    return AppPanel(
      title: title,
      flush: true,
      child: items.isEmpty
          ? EmptyState(
              compact: true,
              icon: Icons.link_rounded,
              title: l10n.projSecEmpty,
              body: '',
            )
          : Column(
              children: [
                for (final item in items)
                  EntityRefTile(
                    entity: EntityRef(
                      type: item.type,
                      id: item.id,
                      title: item.title,
                      subtitle: [
                        if (item.status != null && item.status!.isNotEmpty)
                          item.status!,
                        if (item.subtitle != null && item.subtitle!.isNotEmpty)
                          item.subtitle!,
                        if (item.date != null)
                          formatAppDate(item.date!, locale),
                        if (item.amount != null)
                          formatMoney(item.amount, item.currencyCode, locale,
                              unknown: item.amount!),
                      ].join(' · '),
                    ),
                  ),
                const SizedBox(height: Space.sm),
              ],
            ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value});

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
        Text(value, style: t.body),
      ],
    );
  }
}

/// Budget vs actual (Rial by default) with income/net/remaining when
/// the hub payload reports them. Remaining is exact integer math on
/// decimal strings — never double money arithmetic.
class _BudgetVsActual extends StatelessWidget {
  const _BudgetVsActual({
    required this.spent,
    required this.budget,
    required this.income,
    required this.net,
    this.remaining,
    this.utilizationPercent,
    required this.currency,
    required this.locale,
  });

  final String? spent;
  final String? budget;
  final String? income;
  final String? net;
  final String? remaining;
  final double? utilizationPercent;
  final String? currency;
  final String locale;

  static BigInt? _intOf(String? amount) {
    if (amount == null) return null;
    final head = amount.trim().split('.').first;
    return BigInt.tryParse(head);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final c = context.colors;
    final spentInt = _intOf(spent);
    final budgetInt = _intOf(budget);
    // Prefer the backend's exact remaining/utilisation; fall back to
    // integer math on the decimal strings.
    final remaining = this.remaining ??
        ((spentInt != null && budgetInt != null)
            ? (budgetInt - spentInt).toString()
            : null);
    final fraction = utilizationPercent != null
        ? (utilizationPercent! / 100).clamp(0.0, 1.0)
        : (spentInt != null && budgetInt != null && budgetInt > BigInt.zero)
            ? (spentInt.toDouble() / budgetInt.toDouble()).clamp(0.0, 1.0)
            : null;
    Widget stat(String label, String? amount) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: t.caption),
            const SizedBox(height: 2),
            Text(
              formatMoney(amount, currency, locale, unknown: amount ?? '—'),
              style: t.numeric,
            ),
          ],
        );
    return AppPanel(
      title: l10n.hubBudgetVsActual,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.lg,
            runSpacing: Space.md,
            children: [
              stat(l10n.hubSpent, spent),
              stat(l10n.areasBudget, budget),
              if (remaining != null) stat(l10n.hubRemaining, remaining),
              if (income != null) stat(l10n.hubIncome, income),
              if (net != null) stat(l10n.hubNet, net),
            ],
          ),
          if (fraction != null) ...[
            const SizedBox(height: Space.md),
            Semantics(
              label: l10n.hubBudgetVsActual,
              value: '${(fraction * 100).round()}%',
              child: ClipRRect(
                borderRadius: Radii.allFull,
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 8,
                  backgroundColor: c.surfaceSunken,
                  color: fraction > 1 ? c.error : c.accent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
