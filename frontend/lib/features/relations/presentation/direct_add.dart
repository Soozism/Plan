import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_controller.dart';
import '../domain/relations.dart';
import 'entity_picker.dart';
import 'relations_providers.dart';

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

/// Direct-add note dialog: creates a note already attached to an
/// area and/or a project/goal/person, without leaving the current
/// page. Also creates a typed link to the parent entity when given.
Future<void> showDirectAddNote(
  BuildContext context,
  WidgetRef ref, {
  String? areaId,
  String? projectId,
  String? goalId,
  String? contactId,
  String? parentType,
  String? parentId,
}) async {
  final l10n = AppLocalizations.of(context);
  final title = TextEditingController();
  final body = TextEditingController();
  var saving = false;
  String? error;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        Future<void> save() async {
          if (saving) return;
          final messenger = ScaffoldMessenger.maybeOf(context);
          setState(() {
            saving = true;
            error = null;
          });
          final (note, err) = await createNote(
            ref,
            NoteDraft(
              title: title.text.trim().isEmpty
                  ? l10n.notesUntitled
                  : title.text.trim(),
              body: body.text,
              areaId: areaId,
              projectId: projectId,
              goalId: goalId,
              contactId: contactId,
            ),
          );
          if (!ctx.mounted) return;
          if (err != null || note == null) {
            setState(() {
              saving = false;
              error = err == null
                  ? l10n.notesCreated
                  : localizedErrorMessage(l10n, err);
            });
            return;
          }
          if (parentType != null && parentId != null) {
            await ref.read(relationsRepositoryProvider).createLink(
                  sourceType: EntityTypes.note,
                  sourceId: note.id,
                  targetType: parentType,
                  targetId: parentId,
                  relationType: RelationType.related,
                );
            ref.invalidate(linksProvider((parentType, parentId)));
          }
          if (projectId != null) {
            ref.invalidate(projectOverviewProvider(projectId));
          }
          if (areaId != null) {
            ref.invalidate(areaAggregateProvider(areaId));
            ref.invalidate(areasProvider);
          }
          if (!ctx.mounted) return;
          Navigator.of(ctx).pop();
          messenger?.showSnackBar(SnackBar(content: Text(l10n.hubNoteCreated)));
        }

        return AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.hubCreateNote, style: ctx.type.sectionTitle),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null) ...[
                  AppNotice(message: error!, tone: BadgeTone.error),
                  const SizedBox(height: Space.md),
                ],
                AppTextField(
                  label: l10n.notesTitleLabel,
                  hint: l10n.hubNoteTitleHint,
                  controller: title,
                  autofocus: true,
                ),
                const SizedBox(height: Space.md),
                AppTextField(
                  label: l10n.notesBodyLabel,
                  controller: body,
                  maxLines: 5,
                ),
              ],
            ),
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
            ),
            AppButton(
              label: l10n.hubCreateNote,
              loading: saving,
              onPressed: saving ? null : save,
            ),
          ],
        );
      },
    ),
  );
  Future<void>.delayed(const Duration(milliseconds: 400), () {
    title.dispose();
    body.dispose();
  });
}

/// Link an existing entity (goal/person/…) to the current entity via
/// the picker, staying on the current page.
Future<void> linkExistingEntity(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required List<String> types,
  required String sourceType,
  required String sourceId,
  RelationType relationType = RelationType.related,
  String? projectIdToRefresh,
  String? areaIdToRefresh,
}) async {
  final l10n = AppLocalizations.of(context);
  final picked = await showEntityPickerDialog(
    context,
    title: title,
    types: types,
    excludeKey: '$sourceType:$sourceId',
  );
  if (picked == null || picked.isEmpty || !context.mounted) return;
  final target = picked.first;
  final res = await ref.read(relationsRepositoryProvider).createLink(
        sourceType: sourceType,
        sourceId: sourceId,
        targetType: target.type,
        targetId: target.id,
        relationType: relationType,
      );
  if (!context.mounted) return;
  if (res.errorOrNull != null) {
    _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
    return;
  }
  ref.invalidate(linksProvider((sourceType, sourceId)));
  if (projectIdToRefresh != null) {
    ref.invalidate(projectOverviewProvider(projectIdToRefresh));
  }
  if (areaIdToRefresh != null) {
    ref.invalidate(areaAggregateProvider(areaIdToRefresh));
  }
  _snack(context, l10n.hubLinkCreated);
}
