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
import 'package:go_router/go_router.dart';

import '../../phase5/presentation/phase5_widgets.dart';
import '../domain/ai_conversation.dart';
import 'ai_controller.dart';

class AiAssistantPage extends ConsumerStatefulWidget {
  const AiAssistantPage({super.key});
  @override
  ConsumerState<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends ConsumerState<AiAssistantPage> {
  String? _selectedId;

  Future<void> _newConversation() async {
    final l10n = AppLocalizations.of(context);
    final (conversation, error) = await createAiConversation(ref);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else if (conversation != null) {
      setState(() => _selectedId = conversation.id);
    }
  }

  Future<void> _delete(AiConversation conversation) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.aiDeleteConversationTitle),
        content: Text(
          conversation.title.trim().isEmpty
              ? l10n.aiUntitledConversation
              : conversation.title,
        ),
        actions: [
          AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false)),
          AppButton(
              label: l10n.delete,
              variant: AppButtonVariant.danger,
              onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await deleteAiConversation(ref, conversation.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else {
      if (_selectedId == conversation.id) setState(() => _selectedId = null);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.aiConversationDeleted)),
      );
    }
  }

  Widget _listPanel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final conversations = ref.watch(aiConversationsControllerProvider);
    return AppPanel(
      flush: true,
      child: AsyncRegion<List<AiConversation>>(
        value: conversations,
        loading: const Padding(
            padding: EdgeInsets.all(Space.lg), child: SkeletonRows(rows: 4)),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.forum_outlined,
          title: l10n.aiEmptyTitle,
          body: l10n.aiEmptyBody,
          action: AppButton(
              label: l10n.aiNewConversation,
              icon: Icons.add_rounded,
              onPressed: _newConversation),
        ),
        onRetry: () => ref.invalidate(aiConversationsControllerProvider),
        builder: (list) => Column(
          children: [
            for (final conversation in list)
              Material(
                color: conversation.id == _selectedId
                    ? c.accentSubtle
                    : Colors.transparent,
                child: ListTile(
                  title: Text(
                    conversation.title.trim().isEmpty
                        ? l10n.aiUntitledConversation
                        : conversation.title,
                    style: t.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: conversation.updatedAt == null
                      ? null
                      : Text(formatAppDateTime(conversation.updatedAt!, locale),
                          style: t.caption),
                  trailing: AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: () => _delete(conversation),
                  ),
                  onTap: () => setState(() => _selectedId = conversation.id),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _threadPanel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedId = _selectedId;
    if (selectedId == null) {
      return AppPanel(
        child: EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: l10n.aiSelectTitle,
          body: l10n.aiSelectBody,
          action: AppButton(
              label: l10n.aiNewConversation,
              icon: Icons.add_rounded,
              onPressed: _newConversation),
        ),
      );
    }
    return _AiThread(key: ValueKey(selectedId), conversationId: selectedId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navAi,
          subtitle: l10n.aiAssistantSubtitle,
          actions: [
            AppButton(
                label: l10n.p5NavDayPlan,
                icon: Icons.today_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/ai/day-plan')),
            AppButton(
                label: l10n.p5NavWeeklyNarrative,
                icon: Icons.rate_review_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/ai/weekly-review')),
            AppButton(
                label: l10n.p5NavApprovals,
                icon: Icons.fact_check_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go('/ai/approvals')),
            AppButton(
                label: l10n.aiNewConversation,
                icon: Icons.add_rounded,
                onPressed: _newConversation),
          ],
        ),
        const SizedBox(height: Space.lg),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 860) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                        width: 300,
                        child:
                            SingleChildScrollView(child: _listPanel(context))),
                    const SizedBox(width: Space.lg),
                    Expanded(
                        child: SingleChildScrollView(
                            child: _threadPanel(context))),
                  ],
                );
              }
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _listPanel(context),
                    const SizedBox(height: Space.lg),
                    _threadPanel(context),
                    const SizedBox(height: Space.xl),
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

class _AiThread extends ConsumerStatefulWidget {
  const _AiThread({super.key, required this.conversationId});
  final String conversationId;
  @override
  ConsumerState<_AiThread> createState() => _AiThreadState();
}

class _AiThreadState extends ConsumerState<_AiThread> {
  final _composer = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final error = await sendAiMessage(ref, widget.conversationId, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else {
      _composer.clear();
    }
  }

  Future<void> _decide(AiApproval approval, bool approve) async {
    final l10n = AppLocalizations.of(context);
    final (result, error) = await decideAiApproval(
      ref,
      conversationId: widget.conversationId,
      approvalId: approval.id,
      approve: approve,
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else if (result != null && result.resultSummary.isNotEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.p5ApprovalResult(result.resultSummary))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final messages = ref.watch(aiMessagesProvider(widget.conversationId));
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AsyncRegion<List<AiMessage>>(
            value: messages,
            loading: const SkeletonRows(rows: 4),
            isEmpty: (list) => list.isEmpty,
            empty: EmptyState(
                compact: true,
                icon: Icons.forum_outlined,
                title: l10n.aiNoMessages),
            onRetry: () =>
                ref.invalidate(aiMessagesProvider(widget.conversationId)),
            builder: (list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final message in list) ...[
                  Align(
                    alignment: message.isUser
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 560),
                      padding: const EdgeInsets.symmetric(
                          horizontal: Space.md, vertical: Space.sm),
                      decoration: BoxDecoration(
                        color:
                            message.isUser ? c.accentSubtle : c.surfaceSunken,
                        borderRadius: Radii.allMd,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            message.isUser ? l10n.aiYou : l10n.aiAssistantLabel,
                            style:
                                t.caption.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: Space.xxs),
                          SelectableText(message.content, style: t.body),
                          if (message.citations.isNotEmpty) ...[
                            const SizedBox(height: Space.sm),
                            CitationChips(
                              citations: message.citations,
                              label: l10n.p5ChatCitations,
                            ),
                          ],
                          if (message.createdAt != null) ...[
                            const SizedBox(height: Space.xxs),
                            Text(formatAppDateTime(message.createdAt!, locale),
                                style: t.caption),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                ],
              ],
            ),
          ),
          _ApprovalsSection(
            conversationId: widget.conversationId,
            onDecide: _decide,
          ),
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.aiMessageHint,
                  controller: _composer,
                  hint: l10n.aiMessageHint,
                  maxLines: 3,
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: Space.sm),
              AppButton(
                label: l10n.aiSend,
                icon: Icons.send_rounded,
                loading: _sending,
                onPressed: _sending ? null : _send,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pending approvals for this conversation, from `GET /ai/approvals/`.
class _ApprovalsSection extends ConsumerWidget {
  const _ApprovalsSection(
      {required this.conversationId, required this.onDecide});

  final String conversationId;
  final Future<void> Function(AiApproval approval, bool approve) onDecide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final approvals = ref.watch(aiApprovalsProvider(conversationId));
    return AsyncRegion<List<AiApproval>>(
      value: approvals,
      loading: const SizedBox.shrink(),
      isEmpty: (list) => list.isEmpty,
      empty: const SizedBox.shrink(),
      onRetry: () => ref.invalidate(aiApprovalsProvider(conversationId)),
      builder: (list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Space.md),
          for (final approval in list)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: AppNotice(
                message: [
                  l10n.aiApprovalPending,
                  if (approval.title.isNotEmpty) approval.title,
                  if (approval.detail.isNotEmpty) approval.detail,
                  approval.status,
                ].join(' · '),
                tone: BadgeTone.warning,
                action: approval.isPending
                    ? Wrap(
                        spacing: Space.xs,
                        children: [
                          AppButton(
                            label: l10n.aiApprove,
                            variant: AppButtonVariant.secondary,
                            onPressed: () => onDecide(approval, true),
                          ),
                          AppButton(
                            label: l10n.aiReject,
                            variant: AppButtonVariant.ghost,
                            onPressed: () => onDecide(approval, false),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
