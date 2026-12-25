/// Phase-4 pages: Canvas boards list + board (24), estimate bias
/// (33), habit shrink suggestions section (45), money flow (54),
/// automation rules (59), notification center (61), insights
/// section with correlation / year heatmap / adherence (66/67).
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
import '../../../core/utils/jalali.dart';
import '../../notifications/presentation/notifications_controller.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/entity_picker.dart';
import '../../phase6/presentation/phase6_pages.dart' show ShareBoardButton;
import '../data/phase4_repository.dart';
import '../domain/phase4.dart';
import 'phase4_widgets.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));

void _go(BuildContext context, String route) {
  try {
    context.push(route);
  } on Object {
    // No router in tests.
  }
}

String _kindLabel(AppLocalizations l10n, BoardKind kind) => switch (kind) {
      BoardKind.strategy => l10n.p4KindStrategy,
      BoardKind.architecture => l10n.p4KindArchitecture,
      BoardKind.lifeAreas => l10n.p4KindLifeAreas,
      BoardKind.freeform => l10n.p4KindFree,
    };

// ---------------------------------------------------------------------------
// 24 · Boards list
// ---------------------------------------------------------------------------

class BoardsListPage extends ConsumerWidget {
  const BoardsListPage({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    var kind = BoardKind.freeform;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p4NewBoard, style: ctx.type.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: controller,
                label: l10n.p4BoardTitle,
                autofocus: true,
              ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.xs,
                children: [
                  for (final k in BoardKind.values)
                    ChoiceChip(
                      label: Text(_kindLabel(l10n, k)),
                      selected: kind == k,
                      onSelected: (_) => setState(() => kind = k),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            AppButton(
              label: l10n.p4Cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p4Create,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final title = controller.text.trim();
    if (title.isEmpty) return;
    final res = await ref
        .read(phase4RepositoryProvider)
        .createBoard(title: title, kind: kind);
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(boardsProvider);
      _go(context, '/canvas/${res.dataOrNull!.id}');
    } else {
      _snack(context, l10n.p4SaveFailed);
    }
  }

  Future<void> _fromTemplate(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final res = await ref
        .read(phase4RepositoryProvider)
        .createBoardFromTemplate(migrationStrategyTemplate());
    if (!context.mounted) return;
    if (res.isSuccess) {
      ref.invalidate(boardsProvider);
      _go(context, '/canvas/${res.dataOrNull!.id}');
    } else {
      _snack(context, l10n.p4SaveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final boards = ref.watch(boardsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.p4Canvas,
          subtitle: l10n.p4CanvasSub,
          actions: [
            AppButton(
              label: l10n.p4NewBoard,
              icon: Icons.add_rounded,
              onPressed: () => _create(context, ref),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          child: Row(
            children: [
              Icon(Icons.route_outlined, color: context.colors.accent),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.p4MigrationTemplate, style: context.type.heading),
                    Text(l10n.p4MigrationTemplateSub,
                        style: context.type.bodySecondary),
                  ],
                ),
              ),
              AppButton(
                label: l10n.p4UseTemplate,
                variant: AppButtonVariant.secondary,
                onPressed: () => _fromTemplate(context, ref),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<List<CanvasBoard>>(
            value: boards,
            loading: const SkeletonRows(rows: 5),
            isEmpty: (list) => list.isEmpty,
            empty: EmptyState(
              icon: Icons.dashboard_customize_outlined,
              title: l10n.p4BoardsEmpty,
            ),
            onRetry: () => ref.invalidate(boardsProvider),
            builder: (list) => ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
              itemBuilder: (context, i) {
                final board = list[i];
                return AppPanel(
                  child: InkWell(
                    onTap: () => _go(context, '/canvas/${board.id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(board.title, style: context.type.heading),
                              Text(
                                '${_kindLabel(l10n, board.kind)} · '
                                '${formatAppCount(board.cards.length, locale)} ${l10n.p4Cards} · '
                                '${formatAppCount(board.edges.length, locale)} ${l10n.p4Edges}'
                                '${board.updatedAt == null ? '' : ' · ${formatAppDate(board.updatedAt!, locale)}'}',
                                style: context.type.caption,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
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
// 24 · Canvas board page
// ---------------------------------------------------------------------------

class CanvasBoardPage extends ConsumerStatefulWidget {
  const CanvasBoardPage({super.key, required this.boardId});
  final String boardId;

  @override
  ConsumerState<CanvasBoardPage> createState() => _CanvasBoardPageState();
}

class _CanvasBoardPageState extends ConsumerState<CanvasBoardPage> {
  CanvasBoard? _local;

  Future<void> _moveCard(
      CanvasBoard board, BoardCard card, double x, double y) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _local = board.copyWith(cards: [
        for (final c in board.cards) c.id == card.id ? c.movedTo(x, y) : c,
      ]);
    });
    final res = await ref
        .read(phase4RepositoryProvider)
        .moveCard(board.id, card.id, x, y);
    if (!mounted) return;
    if (!res.isSuccess) _snack(context, l10n.p4SaveFailed);
  }

  Future<void> _addCard(CanvasBoard board) async {
    final l10n = AppLocalizations.of(context);
    EntityRef? picked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p4PickEntity, style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 520,
          child: EntityPicker(
            onChanged: (selected) =>
                picked = selected.isEmpty ? null : selected.first,
          ),
        ),
        actions: [
          AppButton(
            label: l10n.p4Cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p4AddCard,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || picked == null || !mounted) return;
    final entity = picked!;
    final card = BoardCard(
      id: '',
      entityType: entity.type,
      entityId: entity.id,
      title: entity.title,
      subtitle: entity.subtitle ?? '',
      x: 60 + board.cards.length * 36 % 720,
      y: 60 + board.cards.length * 28 % 420,
    );
    final res =
        await ref.read(phase4RepositoryProvider).addCard(board.id, card);
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() => _local = null);
      ref.invalidate(boardProvider(board.id));
    } else {
      _snack(context, l10n.p4SaveFailed);
    }
  }

  Future<void> _addEdge(CanvasBoard board) async {
    final l10n = AppLocalizations.of(context);
    if (board.cards.length < 2) return;
    var from = board.cards.first;
    var to = board.cards[1];
    final labelController = TextEditingController(text: 'blocks');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.p4AddEdge, style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.p4EdgeFrom, style: ctx.type.label),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final card in board.cards)
                      ChoiceChip(
                        label: Text(card.title),
                        selected: from.id == card.id,
                        onSelected: (_) => setState(() => from = card),
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                Text(l10n.p4EdgeTo, style: ctx.type.label),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final card in board.cards)
                      ChoiceChip(
                        label: Text(card.title),
                        selected: to.id == card.id,
                        onSelected: (_) => setState(() => to = card),
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                AppTextField(
                  controller: labelController,
                  label: l10n.p4EdgeLabel,
                ),
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.p4Cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.p4AddEdge,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || from.id == to.id) return;
    final label = labelController.text.trim().isEmpty
        ? 'related'
        : labelController.text.trim();
    final repo = ref.read(phase4RepositoryProvider);
    final res = await repo.addEdge(
      board.id,
      BoardEdge(id: '', fromCardId: from.id, toCardId: to.id, label: label),
    );
    if (!mounted) return;
    if (!res.isSuccess) {
      _snack(context, l10n.p4SaveFailed);
      return;
    }
    final edge = res.dataOrNull!;
    // Convert-to-real-link suggestion (spec 24): offer immediately
    // after the edge lands on the board.
    final convert = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.p4ConvertEdgeTitle, style: ctx.type.sectionTitle),
        content: Text(
          l10n.p4ConvertEdgeBody(from.title, to.title),
          style: ctx.type.bodySecondary,
        ),
        actions: [
          AppButton(
            label: l10n.p4KeepEdgeOnly,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.p4ConvertEdge,
            icon: Icons.link_rounded,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (convert == true) {
      final converted = await repo.convertEdge(
        boardId: board.id,
        edge: edge,
        from: from,
        to: to,
      );
      if (!mounted) return;
      _snack(context,
          converted.isSuccess ? l10n.p4EdgeConverted : l10n.p4SaveFailed);
    } else {
      _snack(context, l10n.p4EdgeSaved);
    }
    setState(() => _local = null);
    ref.invalidate(boardProvider(board.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final boardAsync = ref.watch(boardProvider(widget.boardId));
    return AsyncRegion<CanvasBoard>(
      value: boardAsync,
      loading: const SkeletonRows(rows: 8),
      onRetry: () => ref.invalidate(boardProvider(widget.boardId)),
      builder: (server) {
        final board = _local ?? server;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: board.title,
              subtitle: '${_kindLabel(l10n, board.kind)} · ${l10n.p4CanvasSub}',
              actions: [
                ShareBoardButton(boardId: board.id),
                AppButton(
                  label: l10n.p4AddCard,
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _addCard(board),
                ),
                AppButton(
                  label: l10n.p4AddEdge,
                  icon: Icons.timeline_rounded,
                  onPressed:
                      board.cards.length < 2 ? null : () => _addEdge(board),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            Expanded(
              child: AppPanel(
                flush: true,
                child: CanvasBoardView(
                  board: board,
                  onCardMoved: (card, x, y) => _moveCard(board, card, x, y),
                  onCardTap: (card) {
                    final route = card.route;
                    if (route != null) _go(context, route);
                  },
                  onCardRemove: (card) async {
                    final res = await ref
                        .read(phase4RepositoryProvider)
                        .removeCard(board.id, card.id);
                    if (!context.mounted) return;
                    if (res.isSuccess) {
                      setState(() => _local = null);
                      ref.invalidate(boardProvider(board.id));
                    } else {
                      _snack(context, l10n.p4SaveFailed);
                    }
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 33 · Estimate bias page; 45 · habit suggestions section
// ---------------------------------------------------------------------------

class EstimateBiasPage extends ConsumerWidget {
  const EstimateBiasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bias = ref.watch(estimateBiasProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
              title: l10n.p4EstimateBias, subtitle: l10n.p4EstimateBiasSub),
          const SizedBox(height: Space.md),
          const EstimatePadBanner(),
          AppPanel(
            child: AsyncRegion<EstimateBias>(
              value: bias,
              loading: const SkeletonRows(rows: 6),
              onRetry: () => ref.invalidate(estimateBiasProvider),
              builder: (data) => EstimateBiasView(bias: data),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shrink suggestion cards for the habits page (45). Renders nothing
/// when there is no suggestion.
class HabitSuggestionsSection extends ConsumerStatefulWidget {
  const HabitSuggestionsSection({super.key});

  @override
  ConsumerState<HabitSuggestionsSection> createState() =>
      _HabitSuggestionsSectionState();
}

class _HabitSuggestionsSectionState
    extends ConsumerState<HabitSuggestionsSection> {
  final Set<String> _dismissed = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final suggestions = ref.watch(habitSuggestionsProvider).value ?? const [];
    final visible = [
      for (final s in suggestions)
        if (!_dismissed.contains(s.id)) s,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final suggestion in visible) ...[
          HabitShrinkCard(
            suggestion: suggestion,
            onAccept: () async {
              final res = await ref
                  .read(phase4RepositoryProvider)
                  .acceptHabitSuggestion(suggestion);
              if (!context.mounted) return;
              if (res.isSuccess) {
                setState(() => _dismissed.add(suggestion.id));
                _snack(context, l10n.p4HabitShrinkDone);
                ref.invalidate(habitSuggestionsProvider);
              } else {
                _snack(context, l10n.p4SaveFailed);
              }
            },
            onDismiss: () async {
              setState(() => _dismissed.add(suggestion.id));
              await ref
                  .read(phase4RepositoryProvider)
                  .dismissHabitSuggestion(suggestion);
            },
          ),
          const SizedBox(height: Space.md),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 54 · Money flow page + section
// ---------------------------------------------------------------------------

class FinanceFlowSection extends ConsumerStatefulWidget {
  const FinanceFlowSection({super.key});

  @override
  ConsumerState<FinanceFlowSection> createState() => _FinanceFlowSectionState();
}

class _FinanceFlowSectionState extends ConsumerState<FinanceFlowSection> {
  bool _byArea = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final age = ref.watch(ageOfMoneyProvider);
    final sankey = ref.watch(sankeyProvider(l10n.p4UnassignedFlow));
    final treemap = ref.watch(treemapProvider(l10n.p4OtherSpend));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPanel(
          title: l10n.p4AgeOfMoney,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.p4AgeOfMoneySub, style: context.type.bodySecondary),
              const SizedBox(height: Space.sm),
              AsyncRegion<AgeOfMoney>(
                value: age,
                loading: const SkeletonRows(rows: 3),
                onRetry: () => ref.invalidate(ageOfMoneyProvider),
                builder: (data) => AgeOfMoneyView(age: data),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.p4Sankey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.p4SankeySub, style: context.type.bodySecondary),
              const SizedBox(height: Space.sm),
              AsyncRegion<SankeyData>(
                value: sankey,
                loading: const SkeletonRows(rows: 5),
                isEmpty: (d) => d.isEmpty,
                empty: EmptyState(
                  compact: true,
                  icon: Icons.account_tree_outlined,
                  title: l10n.p4FlowEmpty,
                ),
                onRetry: () =>
                    ref.invalidate(sankeyProvider(l10n.p4UnassignedFlow)),
                builder: (data) => SankeyChart(data: data),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.p4Treemap,
          actions: [
            ChoiceChip(
              label: Text(l10n.p4ByProject),
              selected: !_byArea,
              onSelected: (_) => setState(() => _byArea = false),
            ),
            const SizedBox(width: Space.xs),
            ChoiceChip(
              label: Text(l10n.p4ByArea),
              selected: _byArea,
              onSelected: (_) => setState(() => _byArea = true),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.p4TreemapSub, style: context.type.bodySecondary),
              const SizedBox(height: Space.sm),
              AsyncRegion<TreemapData>(
                value: treemap,
                loading: const SkeletonRows(rows: 5),
                isEmpty: (d) => d.isEmpty,
                empty: EmptyState(
                  compact: true,
                  icon: Icons.grid_view_outlined,
                  title: l10n.p4FlowEmpty,
                ),
                onRetry: () =>
                    ref.invalidate(treemapProvider(l10n.p4OtherSpend)),
                builder: (data) => TreemapChart(
                  items: _byArea ? data.byArea : data.byProject,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class FinanceFlowPage extends StatelessWidget {
  const FinanceFlowPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
              title: l10n.p4FinanceFlow, subtitle: l10n.p4FinanceFlowSub),
          const SizedBox(height: Space.md),
          const FinanceFlowSection(),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 59 · Automation rules page
// ---------------------------------------------------------------------------

class AutomationRulesPage extends ConsumerStatefulWidget {
  const AutomationRulesPage({super.key});

  @override
  ConsumerState<AutomationRulesPage> createState() =>
      _AutomationRulesPageState();
}

class _AutomationRulesPageState extends ConsumerState<AutomationRulesPage> {
  final Map<String, bool> _localEnabled = {};
  String? _expandedId;

  Future<void> _toggle(AutomationRule rule, bool enabled) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _localEnabled[rule.id] = enabled);
    final res =
        await ref.read(phase4RepositoryProvider).toggleRule(rule, enabled);
    if (!mounted) return;
    if (!res.isSuccess) {
      setState(() => _localEnabled[rule.id] = !enabled);
      _snack(context, l10n.p4SaveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final rules = ref.watch(automationRulesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: l10n.p4Rules, subtitle: l10n.p4RulesSub),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<List<AutomationRule>>(
            value: rules,
            loading: const SkeletonRows(rows: 6),
            isEmpty: (list) => list.isEmpty,
            empty: EmptyState(
              icon: Icons.bolt_outlined,
              title: l10n.p4RulesEmpty,
            ),
            onRetry: () => ref.invalidate(automationRulesProvider),
            builder: (list) => ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
              itemBuilder: (context, i) {
                final rule = list[i];
                final enabled = _localEnabled[rule.id] ?? rule.enabled;
                final expanded = _expandedId == rule.id;
                return AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(rule.title, style: context.type.heading),
                                if (rule.trigger.isNotEmpty)
                                  Text(
                                    '${l10n.p4RuleTrigger}: ${rule.trigger}'
                                    '${rule.action.isEmpty ? '' : ' · ${l10n.p4RuleAction}: ${rule.action}'}',
                                    style: context.type.bodySecondary,
                                  ),
                                Text(
                                  rule.lastRunAt == null
                                      ? l10n.p4RuleNeverRun
                                      : l10n.p4RuleLastRun(formatAppDateTime(
                                          rule.lastRunAt!, locale)),
                                  style: context.type.caption,
                                ),
                              ],
                            ),
                          ),
                          AppBadge(
                            label: enabled
                                ? l10n.p4RuleEnabled
                                : l10n.p4RuleDisabled,
                            tone:
                                enabled ? BadgeTone.success : BadgeTone.neutral,
                          ),
                          Switch(
                            key: ValueKey('rule-toggle-${rule.id}'),
                            value: enabled,
                            onChanged: (value) => _toggle(rule, value),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: Space.sm,
                        children: [
                          AppButton(
                            label: l10n.p4RuleRunNow,
                            icon: Icons.play_arrow_rounded,
                            variant: AppButtonVariant.secondary,
                            onPressed: enabled
                                ? () async {
                                    final res = await ref
                                        .read(phase4RepositoryProvider)
                                        .runRule(rule);
                                    if (!context.mounted) return;
                                    _snack(
                                        context,
                                        res.isSuccess
                                            ? l10n.p4Saved
                                            : l10n.p4SaveFailed);
                                    ref.invalidate(ruleRunLogProvider(rule.id));
                                  }
                                : null,
                          ),
                          AppButton(
                            label: l10n.p4RuleRunLog,
                            icon: Icons.history_rounded,
                            variant: AppButtonVariant.ghost,
                            onPressed: () => setState(
                                () => _expandedId = expanded ? null : rule.id),
                          ),
                        ],
                      ),
                      if (expanded) ...[
                        const SizedBox(height: Space.sm),
                        _RuleRunLog(ruleId: rule.id),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _RuleRunLog extends ConsumerWidget {
  const _RuleRunLog({required this.ruleId});
  final String ruleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final log = ref.watch(ruleRunLogProvider(ruleId));
    return AsyncRegion<List<RuleRun>>(
      value: log,
      loading: const SkeletonRows(rows: 3),
      isEmpty: (list) => list.isEmpty,
      empty: Text(l10n.p4RuleRunsEmpty, style: context.type.bodySecondary),
      onRetry: () => ref.invalidate(ruleRunLogProvider(ruleId)),
      builder: (list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final run in list)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xxs),
              child: Row(
                children: [
                  Icon(
                    run.status.contains('fail') || run.status.contains('error')
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 16,
                    color: run.status.contains('fail')
                        ? context.colors.error
                        : context.colors.success,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      [
                        if (run.ranAt != null)
                          formatAppDateTime(run.ranAt!, locale),
                        if (run.status.isNotEmpty) run.status,
                        if (run.detail.isNotEmpty) run.detail,
                      ].join(' · '),
                      style: context.type.bodySecondary,
                    ),
                  ),
                  if (run.affectedCount > 0)
                    AppBadge(label: formatAppCount(run.affectedCount, locale)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 61 · Notification center: digest groups, quiet window, direct actions
// ---------------------------------------------------------------------------

String? _digestRoute(DigestItem item) {
  final url = item.url;
  if (url == null || !url.startsWith('/')) return null;
  final path = url.replaceFirst(RegExp(r'^/api/v1'), '');
  if (path.startsWith('/ai/')) return '/ai';
  if (path.startsWith('/planner/tasks')) return '/planner/tasks';
  if (path.startsWith('/planner')) return '/planner/my-day';
  if (path.startsWith('/habits')) return '/habits';
  if (path.startsWith('/finance')) return '/finance';
  if (path.startsWith('/goals')) return '/goals';
  if (path.startsWith('/projects')) return '/projects';
  if (path.startsWith('/people')) return '/people';
  if (path.startsWith('/notes')) return '/notes';
  if (path.startsWith('/relations/canvas/boards')) return '/canvas';
  if (path.startsWith('/relations/rules')) return '/automation';
  return path;
}

class NotificationCenterPage extends ConsumerStatefulWidget {
  const NotificationCenterPage({super.key});

  @override
  ConsumerState<NotificationCenterPage> createState() =>
      _NotificationCenterPageState();
}

class _NotificationCenterPageState
    extends ConsumerState<NotificationCenterPage> {
  QuietWindow? _localWindow;
  final Set<String> _localRead = {};

  Future<void> _saveWindow(QuietWindow window) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _localWindow = window);
    final res =
        await ref.read(phase4RepositoryProvider).saveQuietWindow(window);
    if (!mounted) return;
    _snack(
        context, res.isSuccess ? l10n.p4NotifSettingsSaved : l10n.p4SaveFailed);
    if (res.isSuccess) ref.invalidate(quietWindowProvider);
  }

  Future<void> _pickTime(
    QuietWindow window,
    int hour,
    int minute,
    QuietWindow Function(QuietWindow, TimeOfDay) apply,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (picked == null || !mounted) return;
    await _saveWindow(apply(window, picked));
  }

  String _timeLabel(BuildContext context, int hour, int minute) {
    final locale = _locale(context);
    final date = DateTime(2026, 1, 1, hour, minute);
    return formatAppTime(date, locale);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    final digest = ref.watch(notificationDigestProvider);
    final windowAsync = ref.watch(quietWindowProvider);
    final window = _localWindow ?? windowAsync.value ?? const QuietWindow();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
              title: l10n.p4NotifCenter, subtitle: l10n.p4NotifCenterSub),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.p4QuietWindow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.p4QuietWindowSub, style: context.type.bodySecondary),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    Expanded(child: Text(l10n.p4QuietEnabled)),
                    Switch(
                      key: const ValueKey('quiet-window-toggle'),
                      value: window.enabled,
                      onChanged: (value) =>
                          _saveWindow(window.copyWith(enabled: value)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.sm,
                  children: [
                    AppButton(
                      label:
                          '${l10n.p4QuietFrom} ${_timeLabel(context, window.fromHour, window.fromMinute)}',
                      icon: Icons.nightlight_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: window.enabled
                          ? () => _pickTime(
                                window,
                                window.fromHour,
                                window.fromMinute,
                                (w, t) => w.copyWith(
                                    fromHour: t.hour, fromMinute: t.minute),
                              )
                          : null,
                    ),
                    AppButton(
                      label:
                          '${l10n.p4QuietTo} ${_timeLabel(context, window.toHour, window.toMinute)}',
                      icon: Icons.wb_sunny_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: window.enabled
                          ? () => _pickTime(
                                window,
                                window.toHour,
                                window.toMinute,
                                (w, t) => w.copyWith(
                                    toHour: t.hour, toMinute: t.minute),
                              )
                          : null,
                    ),
                    AppButton(
                      label:
                          '${l10n.p4DigestTime} ${_timeLabel(context, window.digestHour, window.digestMinute)}',
                      icon: Icons.summarize_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _pickTime(
                        window,
                        window.digestHour,
                        window.digestMinute,
                        (w, t) => w.copyWith(
                            digestHour: t.hour, digestMinute: t.minute),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          AppPanel(
            title: l10n.p4DigestTitle,
            child: AsyncRegion<NotificationDigest>(
              value: digest,
              loading: const SkeletonRows(rows: 6),
              isEmpty: (d) => d.isEmpty,
              empty: EmptyState(
                compact: true,
                icon: Icons.notifications_none_rounded,
                title: l10n.p4DigestEmpty,
              ),
              onRetry: () => ref.invalidate(notificationDigestProvider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in data.groups) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(group.kind,
                              style: context.type.sectionTitle),
                        ),
                        AppBadge(
                          label: l10n.p4DigestGroupCount(
                              formatAppCount(group.items.length, locale)),
                          tone: group.unread > 0
                              ? BadgeTone.accent
                              : BadgeTone.neutral,
                        ),
                      ],
                    ),
                    for (final item in group.items)
                      _DigestRow(
                        item: _localRead.contains(item.id)
                            ? item.copyWith(isRead: true)
                            : item,
                        onMarkRead: () async {
                          setState(() => _localRead.add(item.id));
                          await ref
                              .read(phase4RepositoryProvider)
                              .markNotificationRead(item.id);
                          ref.invalidate(unreadNotificationCountProvider);
                        },
                        onOpen: () {
                          final route = _digestRoute(item);
                          if (route != null) _go(context, route);
                        },
                      ),
                    const SizedBox(height: Space.md),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }
}

class _DigestRow extends StatelessWidget {
  const _DigestRow({
    required this.item,
    required this.onMarkRead,
    required this.onOpen,
  });

  final DigestItem item;
  final VoidCallback onMarkRead;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _locale(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            item.isRead
                ? Icons.notifications_none_rounded
                : Icons.notifications_rounded,
            size: 18,
            color: item.isRead ? null : context.colors.accentText,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: context.type.body.copyWith(
                    fontWeight: item.isRead ? FontWeight.w400 : FontWeight.w600,
                  ),
                ),
                if (item.body.isNotEmpty || item.createdAt != null)
                  Text(
                    [
                      if (item.body.isNotEmpty) item.body,
                      if (item.createdAt != null)
                        formatAppDateTime(item.createdAt!, locale),
                    ].join(' · '),
                    style: context.type.caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (!item.isRead)
            AppButton(
              label: l10n.p4MarkRead,
              variant: AppButtonVariant.ghost,
              onPressed: onMarkRead,
            ),
          if (item.url != null)
            AppButton(
              label: item.actionLabel.isEmpty
                  ? l10n.p4OpenAction
                  : item.actionLabel,
              variant: AppButtonVariant.secondary,
              onPressed: onOpen,
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 66/67 · Insights section: correlation, year heatmap, adherence toggle
// ---------------------------------------------------------------------------

class InsightsPhase4Section extends ConsumerWidget {
  const InsightsPhase4Section({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final correlations = ref.watch(correlationsProvider);
    final heatmap = ref.watch(yearHeatmapProvider);
    final adherence = ref.watch(adherenceProvider);
    final adherenceVisible = ref.watch(adherenceVisibleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPanel(
          title: l10n.p4Correlation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.p4CorrelationSub, style: context.type.bodySecondary),
              const SizedBox(height: Space.sm),
              AsyncRegion<List<CorrelationPair>>(
                value: correlations,
                loading: const SkeletonRows(rows: 4),
                onRetry: () => ref.invalidate(correlationsProvider),
                builder: (data) => CorrelationList(pairs: data),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.p4YearHeatmap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.p4YearHeatmapSub, style: context.type.bodySecondary),
              const SizedBox(height: Space.sm),
              AsyncRegion<List<HeatmapDay>>(
                value: heatmap,
                loading: const SkeletonRows(rows: 4),
                onRetry: () => ref.invalidate(yearHeatmapProvider),
                builder: (data) => YearHeatmapView(days: data),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        AppPanel(
          title: l10n.p4Adherence,
          actions: [
            Text(l10n.p4AdherenceShow, style: context.type.caption),
            Switch(
              key: const ValueKey('adherence-toggle'),
              value: adherenceVisible,
              onChanged: (value) =>
                  ref.read(adherenceVisibleProvider.notifier).set(value),
            ),
          ],
          child: adherenceVisible
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.p4AdherenceSub,
                        style: context.type.bodySecondary),
                    const SizedBox(height: Space.sm),
                    AsyncRegion<List<AdherenceWeek>>(
                      value: adherence,
                      loading: const SkeletonRows(rows: 4),
                      onRetry: () => ref.invalidate(adherenceProvider),
                      builder: (data) => AdherenceTrend(weeks: data),
                    ),
                  ],
                )
              : Text(l10n.p4AdherenceHidden, style: context.type.bodySecondary),
        ),
      ],
    );
  }
}
