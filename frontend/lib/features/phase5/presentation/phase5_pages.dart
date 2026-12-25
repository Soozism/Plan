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
import '../../../core/utils/parsing.dart';
import '../../ai_assistant/domain/ai_conversation.dart';
import '../../ai_assistant/presentation/ai_controller.dart';
import '../data/phase5_repository.dart';
import '../domain/phase5.dart';
import 'phase5_widgets.dart';

String _hhmm(DateTime d, String locale) {
  final raw =
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  return isFaLocale(locale) ? toFaDigits(raw) : raw;
}

String _minutesLabel(int minutes, String locale) {
  final raw = formatMinutes(minutes);
  return isFaLocale(locale) ? toFaDigits(raw) : raw;
}

// ---------------------------------------------------------------------------
// 62 · Day-plan proposal page
// ---------------------------------------------------------------------------

class DayPlanPage extends ConsumerStatefulWidget {
  const DayPlanPage({super.key});

  @override
  ConsumerState<DayPlanPage> createState() => _DayPlanPageState();
}

class _DayPlanPageState extends ConsumerState<DayPlanPage> {
  DayPlanProposal? _proposal;
  bool _generating = false;
  bool _accepting = false;
  String? _error;
  String? _doneMessage;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _generating = true;
      _error = null;
      _doneMessage = null;
    });
    final res =
        await ref.read(phase5RepositoryProvider).generateDayPlan(_today);
    if (!mounted) return;
    setState(() {
      _generating = false;
      if (res.errorOrNull != null) {
        _error = localizedErrorMessage(l10n, res.errorOrNull!);
      } else {
        _proposal = res.dataOrNull;
      }
    });
  }

  Future<void> _accept() async {
    final proposal = _proposal;
    if (proposal == null || _accepting) return;
    final l10n = AppLocalizations.of(context);
    final kept = proposal.blocks.where((b) => b.kept).toList();
    setState(() {
      _accepting = true;
      _error = null;
    });
    final res =
        await ref.read(phase5RepositoryProvider).acceptDayPlan(_today, kept);
    if (!mounted) return;
    setState(() {
      _accepting = false;
      if (res.errorOrNull != null) {
        _error = localizedErrorMessage(l10n, res.errorOrNull!);
      } else {
        _doneMessage =
            l10n.p5AcceptedDone('${res.dataOrNull?.createdCount ?? 0}');
        _proposal = null;
      }
    });
  }

  Future<void> _tweak(DayPlanBlock block) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final startController =
        TextEditingController(text: _hhmm(block.start, 'en'));
    final minutesController = TextEditingController(text: '${block.minutes}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(block.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: l10n.p5BlockStart,
              controller: startController,
              hint: '18:00',
            ),
            const SizedBox(height: Space.md),
            AppTextField(
              label: l10n.p5BlockMinutes,
              controller: minutesController,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: l10n.save,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final parts = startController.text.trim().split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    final minutes = int.tryParse(minutesController.text.trim());
    final base = block.start;
    final newStart = hour == null
        ? base
        : DateTime(base.year, base.month, base.day, hour.clamp(0, 23),
            (minute ?? 0).clamp(0, 59));
    setState(() {
      _proposal = _proposal
          ?.replaceBlock(block.tweaked(start: newStart, minutes: minutes));
    });
    // locale is read for digit shaping in the row; dialog stays ASCII.
    assert(locale.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final proposal = _proposal;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.p5DayPlanTitle,
            subtitle: l10n.p5DayPlanSub,
            actions: [
              AppButton(
                label: proposal == null ? l10n.p5Generate : l10n.p5Regenerate,
                icon: Icons.auto_awesome_rounded,
                loading: _generating,
                onPressed: _generating ? null : _generate,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(formatAppDate(_today, locale), style: t.bodySecondary),
          const SizedBox(height: Space.lg),
          if (_error != null) ...[
            AppNotice(message: _error!, tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          if (_doneMessage != null) ...[
            AppNotice(message: _doneMessage!, tone: BadgeTone.success),
            const SizedBox(height: Space.md),
          ],
          if (proposal == null)
            AppPanel(
              child: EmptyState(
                icon: Icons.today_outlined,
                title: l10n.p5DayPlanTitle,
                body: l10n.p5DayPlanEmpty,
                action: AppButton(
                  label: l10n.p5Generate,
                  icon: Icons.auto_awesome_rounded,
                  loading: _generating,
                  onPressed: _generating ? null : _generate,
                ),
              ),
            )
          else ...[
            AgentModeBanner(
              isLocal: proposal.isLocal,
              isPending: proposal.isPending,
              pendingReason: proposal.pendingReason,
              provider: proposal.provider,
            ),
            const SizedBox(height: Space.md),
            AppPanel(
              title: formatAppDate(proposal.date, locale),
              actions: [
                AppBadge(
                  label: l10n.p5Capacity(
                    _minutesLabel(proposal.keptMinutes, locale),
                    _minutesLabel(proposal.capacityMinutes, locale),
                  ),
                  tone: proposal.overCapacity
                      ? BadgeTone.error
                      : BadgeTone.success,
                ),
              ],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (proposal.overCapacity) ...[
                    AppNotice(
                        message: l10n.p5OverCapacity, tone: BadgeTone.warning),
                    const SizedBox(height: Space.md),
                  ],
                  for (final w in proposal.warnings) ...[
                    AppNotice(message: w, tone: BadgeTone.warning),
                    const SizedBox(height: Space.sm),
                  ],
                  if (proposal.blocks.isEmpty)
                    EmptyState(
                      compact: true,
                      icon: Icons.event_busy_outlined,
                      title: l10n.p5DayPlanNoBlocks,
                    )
                  else
                    for (final block in proposal.blocks) ...[
                      _DayPlanBlockRow(
                        block: block,
                        onDecision: (decision) => setState(() {
                          _proposal = _proposal?.replaceBlock(
                              block.copyWith(decision: decision));
                        }),
                        onTweak: () => _tweak(block),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                  const SizedBox(height: Space.md),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: l10n.p5AcceptSelected,
                      icon: Icons.check_rounded,
                      loading: _accepting,
                      onPressed:
                          _accepting || proposal.blocks.every((b) => !b.kept)
                              ? null
                              : _accept,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

class _DayPlanBlockRow extends StatelessWidget {
  const _DayPlanBlockRow({
    required this.block,
    required this.onDecision,
    required this.onTweak,
  });

  final DayPlanBlock block;
  final ValueChanged<DayPlanDecision> onDecision;
  final VoidCallback onTweak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dropped = !block.kept;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: dropped ? c.surfaceSunken : c.surface,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(
                label:
                    '${_hhmm(block.start, locale)}–${_hhmm(block.end, locale)}',
                tone: BadgeTone.accent,
              ),
              Text(
                block.title,
                style: t.heading.copyWith(
                  decoration: dropped ? TextDecoration.lineThrough : null,
                ),
              ),
              AppBadge(label: _minutesLabel(block.minutes, locale)),
              if (block.kind.isNotEmpty) AppBadge(label: block.kind),
            ],
          ),
          if (block.reason.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            Text('${l10n.p5Reason}: ${block.reason}', style: t.bodySecondary),
          ],
          if (block.citations.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            CitationChips(citations: block.citations),
          ],
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            children: [
              ChoiceChip(
                label: Text(l10n.p5BlockAccept),
                selected: block.kept,
                onSelected: (_) => onDecision(DayPlanDecision.kept),
              ),
              ChoiceChip(
                label: Text(l10n.p5BlockReject),
                selected: dropped,
                onSelected: (_) => onDecision(DayPlanDecision.dropped),
              ),
              ActionChip(
                avatar: const Icon(Icons.tune_rounded, size: 16),
                label: Text(l10n.p5BlockTweak),
                onPressed: onTweak,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 62 · Weekly review narrative page
// ---------------------------------------------------------------------------

class WeeklyNarrativePage extends ConsumerWidget {
  const WeeklyNarrativePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final narrative = ref.watch(weeklyNarrativeProvider(today));
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.p5WeeklyTitle,
            subtitle: l10n.p5WeeklySub,
            actions: [
              AppButton(
                label: l10n.p5WeeklyRefresh,
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: () => ref.invalidate(weeklyNarrativeProvider(today)),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          AsyncRegion<WeeklyNarrative>(
            value: narrative,
            loading: const SkeletonRows(rows: 5),
            isEmpty: (n) => n.isEmpty,
            empty: AppPanel(
              child: EmptyState(
                icon: Icons.rate_review_outlined,
                title: l10n.p5WeeklyTitle,
                body: l10n.p5WeeklyEmpty,
              ),
            ),
            onRetry: () => ref.invalidate(weeklyNarrativeProvider(today)),
            builder: (n) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AgentModeBanner(
                  isLocal: n.isLocal,
                  isPending: n.isPending,
                  pendingReason: n.pendingReason,
                  provider: n.provider,
                ),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.xs,
                  children: [
                    if (n.weekStart != null)
                      AppBadge(
                        label:
                            '${formatAppDate(n.weekStart!, locale)} – ${n.weekEnd == null ? '' : formatAppDate(n.weekEnd!, locale)}',
                        tone: BadgeTone.accent,
                      ),
                    if (n.tasksDone != null)
                      AppBadge(label: l10n.p5TasksDone('${n.tasksDone}')),
                    if (n.spentRial != null)
                      AppBadge(
                        label: l10n.p5SpentRial(formatMoney(
                            n.spentRial, 'IRR', locale,
                            unknown: '0 IRR')),
                      ),
                  ],
                ),
                const SizedBox(height: Space.md),
                for (final section in n.sections) ...[
                  AppPanel(
                    title: section.title.isEmpty ? null : section.title,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(section.body, style: t.body),
                        if (section.citations.isNotEmpty) ...[
                          const SizedBox(height: Space.md),
                          CitationChips(
                            citations: section.citations,
                            label: l10n.p5Sources,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.md),
                ],
                if (n.citations.isNotEmpty)
                  CitationChips(citations: n.citations, label: l10n.p5Sources),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 62 · Approvals list (approve executes, result shown)
// ---------------------------------------------------------------------------

class ApprovalsPage extends ConsumerStatefulWidget {
  const ApprovalsPage({super.key});

  @override
  ConsumerState<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends ConsumerState<ApprovalsPage> {
  final Map<String, AiApproval> _decided = {};
  String? _busyId;

  Future<void> _decide(AiApproval approval, bool approve) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busyId = approval.id);
    final (result, error) = await decideAiApproval(
      ref,
      approvalId: approval.id,
      approve: approve,
    );
    if (!mounted) return;
    setState(() {
      _busyId = null;
      if (result != null) _decided[approval.id] = result;
    });
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final approvals = ref.watch(allAiApprovalsProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
              title: l10n.p5ApprovalsTitle, subtitle: l10n.p5ApprovalsSub),
          const SizedBox(height: Space.lg),
          AsyncRegion<List<AiApproval>>(
            value: approvals,
            loading: const SkeletonRows(rows: 4),
            isEmpty: (list) => list.isEmpty && _decided.isEmpty,
            empty: AppPanel(
              child: EmptyState(
                icon: Icons.fact_check_outlined,
                title: l10n.p5ApprovalsTitle,
                body: l10n.p5ApprovalsEmpty,
              ),
            ),
            onRetry: () => ref.invalidate(allAiApprovalsProvider),
            builder: (list) {
              final merged = [
                for (final a in list) _decided[a.id] ?? a,
                for (final a in _decided.values)
                  if (!list.any((x) => x.id == a.id)) a,
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final approval in merged) ...[
                    ApprovalCard(
                      approval: approval,
                      busy: _busyId == approval.id,
                      onDecide: (approve) => _decide(approval, approve),
                    ),
                    const SizedBox(height: Space.md),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

class ApprovalCard extends StatelessWidget {
  const ApprovalCard({
    super.key,
    required this.approval,
    required this.onDecide,
    this.busy = false,
  });

  final AiApproval approval;
  final ValueChanged<bool> onDecide;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final statusLabel = approval.isPending
        ? l10n.p5ApprovalPending
        : approval.isRejected
            ? l10n.p5ApprovalRejected
            : l10n.p5ApprovalExecuted;
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                approval.title.isEmpty ? approval.actionType : approval.title,
                style: t.heading,
              ),
              AppBadge(
                label: statusLabel,
                tone: approval.isPending
                    ? BadgeTone.warning
                    : approval.isRejected
                        ? BadgeTone.error
                        : BadgeTone.success,
                dot: true,
              ),
              if (approval.actionType.isNotEmpty)
                AppBadge(label: approval.actionType),
            ],
          ),
          if (approval.detail.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            Text(approval.detail, style: t.bodySecondary),
          ],
          if (approval.resultSummary.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            AppNotice(
              message: l10n.p5ApprovalResult(approval.resultSummary),
              tone: BadgeTone.success,
            ),
          ],
          if (approval.resultEntity != null) ...[
            const SizedBox(height: Space.sm),
            CitationChips(citations: [approval.resultEntity!]),
          ],
          if (approval.decidedAt != null) ...[
            const SizedBox(height: Space.xs),
            Text(formatAppDateTime(approval.decidedAt!, locale),
                style: t.caption),
          ],
          if (approval.isPending) ...[
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.sm,
              children: [
                AppButton(
                  label: l10n.aiApprove,
                  icon: Icons.check_rounded,
                  loading: busy,
                  onPressed: busy ? null : () => onDecide(true),
                ),
                AppButton(
                  label: l10n.aiReject,
                  variant: AppButtonVariant.ghost,
                  onPressed: busy ? null : () => onDecide(false),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
