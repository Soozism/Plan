import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../projects/data/projects_repository.dart';
import '../domain/relations.dart';
import 'relations_labels.dart';
import 'relations_providers.dart';

/// Reusable entity picker: debounced search over
/// `GET /relations/entities/`, type filter chips, single or multi
/// selection. Used by every relation selector in forms and by the
/// add-link dialog.
class EntityPicker extends ConsumerStatefulWidget {
  const EntityPicker({
    super.key,
    this.types = EntityTypes.pickerTypes,
    this.multi = false,
    this.initialSelected = const [],
    required this.onChanged,
    this.excludeKey,
    this.autofocus = true,
  });

  final List<String> types;
  final bool multi;
  final List<EntityRef> initialSelected;
  final ValueChanged<List<EntityRef>> onChanged;

  /// `type:id` that must not be offered (the entity being edited).
  final String? excludeKey;
  final bool autofocus;

  @override
  ConsumerState<EntityPicker> createState() => _EntityPickerState();
}

class _EntityPickerState extends ConsumerState<EntityPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _typeFilter;
  late List<EntityRef> _selected;
  List<EntityRef>? _results;
  AppError? _error;
  bool _loading = true;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _selected = List.of(widget.initialSelected);
    _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    final types = _typeFilter == null ? widget.types : [_typeFilter!];
    final res = await ref
        .read(relationsRepositoryProvider)
        .searchEntities(query: _query, types: types);
    if (!mounted || seq != _requestSeq) return;
    setState(() {
      _loading = false;
      _results = res.dataOrNull
          ?.where((e) => e.key != widget.excludeKey)
          .toList(growable: false);
      _error = res.errorOrNull;
    });
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _query = value;
      _fetch();
    });
  }

  void _toggle(EntityRef ref_) {
    setState(() {
      if (widget.multi) {
        if (_selected.any((e) => e.key == ref_.key)) {
          _selected.removeWhere((e) => e.key == ref_.key);
        } else {
          _selected.add(ref_);
        }
      } else {
        _selected = [ref_];
      }
    });
    widget.onChanged(List.unmodifiable(_selected));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          controller: _search,
          hint: l10n.relationsSearchHint,
          autofocus: widget.autofocus,
          onChanged: _onQuery,
        ),
        if (widget.types.length > 1) ...[
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              _FilterChip(
                label: l10n.pickerAllTypes,
                selected: _typeFilter == null,
                onTap: () {
                  setState(() => _typeFilter = null);
                  _fetch();
                },
              ),
              for (final type in widget.types)
                _FilterChip(
                  label: entityTypeLabel(l10n, type),
                  selected: _typeFilter == type,
                  onTap: () {
                    setState(() => _typeFilter = type);
                    _fetch();
                  },
                ),
            ],
          ),
        ],
        if (_selected.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final sel in _selected)
                InputChip(
                  avatar: Icon(entityTypeIcon(sel.type), size: 14),
                  label: Text(
                    sel.title.isEmpty
                        ? entityTypeLabel(l10n, sel.type)
                        : sel.title,
                  ),
                  onDeleted: () => _toggle(sel),
                  backgroundColor: c.accentSubtle,
                  side: BorderSide(color: c.border),
                ),
            ],
          ),
        ],
        const SizedBox(height: Space.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320, minHeight: 80),
          child: _buildResults(context, l10n),
        ),
        if (widget.multi && _selected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              l10n.pickerSelectedCount(_selected.length),
              style: t.caption,
            ),
          ),
      ],
    );
  }

  Widget _buildResults(BuildContext context, AppLocalizations l10n) {
    final c = context.colors;
    final t = context.type;
    if (_loading) return const SkeletonRows(rows: 4);
    if (_error != null) {
      return AppNotice(
        message: localizedErrorMessage(l10n, _error!),
        tone: BadgeTone.error,
        action: AppButton(
          label: l10n.retry,
          variant: AppButtonVariant.link,
          onPressed: _fetch,
        ),
      );
    }
    final results = _results ?? const <EntityRef>[];
    if (results.isEmpty) {
      return EmptyState(
        compact: true,
        icon: Icons.search_off_rounded,
        title: l10n.relationsNoResults,
        body: '',
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: results.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: c.divider),
      itemBuilder: (context, i) {
        final item = results[i];
        final selected = _selected.any((e) => e.key == item.key);
        return Material(
          type: MaterialType.transparency,
          child: ListTile(
            dense: true,
            leading: Icon(
              entityTypeIcon(item.type),
              size: 18,
              color: c.textSecondary,
            ),
            title: Text(
              item.title.isEmpty
                  ? entityTypeLabel(l10n, item.type)
                  : item.title,
              style: t.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [
                entityTypeLabel(l10n, item.type),
                if (item.subtitle != null && item.subtitle!.isNotEmpty)
                  item.subtitle!,
              ].join(' · '),
              style: t.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: selected
                ? Icon(Icons.check_circle_rounded, size: 18, color: c.accent)
                : null,
            selected: selected,
            onTap: () => _toggle(item),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
    return Material(
      color: selected ? c.accentSubtle : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allFull,
        side: BorderSide(color: selected ? c.accent : c.borderStrong),
      ),
      child: InkWell(
        borderRadius: Radii.allFull,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: context.type.label.copyWith(
              color: selected ? c.accentText : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Picker as a dialog. Returns the selection, or null when cancelled.
Future<List<EntityRef>?> showEntityPickerDialog(
  BuildContext context, {
  required String title,
  List<String> types = EntityTypes.pickerTypes,
  bool multi = false,
  List<EntityRef> initialSelected = const [],
  String? excludeKey,
}) {
  var selection = List<EntityRef>.of(initialSelected);
  return showDialog<List<EntityRef>>(
    context: context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(title, style: ctx.type.sectionTitle),
        content: SizedBox(
          width: 520,
          child: EntityPicker(
            types: types,
            multi: multi,
            initialSelected: initialSelected,
            excludeKey: excludeKey,
            onChanged: (value) {
              selection = value;
              if (!multi && value.isNotEmpty) {
                Navigator.of(ctx).pop(value);
              }
            },
          ),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(null),
          ),
          if (multi)
            AppButton(
              label: l10n.save,
              onPressed: () => Navigator.of(ctx).pop(selection),
            ),
        ],
      );
    },
  );
}

/// Labelled single-entity selector field for forms.
class EntityRefField extends StatelessWidget {
  const EntityRefField({
    super.key,
    required this.label,
    required this.types,
    required this.value,
    required this.onChanged,
    this.excludeKey,
    this.enabled = true,
  });

  final String label;
  final List<String> types;

  /// Selected ref; title may be empty when only the id is known.
  final EntityRef? value;
  final ValueChanged<EntityRef?> onChanged;
  final String? excludeKey;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final v = value;
    final display = v == null
        ? l10n.pickerSelect
        : (v.title.isEmpty ? entityTypeLabel(l10n, v.type) : v.title);
    return _SelectorShell(
      label: label,
      display: display,
      icon: v == null ? Icons.add_link_rounded : entityTypeIcon(v.type),
      muted: v == null,
      enabled: enabled,
      onClear: v == null ? null : () => onChanged(null),
      onTap: () async {
        final picked = await showEntityPickerDialog(
          context,
          title: label,
          types: types,
          initialSelected: v == null ? const [] : [v],
          excludeKey: excludeKey,
        );
        if (picked != null && picked.isNotEmpty) onChanged(picked.first);
      },
    );
  }
}

/// Labelled multi-entity selector field for forms.
class EntityMultiRefField extends StatelessWidget {
  const EntityMultiRefField({
    super.key,
    required this.label,
    required this.types,
    required this.values,
    required this.onChanged,
    this.excludeKey,
  });

  final String label;
  final List<String> types;
  final List<EntityRef> values;
  final ValueChanged<List<EntityRef>> onChanged;
  final String? excludeKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final display = values.isEmpty
        ? l10n.pickerSelect
        : values
            .map(
              (v) => v.title.isEmpty ? entityTypeLabel(l10n, v.type) : v.title,
            )
            .join('، ');
    return _SelectorShell(
      label: label,
      display: display,
      icon: Icons.group_outlined,
      muted: values.isEmpty,
      onClear: values.isEmpty ? null : () => onChanged(const []),
      onTap: () async {
        final picked = await showEntityPickerDialog(
          context,
          title: label,
          types: types,
          multi: true,
          initialSelected: values,
          excludeKey: excludeKey,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

class _SelectorShell extends StatelessWidget {
  const _SelectorShell({
    required this.label,
    required this.display,
    required this.icon,
    required this.onTap,
    this.muted = false,
    this.enabled = true,
    this.onClear,
    this.leading,
  });

  final String label;
  final String display;
  final IconData icon;
  final VoidCallback onTap;
  final bool muted;
  final bool enabled;
  final VoidCallback? onClear;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.allSm,
            side: BorderSide(color: c.borderStrong),
          ),
          child: InkWell(
            borderRadius: Radii.allSm,
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Space.controlHeight),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 4, 6),
                child: Row(
                  children: [
                    leading ?? Icon(icon, size: 15, color: c.textTertiary),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        display,
                        style: t.body.copyWith(
                          color: muted ? c.textTertiary : c.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onClear != null)
                      IconButton(
                        tooltip: AppLocalizations.of(context).pickerClear,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: c.textTertiary,
                        ),
                                                onPressed: enabled ? onClear : null,
                      )
                    else
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 18,
                        color: c.textTertiary,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Area selector backed by `GET /core/areas/`.
class AreaSelectorField extends ConsumerWidget {
  const AreaSelectorField({
    super.key,
    required this.areaId,
    required this.onChanged,
    this.areaName,
    this.areaColor,
  });

  final String? areaId;
  final ValueChanged<Area?> onChanged;
  final String? areaName;
  final String? areaColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final areas = ref.watch(areasProvider).value ?? const <Area>[];
    Area? selected;
    for (final a in areas) {
      if (a.id == areaId) selected = a;
    }
    final display = areaId == null
        ? l10n.areaNone
        : (selected?.name ?? areaName ?? l10n.areaLabel);
    final dotColor = parseHexColor(selected?.color ?? areaColor ?? '');
    return _SelectorShell(
      label: l10n.areaLabel,
      display: display,
      icon: Icons.dashboard_customize_outlined,
      muted: areaId == null,
      leading: dotColor == null
          ? null
          : Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
      onClear: areaId == null ? null : () => onChanged(null),
      onTap: () async {
        final picked = await showDialog<Area?>(
          context: context,
          builder: (ctx) => SimpleDialog(
            backgroundColor: ctx.colors.surface,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
            title: Text(l10n.areaLabel, style: ctx.type.sectionTitle),
            children: [
              SimpleDialogOption(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(l10n.areaNone, style: ctx.type.body),
              ),
              for (final area in areas.where((a) => !a.archived))
                SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(area),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: parseHexColor(area.color) ?? ctx.colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Flexible(
                        child: Text(
                          area.name,
                          style: ctx.type.body,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (area.id == areaId) ...[
                        const SizedBox(width: Space.sm),
                        Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: ctx.colors.accent,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
        // SimpleDialog returns null both for "none" and dismissal;
        // only treat an explicit area pick or a changed value here.
        // The clear button covers removing the area.
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Unified tag selector: toggle chips from `GET /core/tags/` plus
/// inline creation.
class TagSelectorField extends ConsumerStatefulWidget {
  const TagSelectorField({
    super.key,
    required this.tagIds,
    required this.onChanged,
  });

  final List<String> tagIds;
  final ValueChanged<List<String>> onChanged;

  @override
  ConsumerState<TagSelectorField> createState() => _TagSelectorFieldState();
}

class _TagSelectorFieldState extends ConsumerState<TagSelectorField> {
  final _newTag = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _newTag.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    final next = List<String>.of(widget.tagIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    widget.onChanged(next);
  }

  Future<void> _create() async {
    final name = _newTag.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() => _creating = true);
    final res = await ref.read(relationsRepositoryProvider).createTag(name);
    if (!mounted) return;
    setState(() => _creating = false);
    final tag = res.dataOrNull;
    if (tag != null && tag.id.isNotEmpty) {
      _newTag.clear();
      ref.invalidate(tagsProvider);
      if (!widget.tagIds.contains(tag.id)) {
        widget.onChanged([...widget.tagIds, tag.id]);
      }
    } else if (res.errorOrNull != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            localizedErrorMessage(
              AppLocalizations.of(context),
              res.errorOrNull!,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final tags = ref.watch(tagsProvider).value ?? const <TagItem>[];
    final knownIds = tags.map((e) => e.id).toSet();
    final unknownSelected =
        widget.tagIds.where((id) => !knownIds.contains(id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.tagsLabel, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        if (tags.isEmpty && unknownSelected.isEmpty)
          Text(l10n.tagsEmpty, style: t.caption)
        else
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final tag in tags)
                FilterChip(
                  avatar: Icon(
                    Icons.label_outline_rounded,
                    size: 14,
                    color: parseHexColor(tag.color),
                  ),
                  label: Text(tag.name),
                  selected: widget.tagIds.contains(tag.id),
                  onSelected: (_) => _toggle(tag.id),
                  backgroundColor: c.surface,
                  selectedColor: c.accentSubtle,
                  side: BorderSide(color: c.border),
                ),
              for (final id in unknownSelected)
                InputChip(
                  label: Text(id.length > 8 ? '${id.substring(0, 8)}…' : id),
                  onDeleted: () => _toggle(id),
                  backgroundColor: c.accentSubtle,
                  side: BorderSide(color: c.border),
                ),
            ],
          ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: l10n.tagsCreate,
                controller: _newTag,
                hint: l10n.tagsAddHint,
                onSubmitted: (_) => _create(),
              ),
            ),
            const SizedBox(width: Space.sm),
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: AppButton(
                label: l10n.tagsCreate,
                variant: AppButtonVariant.secondary,
                icon: Icons.add_rounded,
                loading: _creating,
                onPressed: _creating ? null : _create,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Project-node selector; nodes come from the selected project.
class ProjectNodeSelectorField extends ConsumerStatefulWidget {
  const ProjectNodeSelectorField({
    super.key,
    required this.projectId,
    required this.nodeId,
    required this.onChanged,
  });

  final String? projectId;
  final String? nodeId;
  final ValueChanged<EntityRef?> onChanged;

  @override
  ConsumerState<ProjectNodeSelectorField> createState() =>
      _ProjectNodeSelectorFieldState();
}

class _ProjectNodeSelectorFieldState
    extends ConsumerState<ProjectNodeSelectorField> {
  List<EntityRef> _nodes = const [];
  String? _loadedFor;

  @override
  void didUpdateWidget(ProjectNodeSelectorField old) {
    super.didUpdateWidget(old);
    if (old.projectId != widget.projectId) _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final projectId = widget.projectId;
    if (projectId == null || projectId.isEmpty) {
      setState(() {
        _nodes = const [];
        _loadedFor = null;
      });
      return;
    }
    final res = await ref
        .read(projectsRepositoryProvider)
        .listNodes(projectId: projectId);
    if (!mounted || widget.projectId != projectId) return;
    setState(() {
      _loadedFor = projectId;
      _nodes = (res.dataOrNull?.items ?? const [])
          .map(
            (n) => EntityRef(
              type: EntityTypes.projectNode,
              id: n.id,
              title: n.name,
            ),
          )
          .toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    EntityRef? selected;
    for (final n in _nodes) {
      if (n.id == widget.nodeId) selected = n;
    }
    final display = widget.nodeId == null
        ? l10n.pickerSelect
        : (selected?.title ?? l10n.entityTypeProjectNode);
    return _SelectorShell(
      label: l10n.formProjectNodeLabel,
      display: display,
      icon: Icons.account_tree_rounded,
      muted: widget.nodeId == null,
      enabled: widget.projectId != null && widget.projectId!.isNotEmpty,
      onClear: widget.nodeId == null ? null : () => widget.onChanged(null),
      onTap: () async {
        if (_loadedFor != widget.projectId) await _load();
        if (!context.mounted) return;
        final picked = await showDialog<EntityRef?>(
          context: context,
          builder: (ctx) => SimpleDialog(
            backgroundColor: ctx.colors.surface,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
            title: Text(
              l10n.formProjectNodeLabel,
              style: ctx.type.sectionTitle,
            ),
            children: [
              if (_nodes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.lg,
                    vertical: Space.sm,
                  ),
                  child: Text(
                    l10n.relationsNoResults,
                    style: ctx.type.bodySecondary,
                  ),
                ),
              for (final node in _nodes)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(node),
                  child: Text(node.title, style: ctx.type.body),
                ),
            ],
          ),
        );
        if (picked != null) widget.onChanged(picked);
      },
    );
  }
}

/// Inserts `[[Title]]` at the cursor (replacing any selection).
void insertMentionAtCursor(TextEditingController controller, String title) {
  final mention = '[[$title]]';
  final selection = controller.selection;
  final text = controller.text;
  if (!selection.isValid || selection.start < 0) {
    controller.text = text.isEmpty ? mention : '$text $mention';
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    return;
  }
  final start = selection.start.clamp(0, text.length);
  final end = selection.end.clamp(0, text.length);
  final next = text.replaceRange(start, end, mention);
  controller.value = TextEditingValue(
    text: next,
    selection: TextSelection.collapsed(offset: start + mention.length),
  );
}

/// Button that opens the picker and inserts `[[Title]]` into
/// [controller] (note editor / description fields).
class MentionInsertButton extends StatelessWidget {
  const MentionInsertButton({
    super.key,
    required this.controller,
    this.onPicked,
  });

  final TextEditingController controller;
  final ValueChanged<EntityRef>? onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppButton(
      label: l10n.notesInsertMention,
      variant: AppButtonVariant.secondary,
      icon: Icons.alternate_email_rounded,
      onPressed: () async {
        final picked = await showEntityPickerDialog(
          context,
          title: l10n.notesInsertMention,
        );
        if (picked != null && picked.isNotEmpty) {
          insertMentionAtCursor(controller, picked.first.title);
          onPicked?.call(picked.first);
        }
      },
    );
  }
}
