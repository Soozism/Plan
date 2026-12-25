import 'dart:async';

import 'package:flutter_markdown/flutter_markdown.dart';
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
import '../../attachments/presentation/attachments_section.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/entity_picker.dart';
import '../../relations/presentation/related_panel.dart';
import '../../relations/presentation/relations_providers.dart';
import '../domain/note.dart';
import 'notes_controller.dart';

enum _NotesFilter { all, pinned, archived }

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key, this.initialNoteId});
  final String? initialNoteId;
  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  _NotesFilter _filter = _NotesFilter.all;
  ParaBucket? _para;
  String? _folderId;
  String? _areaId;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialNoteId;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  NotesQuery get _query => NotesQuery(
        search: _search.text,
        folderId: _folderId,
        pinned: _filter == _NotesFilter.pinned ? true : null,
        archived: _filter == _NotesFilter.archived,
        paraBucket: _para?.wire,
        areaId: _areaId,
      );

  void _apply() =>
      ref.read(notesControllerProvider.notifier).applyQuery(_query);

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _apply);
  }

  Future<void> _newNote([NoteTemplate template = NoteTemplate.blank]) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateLabel = formatAppDate(DateTime.now(), locale);
    final (note, error) = await createNote(
      ref,
      NoteDraft(
        title: template == NoteTemplate.blank
            ? l10n.notesUntitled
            : noteTemplateTitle(template, dateLabel: dateLabel),
        body: noteTemplateBody(template, dateLabel: dateLabel),
        folderId: _folderId,
        paraBucket: _para?.wire ??
            (template == NoteTemplate.weeklyReview
                ? ParaBucket.areas.wire
                : ParaBucket.inbox.wire),
        templateType: template == NoteTemplate.blank ? null : template.name,
      ),
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else if (note != null) {
      setState(() => _selectedId = note.id);
    }
  }

  Future<void> _newFolder() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notesNewFolder),
        content: AppTextField(
          label: l10n.notesFolderName,
          controller: controller,
          autofocus: true,
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: l10n.save,
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final error = await createNoteFolder(ref, name);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    }
  }

  Widget _folderChips(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = ref.watch(noteFoldersProvider);
    return AsyncRegion<List<NoteFolder>>(
      value: folders,
      loading: const SkeletonBlock(height: 28, width: 160),
      onRetry: () => ref.invalidate(noteFoldersProvider),
      builder: (list) => Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: Text(l10n.notesAllFolders),
            selected: _folderId == null,
            onSelected: (_) {
              setState(() => _folderId = null);
              _apply();
            },
          ),
          for (final f in list)
            ChoiceChip(
              label: Text(
                f.noteCount == null ? f.name : '${f.name} (${f.noteCount})',
              ),
              selected: _folderId == f.id,
              onSelected: (_) {
                setState(() => _folderId = f.id);
                _apply();
              },
            ),
          AppButton(
            label: l10n.notesNewFolder,
            icon: Icons.create_new_folder_outlined,
            variant: AppButtonVariant.ghost,
            onPressed: _newFolder,
          ),
        ],
      ),
    );
  }

  Widget _listPanel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final notes = ref.watch(notesControllerProvider);
    final searching = _search.text.trim().isNotEmpty ||
        _filter != _NotesFilter.all ||
        _folderId != null;
    return AppPanel(
      flush: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSearchField(
                  controller: _search,
                  hint: l10n.notesSearchHint,
                  onChanged: _onSearchChanged,
                ),
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.xs,
                  children: [
                    for (final (f, label) in [
                      (_NotesFilter.all, l10n.notesAll),
                      (_NotesFilter.pinned, l10n.notesPinned),
                      (_NotesFilter.archived, l10n.notesArchived),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _filter == f,
                        onSelected: (_) {
                          setState(() => _filter = f);
                          _apply();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.p2Para),
                      selected: _para == null,
                      onSelected: (_) {
                        setState(() => _para = null);
                        _apply();
                      },
                    ),
                    for (final bucket in ParaBucket.values)
                      ChoiceChip(
                        label: Text(paraLabel(l10n, bucket)),
                        selected: _para == bucket,
                        onSelected: (_) {
                          setState(() => _para = bucket);
                          _apply();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                _folderChips(context),
              ],
            ),
          ),
          Divider(height: 1, color: c.divider),
          AsyncRegion<NotesListState>(
            value: notes,
            loading: const Padding(
              padding: EdgeInsets.all(Space.lg),
              child: SkeletonRows(rows: 5),
            ),
            isEmpty: (s) => s.items.isEmpty,
            empty: EmptyState(
              compact: true,
              icon: Icons.sticky_note_2_outlined,
              title: searching ? l10n.notesNoMatchTitle : l10n.notesEmptyTitle,
              body: searching ? l10n.notesNoMatchBody : l10n.notesEmptyBody,
              action: searching
                  ? null
                  : AppButton(
                      label: l10n.notesNew,
                      icon: Icons.add_rounded,
                      onPressed: _newNote,
                    ),
            ),
            onRetry: () => ref.invalidate(notesControllerProvider),
            builder: (state) => Column(
              children: [
                for (final note in state.items.where(
                  (n) => _para == null || n.paraBucket == _para!.wire,
                ))
                  Material(
                    color: note.id == _selectedId
                        ? c.accentSubtle
                        : Colors.transparent,
                    child: ListTile(
                      title: Row(
                        children: [
                          if (note.isPinned) ...[
                            Icon(
                              Icons.push_pin_rounded,
                              size: 13,
                              color: c.accentText,
                            ),
                            const SizedBox(width: Space.xs),
                          ],
                          Expanded(
                            child: Text(
                              note.title.trim().isEmpty
                                  ? l10n.notesUntitled
                                  : note.title,
                              style: t.heading,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if (note.body.trim().isNotEmpty)
                                note.body.trim().split('\n').first,
                              if (note.updatedAt != null)
                                formatAppDate(note.updatedAt!, locale),
                            ].join(' · '),
                            style: t.caption,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (note.areaId != null || note.rollup != null) ...[
                            const SizedBox(height: Space.xs),
                            Wrap(
                              spacing: Space.xs,
                              runSpacing: Space.xs,
                              children: [
                                AreaChip(
                                  areaId: note.areaId,
                                  areaName: note.areaName,
                                  areaColor: note.areaColor,
                                ),
                                RollupChips(rollup: note.rollup),
                              ],
                            ),
                          ],
                        ],
                      ),
                      onTap: () => setState(() => _selectedId = note.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editorPanel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedId = _selectedId;
    if (selectedId == null) {
      return AppPanel(
        child: EmptyState(
          icon: Icons.edit_note_rounded,
          title: l10n.notesSelectTitle,
          body: l10n.notesSelectBody,
          action: AppButton(
            label: l10n.notesNew,
            icon: Icons.add_rounded,
            onPressed: _newNote,
          ),
        ),
      );
    }
    final fromList = ref
        .watch(notesControllerProvider)
        .value
        ?.items
        .where((n) => n.id == selectedId)
        .firstOrNull;
    if (fromList != null) {
      return _NoteEditor(
        key: ValueKey(fromList.id),
        note: fromList,
        onDeleted: () => setState(() => _selectedId = null),
      );
    }
    final detail = ref.watch(noteDetailProvider(selectedId));
    return AsyncRegion<Note>(
      value: detail,
      loading: const AppPanel(child: SkeletonRows(rows: 6)),
      onRetry: () => ref.invalidate(noteDetailProvider(selectedId)),
      builder: (note) => _NoteEditor(
        key: ValueKey(note.id),
        note: note,
        onDeleted: () => setState(() => _selectedId = null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navNotes,
          subtitle: l10n.notesSubtitle,
          actions: [
            PopupMenuButton<NoteTemplate>(
              tooltip: l10n.p2Template,
              color: context.colors.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: _newNote,
              itemBuilder: (ctx) => [
                for (final template in NoteTemplate.values)
                  PopupMenuItem(
                    value: template,
                    child: Text(templateLabel(l10n, template),
                        style: ctx.type.body),
                  ),
              ],
              child: Chip(
                avatar: const Icon(Icons.description_outlined, size: 15),
                label: Text(l10n.p2Template),
                              ),
            ),
            AppButton(
              label: l10n.notesNew,
              icon: Icons.add_rounded,
              onPressed: () => _newNote(),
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
        const SizedBox(height: Space.lg),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 860) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 340,
                      child: SingleChildScrollView(child: _listPanel(context)),
                    ),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: SingleChildScrollView(
                        child: _editorPanel(context),
                      ),
                    ),
                  ],
                );
              }
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _listPanel(context),
                    const SizedBox(height: Space.lg),
                    _editorPanel(context),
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

enum _SaveState { idle, saving, saved, failed }

class _NoteEditor extends ConsumerStatefulWidget {
  const _NoteEditor({super.key, required this.note, required this.onDeleted});
  final Note note;
  final VoidCallback onDeleted;
  @override
  ConsumerState<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends ConsumerState<_NoteEditor> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late bool _pinned;
  late bool _archived;
  late String? _folderId;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  late List<String> _tagIds;
  late ParaBucket _para;
  bool _preview = false;
  EntityRef? _linkTarget;
  Timer? _debounce;
  _SaveState _saveState = _SaveState.idle;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note.title);
    _body = TextEditingController(text: widget.note.body);
    _pinned = widget.note.isPinned;
    _archived = widget.note.isArchived;
    _folderId = widget.note.folderId;
    _areaId = widget.note.areaId;
    _areaName = widget.note.areaName;
    _areaColor = widget.note.areaColor;
    _tagIds = List.of(widget.note.tagIds);
    _para = ParaBucket.fromWire(widget.note.paraBucket);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    setState(() => _saveState = _SaveState.idle);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _save);
  }

  Future<void> _save() async {
    if (!mounted) return;
    setState(() => _saveState = _SaveState.saving);
    final error = await patchNote(ref, widget.note.id, {
      'title': _title.text.trim(),
      'content': _body.text,
      'folder_id': _folderId,
      'area_id': _areaId,
      'tag_ids': _tagIds,
      'para_bucket': _para.wire,
    });
    if (!mounted) return;
    final target = _linkTarget;
    if (error == null && target != null) {
      final linkRes = await ref.read(relationsRepositoryProvider).createLink(
            sourceType: EntityTypes.note,
            sourceId: widget.note.id,
            targetType: target.type,
            targetId: target.id,
            relationType: RelationType.related,
          );
      if (!mounted) return;
      if (linkRes.errorOrNull != null) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(localizedErrorMessage(l10n, linkRes.errorOrNull!)),
          ),
        );
      } else {
        ref.invalidate(linksProvider((EntityTypes.note, widget.note.id)));
        setState(() => _linkTarget = null);
      }
    }
    setState(
      () => _saveState = error == null ? _SaveState.saved : _SaveState.failed,
    );
  }

  Future<void> _togglePin() async {
    final next = !_pinned;
    final error = await runNoteAction(
      ref,
      widget.note.id,
      next ? 'pin' : 'unpin',
    );
    if (!mounted) return;
    if (error == null) setState(() => _pinned = next);
  }

  Future<void> _toggleArchive() async {
    final next = !_archived;
    final error = await runNoteAction(
      ref,
      widget.note.id,
      next ? 'archive' : 'unarchive',
    );
    if (!mounted) return;
    if (error == null) setState(() => _archived = next);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notesDeleteTitle),
        content: Text(
          _title.text.trim().isEmpty ? l10n.notesUntitled : _title.text.trim(),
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
    final error = await deleteNote(ref, widget.note.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
    } else {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(l10n.notesDeleted)));
      widget.onDeleted();
    }
  }

  Future<void> _showVersions() async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.notesVersions),
        content: SizedBox(
          width: 420,
          child: Consumer(
            builder: (context, ref, _) {
              final versions = ref.watch(noteVersionsProvider(widget.note.id));
              final locale = Localizations.localeOf(context).toLanguageTag();
              return AsyncRegion<List<NoteVersion>>(
                value: versions,
                loading: const SkeletonRows(rows: 3),
                isEmpty: (v) => v.isEmpty,
                empty: EmptyState(
                  compact: true,
                  title: l10n.notesVersionsEmpty,
                ),
                onRetry: () =>
                    ref.invalidate(noteVersionsProvider(widget.note.id)),
                builder: (list) => SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final v in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            v.title.trim().isEmpty
                                ? l10n.notesVersionLabel(v.version)
                                : '${l10n.notesVersionLabel(v.version)} · ${v.title}',
                          ),
                          subtitle: Text(
                            [
                              if (v.createdAt != null)
                                formatAppDateTime(v.createdAt!, locale),
                              if (v.body.trim().isNotEmpty)
                                v.body.trim().split('\n').first,
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            _title.text = v.title;
                            _body.text = v.body;
                            Navigator.of(ctx).pop();
                            _scheduleSave();
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          AppButton(
            label: l10n.close,
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final folders =
        ref.watch(noteFoldersProvider).value ?? const <NoteFolder>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                        switch (_saveState) {
                          _SaveState.saving => l10n.notesSaving,
                          _SaveState.saved => l10n.notesSaved,
                          _SaveState.failed => l10n.notesSaveFailed,
                          _SaveState.idle => widget.note.updatedAt == null
                              ? ''
                              : formatAppDateTime(
                                  widget.note.updatedAt!, locale),
                        },
                        style: t.caption),
                  ),
                  NoteConvertMenu(note: widget.note),
                  AppIconButton(
                    icon: _pinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    tooltip: _pinned ? l10n.notesUnpin : l10n.notesPin,
                    selected: _pinned,
                    onPressed: _togglePin,
                  ),
                  AppIconButton(
                    icon: _archived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    tooltip:
                        _archived ? l10n.notesUnarchive : l10n.notesArchive,
                    onPressed: _toggleArchive,
                  ),
                  AppIconButton(
                    icon: Icons.history_rounded,
                    tooltip: l10n.notesVersions,
                    onPressed: _showVersions,
                  ),
                  AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: _delete,
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              AppTextField(
                label: l10n.notesTitleLabel,
                controller: _title,
                onChanged: (_) => _scheduleSave(),
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  Text(l10n.p2Para, style: t.label),
                  const SizedBox(width: Space.sm),
                  DropdownButton<ParaBucket>(
                    value: _para,
                    items: [
                      for (final bucket in ParaBucket.values)
                        DropdownMenuItem(
                          value: bucket,
                          child: Text(paraLabel(l10n, bucket)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _para = value);
                      _scheduleSave();
                    },
                  ),
                  const Spacer(),
                  ChoiceChip(
                    label: Text(l10n.p2MarkdownEdit),
                    selected: !_preview,
                    onSelected: (_) => setState(() => _preview = false),
                                      ),
                  const SizedBox(width: Space.xs),
                  ChoiceChip(
                    label: Text(l10n.p2MarkdownPreview),
                    selected: _preview,
                    onSelected: (_) => setState(() => _preview = true),
                                      ),
                ],
              ),
              const SizedBox(height: Space.md),
              if (_preview)
                Container(
                  constraints: const BoxConstraints(minHeight: 240),
                  padding: const EdgeInsets.all(Space.md),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceSunken,
                    borderRadius: Radii.allMd,
                    border: Border.all(color: context.colors.border),
                  ),
                  child: MarkdownBody(
                    data: _body.text.isEmpty ? '—' : _body.text,
                    selectable: true,
                  ),
                )
              else
                AppTextField(
                  label: l10n.notesBodyLabel,
                  controller: _body,
                  hint: l10n.notesBodyHint,
                  maxLines: 12,
                  onChanged: (_) => _scheduleSave(),
                ),
              const SizedBox(height: Space.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: MentionInsertButton(
                  controller: _body,
                  onPicked: (_) => _scheduleSave(),
                ),
              ),
              const SizedBox(height: Space.md),
              EntityRefField(
                label: l10n.notesLinkEntity,
                types: EntityTypes.pickerTypes,
                value: _linkTarget,
                excludeKey: '${EntityTypes.note}:${widget.note.id}',
                onChanged: (value) => setState(() => _linkTarget = value),
              ),
              const SizedBox(height: Space.md),
              AreaSelectorField(
                areaId: _areaId,
                areaName: _areaName,
                areaColor: _areaColor,
                onChanged: (area) {
                  setState(() {
                    _areaId = area?.id;
                    _areaName = area?.name;
                    _areaColor = area?.color;
                  });
                  _scheduleSave();
                },
              ),
              const SizedBox(height: Space.md),
              TagSelectorField(
                tagIds: _tagIds,
                onChanged: (ids) {
                  setState(() => _tagIds = ids);
                  _scheduleSave();
                },
              ),
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.notesAllFolders, style: t.label),
                  DropdownButton<String?>(
                    value: folders.any((f) => f.id == _folderId)
                        ? _folderId
                        : null,
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(l10n.notesAll),
                      ),
                      for (final f in folders)
                        DropdownMenuItem<String?>(
                          value: f.id,
                          child: Text(f.name),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() => _folderId = value);
                      _scheduleSave();
                    },
                  ),
                  AppButton(
                    label: l10n.save,
                    icon: Icons.save_outlined,
                    variant: AppButtonVariant.secondary,
                    loading: _saveState == _SaveState.saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        AttachmentsSection(entityType: 'note', entityId: widget.note.id),
        const SizedBox(height: Space.lg),
        RelationsSection(
          entityType: EntityTypes.note,
          entityId: widget.note.id,
          showAttachments: false,
        ),
      ],
    );
  }
}
