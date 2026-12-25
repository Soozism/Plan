import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/jalali.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/attachments_repository.dart';
import '../domain/attachment.dart';

typedef AttachmentTarget = ({String entityType, String entityId});

final attachmentsProvider = FutureProvider.autoDispose
    .family<List<Attachment>, AttachmentTarget>((ref, target) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(attachmentsRepositoryProvider).listFor(
        entityType: target.entityType,
        entityId: target.entityId,
      );
  return switch (res) {
    ApiSuccess(:final data) => data,
    ApiFailure(:final error) => throw error,
  };
});

/// Minimal attachments section, embedded in the note editor
/// (`entityType: 'note'`). Upload picks a real file and posts multipart.
class AttachmentsSection extends ConsumerStatefulWidget {
  const AttachmentsSection({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final String entityType;
  final String entityId;

  @override
  ConsumerState<AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends ConsumerState<AttachmentsSection> {
  bool _uploading = false;

  AttachmentTarget get _target =>
      (entityType: widget.entityType, entityId: widget.entityId);

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    final picked = await FilePicker.pickFile();
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      final res = await ref.read(attachmentsRepositoryProvider).upload(
            entityType: widget.entityType,
            entityId: widget.entityId,
            bytes: bytes,
            fileName: picked.name,
          );
      if (!mounted) return;
      if (res.errorOrNull != null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
              content: Text(localizedErrorMessage(l10n, res.errorOrNull!))),
        );
      } else {
        ref.invalidate(attachmentsProvider(_target));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete(Attachment a) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.attachmentsDeleteTitle),
        content: Text(a.fileName),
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
    final res = await ref.read(attachmentsRepositoryProvider).delete(a.id);
    if (!mounted) return;
    if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, res.errorOrNull!))),
      );
    } else {
      ref.invalidate(attachmentsProvider(_target));
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.attachmentsDeleted)),
      );
    }
  }

  Future<void> _download(Attachment a) async {
    final l10n = AppLocalizations.of(context);
    final res = await ref.read(attachmentsRepositoryProvider).download(a.id);
    if (!mounted) return;
    if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, res.errorOrNull!))),
      );
      return;
    }
    await FilePicker.saveFile(
      fileName: a.fileName.isEmpty ? 'attachment-${a.id}' : a.fileName,
      bytes: Uint8List.fromList(res.dataOrNull ?? const []),
      mimeType: a.contentType ?? 'application/octet-stream',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final attachments = ref.watch(attachmentsProvider(_target));
    return AppPanel(
      title: l10n.attachmentsTitle,
      actions: [
        AppButton(
          label: l10n.attachmentsAdd,
          icon: Icons.attach_file_rounded,
          variant: AppButtonVariant.secondary,
          loading: _uploading,
          onPressed: _uploading ? null : _add,
        ),
      ],
      child: AsyncRegion<List<Attachment>>(
        value: attachments,
        loading: const SkeletonRows(rows: 2),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyState(
            compact: true,
            icon: Icons.attach_file_rounded,
            title: l10n.attachmentsEmpty),
        onRetry: () => ref.invalidate(attachmentsProvider(_target)),
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final a in list)
              Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.insert_drive_file_outlined, size: 18),
                  title: Text(a.fileName.isEmpty ? a.id : a.fileName,
                      style: t.body),
                  subtitle: Text(
                    [
                      if (a.sizeBytes != null) '${a.sizeBytes} B',
                      if (a.createdAt != null)
                        formatAppDate(a.createdAt!, locale),
                    ].join(' · '),
                    style: t.caption,
                  ),
                  trailing: AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: () => _delete(a),
                  ),
                  onTap: () => _download(a),
                ),
              ),
            const SizedBox(height: Space.xs),
          ],
        ),
      ),
    );
  }
}
