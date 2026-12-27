import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/clipboard.dart';
import '../../../core/utils/jalali.dart';
import '../data/phase6_repository.dart';
import '../domain/phase6.dart';

/// How an export file is saved; injectable so widget tests capture the
/// bytes instead of opening a platform save dialog.
typedef ExportSaver = Future<void> Function(
    String fileName, List<int> bytes, String mimeType);

final exportSaverProvider = Provider<ExportSaver>(
  (ref) => (fileName, bytes, mimeType) async {
    await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
      mimeType: mimeType,
    );
  },
);

// ---------------------------------------------------------------------------
// 68 · Export page
// ---------------------------------------------------------------------------

class ExportPage extends ConsumerStatefulWidget {
  const ExportPage({super.key});

  @override
  ConsumerState<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends ConsumerState<ExportPage> {
  ExportFormat? _busy;
  String? _message;
  String? _error;
  bool _clientAssembled = false;

  Future<void> _download(ExportFormat format) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = format;
      _message = null;
      _error = null;
      _clientAssembled = false;
    });
    final res = await ref.read(phase6RepositoryProvider).exportData(format);
    if (!mounted) return;
    if (res.errorOrNull != null) {
      setState(() {
        _busy = null;
        _error = localizedErrorMessage(l10n, res.errorOrNull!);
      });
      return;
    }
    final export = res.dataOrNull!;
    await ref.read(exportSaverProvider)(
        export.fileName, export.bytes, format.mimeType);
    if (!mounted) return;
    setState(() {
      _busy = null;
      _message = l10n.p6ExportDone('${export.size}');
      _clientAssembled = export.clientAssembled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.p6ExportTitle, subtitle: l10n.p6ExportSub),
          const SizedBox(height: Space.lg),
          if (_error != null) ...[
            AppNotice(message: _error!, tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          if (_message != null) ...[
            AppNotice(message: _message!, tone: BadgeTone.success),
            const SizedBox(height: Space.md),
          ],
          if (_clientAssembled) ...[
            AppNotice(
                message: l10n.p6ExportClientAssembled, tone: BadgeTone.info),
            const SizedBox(height: Space.md),
          ],
          AppPanel(
            title: l10n.p6ExportTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.p6ExportModules, style: t.bodySecondary),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.sm,
                  children: [
                    AppButton(
                      label: l10n.p6ExportJson,
                      icon: Icons.download_rounded,
                      loading: _busy == ExportFormat.json,
                      onPressed: _busy == null
                          ? () => _download(ExportFormat.json)
                          : null,
                    ),
                    AppButton(
                      label: l10n.p6ExportCsv,
                      icon: Icons.table_view_outlined,
                      variant: AppButtonVariant.secondary,
                      loading: _busy == ExportFormat.csv,
                      onPressed: _busy == null
                          ? () => _download(ExportFormat.csv)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          const HardeningPanel(),
          const SizedBox(height: Space.xl),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 68 · Board share panel (create / copy / revoke)
// ---------------------------------------------------------------------------

class ShareBoardPanel extends ConsumerStatefulWidget {
  const ShareBoardPanel({super.key, required this.boardId});

  final String boardId;

  @override
  ConsumerState<ShareBoardPanel> createState() => _ShareBoardPanelState();
}

class _ShareBoardPanelState extends ConsumerState<ShareBoardPanel> {
  bool _busy = false;
  String? _message;

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final res = await ref
        .read(phase6RepositoryProvider)
        .createBoardShare(widget.boardId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, res.errorOrNull!))),
      );
    } else {
      ref.invalidate(boardSharesProvider(widget.boardId));
    }
  }

  Future<void> _copy(BoardShareLink share) async {
    final l10n = AppLocalizations.of(context);
    await copyText(share.copyableUrl);
    if (!mounted) return;
    setState(() => _message = l10n.p6ShareCopied);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(l10n.p6ShareCopied)),
    );
  }

  Future<void> _revoke(BoardShareLink share) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final res = await ref
        .read(phase6RepositoryProvider)
        .revokeBoardShare(widget.boardId, share);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.errorOrNull == null) _message = l10n.p6ShareRevoked;
    });
    if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, res.errorOrNull!))),
      );
    } else {
      ref.invalidate(boardSharesProvider(widget.boardId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final shares = ref.watch(boardSharesProvider(widget.boardId));
    return AppPanel(
      title: l10n.p6ShareTitle,
      actions: [
        AppButton(
          label: l10n.p6ShareCreate,
          icon: Icons.link_rounded,
          variant: AppButtonVariant.secondary,
          loading: _busy,
          onPressed: _busy ? null : _create,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.p6ShareSub, style: t.bodySecondary),
          if (_message != null) ...[
            const SizedBox(height: Space.sm),
            AppNotice(message: _message!, tone: BadgeTone.success),
          ],
          const SizedBox(height: Space.md),
          AsyncRegion<List<BoardShareLink>>(
            value: shares,
            loading: const SkeletonRows(rows: 2),
            isEmpty: (list) => list.where((s) => s.isActive).isEmpty,
            empty: Text(l10n.p6ShareEmpty, style: t.bodySecondary),
            onRetry: () => ref.invalidate(boardSharesProvider(widget.boardId)),
            builder: (list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final share in list.where((s) => s.isActive)) ...[
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppBadge(
                          label: l10n.p6ShareActive,
                          tone: BadgeTone.success,
                          dot: true),
                      SelectableText(share.copyableUrl, style: t.body),
                      if (share.createdAt != null)
                        Text(formatAppDateTime(share.createdAt!, locale),
                            style: t.caption),
                    ],
                  ),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    children: [
                      AppButton(
                        label: l10n.p6ShareCopy,
                        icon: Icons.copy_rounded,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _copy(share),
                      ),
                      AppButton(
                        label: l10n.p6ShareRevoke,
                        icon: Icons.link_off_rounded,
                        variant: AppButtonVariant.ghost,
                        onPressed: _busy ? null : () => _revoke(share),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Share entry point for the canvas board header.
class ShareBoardButton extends StatelessWidget {
  const ShareBoardButton({super.key, required this.boardId});

  final String boardId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppButton(
      label: l10n.p6ShareTitle,
      icon: Icons.share_outlined,
      variant: AppButtonVariant.secondary,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: ShareBoardPanel(boardId: boardId),
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 68 · Read-only shared board view (public route)
// ---------------------------------------------------------------------------

class SharedBoardPage extends ConsumerWidget {
  const SharedBoardPage({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final shared = ref.watch(sharedBoardProvider(token));
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: l10n.p6SharedBoardTitle,
                actions: [
                  AppBadge(
                    label: l10n.p6ReadOnly,
                    tone: BadgeTone.info,
                    icon: Icons.lock_outline_rounded,
                  ),
                ],
              ),
              const SizedBox(height: Space.lg),
              AsyncRegion<SharedBoard>(
                value: shared,
                loading: const SkeletonRows(rows: 4),
                isEmpty: (s) => s.board.cards.isEmpty,
                empty: AppPanel(
                  child: EmptyState(
                    icon: Icons.dashboard_customize_outlined,
                    title: l10n.p6SharedBoardTitle,
                    body: l10n.p6SharedEmpty,
                  ),
                ),
                onRetry: () => ref.invalidate(sharedBoardProvider(token)),
                builder: (s) {
                  final board = s.board;
                  String titleOf(String cardId) =>
                      board.cardById(cardId)?.title ?? cardId;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(board.title, style: t.pageTitle),
                      if (s.sharedBy.isNotEmpty) ...[
                        const SizedBox(height: Space.xs),
                        Text(s.sharedBy, style: t.bodySecondary),
                      ],
                      const SizedBox(height: Space.lg),
                      Wrap(
                        spacing: Space.md,
                        runSpacing: Space.md,
                        children: [
                          for (final card in board.cards)
                            SizedBox(
                              width: 260,
                              child: AppPanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(card.title, style: t.heading),
                                    if (card.subtitle.isNotEmpty) ...[
                                      const SizedBox(height: Space.xs),
                                      Text(card.subtitle,
                                          style: t.bodySecondary),
                                    ],
                                    const SizedBox(height: Space.sm),
                                    Wrap(
                                      spacing: Space.xs,
                                      children: [
                                        AppBadge(label: card.entityType),
                                        if (card.status.isNotEmpty)
                                          AppBadge(label: card.status),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (board.edges.isNotEmpty) ...[
                        const SizedBox(height: Space.lg),
                        AppPanel(
                          title: l10n.p6SharedEdges,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final edge in board.edges)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: Space.xs),
                                  child: Text(
                                    '${titleOf(edge.fromCardId)} —${edge.label}→ ${titleOf(edge.toCardId)}',
                                    style: t.body,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 69 · Backup / security hardening info (settings + export page)
// ---------------------------------------------------------------------------

class HardeningPanel extends ConsumerWidget {
  const HardeningPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final backup = ref.watch(backupStatusProvider);
    final security = ref.watch(securityStatusProvider);
    String boolLabel(bool? v) => v == null
        ? l10n.p6SecurityUnknown
        : (v ? l10n.p4RuleEnabled : l10n.p4RuleDisabled);
    return AppPanel(
      title: l10n.p6BackupTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.p6BackupSub, style: t.bodySecondary),
          const SizedBox(height: Space.md),
          AsyncRegion<BackupStatus>(
            value: backup,
            loading: const SkeletonRows(rows: 2),
            onRetry: () => ref.invalidate(backupStatusProvider),
            builder: (b) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!b.reported)
                  AppNotice(
                      message: l10n.p6BackupPending, tone: BadgeTone.warning)
                else ...[
                  if (b.status.isNotEmpty)
                    Text(l10n.p6BackupStatus(b.status), style: t.body),
                  Text(
                    b.lastBackupAt == null
                        ? l10n.p6BackupNever
                        : l10n.p6BackupLast(
                            formatAppDateTime(b.lastBackupAt!, locale)),
                    style: t.bodySecondary,
                  ),
                  if (b.location.isNotEmpty)
                    Text(b.location, style: t.bodySecondary),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          AsyncRegion<SecurityStatus>(
            value: security,
            loading: const SkeletonRows(rows: 2),
            onRetry: () => ref.invalidate(securityStatusProvider),
            builder: (s) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.activeSessions != null)
                  Text(l10n.p6SecuritySessions('${s.activeSessions}'),
                      style: t.body),
                Text(
                  l10n.p6SecurityRefreshCookie(
                      boolLabel(s.refreshCookieHttpOnly)),
                  style: t.bodySecondary,
                ),
                Text(
                  l10n.p6SecurityTwoFactor(boolLabel(s.twoFactorEnabled)),
                  style: t.bodySecondary,
                ),
                if (s.passwordPolicy.isNotEmpty)
                  Text(s.passwordPolicy, style: t.bodySecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
