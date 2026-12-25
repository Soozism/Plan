import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/widgets/orbit_composer.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../data/people_repository.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../../boards/presentation/module_boards.dart';
import '../domain/contact.dart';
import 'people_controller.dart';
import 'people_labels.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/entity_picker.dart';
import '../../relations/presentation/related_panel.dart';

class PeoplePage extends ConsumerStatefulWidget {
  const PeoplePage({super.key});

  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage> {
  final _search = TextEditingController();
  Timer? _debounce;
  ContactFilter _filter = ContactFilter.all;
  String? _areaId;
  ViewLayout _layout = ViewLayout.list;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _apply() {
    ref.read(peopleControllerProvider.notifier).applyFilter(
          ContactQuery(
            search: _search.text.trim().isEmpty ? null : _search.text.trim(),
            filter: _filter,
            areaId: _areaId,
          ),
        );
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _apply);
  }

  Future<void> _delete(Contact contact) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.peopleDeleteTitle, style: ctx.type.sectionTitle),
        content: Text(l10n.peopleDeleteBody(contact.name),
            style: ctx.type.bodySecondary),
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
    if (ok != true || !mounted) {
      return;
    }
    final error = await deleteContact(ref, contact.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
          content: Text(error == null
              ? l10n.peopleDeleted
              : localizedErrorMessage(l10n, error))),
    );
  }

  Future<void> _setArchived(Contact contact, {required bool archived}) async {
    final l10n = AppLocalizations.of(context);
    final error = await setContactArchived(ref, contact.id, archived: archived);
    if (!mounted) {
      return;
    }
    final done =
        archived ? l10n.peopleArchivedToast : l10n.peopleUnarchivedToast;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
          content:
              Text(error == null ? done : localizedErrorMessage(l10n, error))),
    );
  }

  String _filterLabel(AppLocalizations l10n, ContactFilter filter) =>
      switch (filter) {
        ContactFilter.all => l10n.peopleFilterAll,
        ContactFilter.favorites => l10n.peopleFilterFavorites,
        ContactFilter.archived => l10n.peopleFilterArchived,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final people = ref.watch(peopleControllerProvider);
    final hasFilters =
        _search.text.trim().isNotEmpty || _filter != ContactFilter.all;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navPeople,
          subtitle: l10n.peopleSubtitle,
          actions: [
            AppButton(
              label: l10n.p3ContactGroups,
              icon: Icons.groups_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/people/groups'),
            ),
            AppButton(
              label: l10n.peopleNew,
              icon: Icons.person_add_alt_1_rounded,
              onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.person),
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
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SizedBox(
                width: 260,
                child: AppSearchField(
                  controller: _search,
                  hint: l10n.peopleSearchHint,
                  onChanged: _onSearchChanged,
                  onSubmitted: (_) => _apply(),
                ),
              ),
            ),
            PopupMenuButton<ContactFilter>(
              tooltip: l10n.peopleFilterTooltip,
              color: context.colors.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: (value) {
                setState(() => _filter = value);
                _apply();
              },
              itemBuilder: (ctx) => [
                for (final value in ContactFilter.values)
                  PopupMenuItem(
                    value: value,
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          _filter == value
                              ? Icons.check_rounded
                              : Icons.label_outline_rounded,
                          size: 15,
                          color: ctx.colors.textSecondary,
                        ),
                        const SizedBox(width: Space.sm),
                        Text(_filterLabel(l10n, value), style: ctx.type.body),
                      ],
                    ),
                  ),
              ],
              child: Container(
                height: Space.controlHeight,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: Radii.allMd,
                  border: Border.all(color: context.colors.borderStrong),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.filter_list_rounded,
                        size: 15, color: context.colors.textSecondary),
                    const SizedBox(width: Space.xs),
                    Text(_filterLabel(l10n, _filter),
                        style: context.type.bodySecondary),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        ViewSwitcherBar(
          module: 'people',
          layout: _layout,
          groupBy: 'cadence_status',
          onLayoutChanged: (v) => setState(() => _layout = v),
        ),
        const SizedBox(height: Space.md),
        if (_layout == ViewLayout.board)
          const Expanded(child: PeopleCadenceBoard())
        else
          Expanded(
            child: AppPanel(
              flush: true,
              child: AsyncRegion<PeopleListState>(
                value: people,
                loading: const Padding(
                    padding: EdgeInsets.all(Space.lg),
                    child: SkeletonRows(rows: 6)),
                isEmpty: (s) => s.items.isEmpty,
                empty: EmptyState(
                  title: hasFilters
                      ? l10n.peopleEmptyFilteredTitle
                      : l10n.peopleEmptyTitle,
                  body: hasFilters
                      ? l10n.peopleEmptyFilteredBody
                      : l10n.peopleEmptyBody,
                  icon: hasFilters
                      ? Icons.search_off_rounded
                      : Icons.people_outline_rounded,
                  action: hasFilters
                      ? AppButton(
                          label: l10n.peopleClearFilters,
                          variant: AppButtonVariant.secondary,
                          onPressed: () {
                            _search.clear();
                            setState(() => _filter = ContactFilter.all);
                            _apply();
                          },
                        )
                      : AppButton(
                          label: l10n.peopleNew,
                          icon: Icons.person_add_alt_1_rounded,
                          onPressed: () => showOrbitComposer(context, ref, initialKind: OrbitKind.person),
                        ),
                ),
                onRetry: () =>
                    ref.read(peopleControllerProvider.notifier).refresh(),
                builder: (s) => RefreshIndicator(
                  onRefresh: () =>
                      ref.read(peopleControllerProvider.notifier).refresh(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: s.items.length,
                    separatorBuilder: (ctx, _) =>
                        Divider(height: 1, color: ctx.colors.divider),
                    itemBuilder: (context, index) {
                      final contact = s.items[index];
                      return _ContactRow(
                        contact: contact,
                        onTap: () => context.go('/people/${contact.id}'),
                        onEdit: () =>
                            showContactEditor(context, ref, contact: contact),
                        onArchive: () => _setArchived(contact, archived: true),
                        onUnarchive: () =>
                            _setArchived(contact, archived: false),
                        onDelete: () => _delete(contact),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.contact,
    required this.onTap,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
  });

  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final contact = this.contact;
    final name = contact.name.isEmpty ? l10n.peopleUnnamed : contact.name;
    final reach = [contact.email, contact.phone]
        .where((v) => v.trim().isNotEmpty)
        .join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: Space.lg, vertical: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AppAvatar(name: name, id: contact.id, size: 36),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(name,
                            style: t.heading,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (contact.isFavorite) ...[
                        const SizedBox(width: Space.xs),
                        Icon(Icons.star_rounded, size: 16, color: c.warning),
                      ],
                    ],
                  ),
                  if (reach.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(reach,
                        style: t.bodySecondary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: [
                      AppBadge(
                        label: relationshipTypeLabel(
                            l10n, contact.relationshipType),
                        tone: relationshipTypeTone(contact.relationshipType),
                      ),
                      if (contact.isArchived)
                        AppBadge(
                            label: l10n.peopleArchivedBadge,
                            tone: BadgeTone.neutral,
                            icon: Icons.archive_outlined),
                      AreaChip(
                          areaId: contact.areaId,
                          areaName: contact.areaName,
                          areaColor: contact.areaColor),
                    ],
                  ),
                  if (contact.rollup != null) ...[
                    const SizedBox(height: Space.sm),
                    RollupChips(rollup: contact.rollup),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            PopupMenuButton<String>(
              tooltip: l10n.peopleActions,
              color: c.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              icon: Icon(Icons.more_horiz_rounded,
                  size: 18, color: c.textTertiary),
              onSelected: (v) {
                switch (v) {
                  case 'edit':
                    onEdit();
                  case 'archive':
                    onArchive();
                  case 'unarchive':
                    onUnarchive();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (ctx) => [
                _menuItem(ctx, 'edit', Icons.edit_outlined, l10n.peopleEdit),
                if (contact.isArchived)
                  _menuItem(ctx, 'unarchive', Icons.unarchive_outlined,
                      l10n.peopleUnarchiveAction)
                else
                  _menuItem(ctx, 'archive', Icons.archive_outlined,
                      l10n.peopleArchiveAction),
                _menuItem(
                    ctx, 'delete', Icons.delete_outline_rounded, l10n.delete,
                    danger: true),
              ],
            ),
          ],
        ),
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

/// Create/edit contact dialog. Desktop: dialog; compact: bottom sheet.
Future<void> showContactEditor(BuildContext context, WidgetRef ref,
    {Contact? contact, String? initialAreaId}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _ContactEditor(contact: contact, initialAreaId: initialAreaId);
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
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(child: body),
      ),
    ),
  );
}

class _ContactEditor extends ConsumerStatefulWidget {
  const _ContactEditor({this.contact, this.initialAreaId});

  final Contact? contact;
  final String? initialAreaId;

  @override
  ConsumerState<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends ConsumerState<_ContactEditor> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _notes;
  late final TextEditingController _cadence;
  late RelationshipType _relationship;
  late bool _favorite;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  List<String> _tagIds = const [];
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final contact = widget.contact;
    _firstName = TextEditingController(text: contact?.firstName ?? '');
    _lastName = TextEditingController(text: contact?.lastName ?? '');
    _email = TextEditingController(text: contact?.email ?? '');
    _phone = TextEditingController(text: contact?.phone ?? '');
    _notes = TextEditingController(text: contact?.notes ?? '');
    _cadence =
        TextEditingController(text: contact?.cadenceDays?.toString() ?? '');
    _relationship = contact?.relationshipType ?? RelationshipType.other;
    _favorite = contact?.isFavorite ?? false;
    _areaId = contact?.areaId ?? widget.initialAreaId;
    _areaName = contact?.areaName;
    _areaColor = contact?.areaColor;
    _tagIds = List.of(contact?.tagIds ?? const []);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _notes.dispose();
    _cadence.dispose();
    super.dispose();
  }

  String? _fieldError(String field) {
    final error = _error;
    if (error is ValidationError) {
      final messages = error.fieldErrors[field];
      if (messages != null && messages.isNotEmpty) {
        return messages.first;
      }
    }
    return null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final fieldErrors = <String, List<String>>{};
    if (_firstName.text.trim().isEmpty) {
      fieldErrors['first_name'] = [l10n.peopleFirstNameRequired];
    }
    if (_lastName.text.trim().isEmpty) {
      fieldErrors['last_name'] = [l10n.peopleLastNameRequired];
    }
    if (fieldErrors.isNotEmpty) {
      setState(() => _error = ValidationError(fieldErrors: fieldErrors));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.contact;
    final error = await saveContact(
      ref,
      existing: existing,
      draft: ContactDraft(
        firstName: _firstName.text,
        lastName: _lastName.text,
        email: _email.text,
        phone: _phone.text,
        address: existing?.address ?? '',
        birthday: existing?.birthday,
        timezone: existing?.timezone ?? 'UTC',
        relationshipType: _relationship,
        description: existing?.description ?? '',
        notes: _notes.text,
        isFavorite: _favorite,
        areaId: _areaId,
        tagIds: _tagIds,
        cadenceDays: int.tryParse(_cadence.text.trim()),
      ),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
            content:
                Text(existing == null ? l10n.peopleCreated : l10n.peopleSaved)),
      );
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
    final isEdit = widget.contact != null;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(isEdit ? l10n.peopleEdit : l10n.peopleNew,
                      style: t.sectionTitle)),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.peopleFirstNameLabel,
                  controller: _firstName,
                  autofocus: !isEdit,
                  errorText: _fieldError('first_name'),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: AppTextField(
                  label: l10n.peopleLastNameLabel,
                  controller: _lastName,
                  errorText: _fieldError('last_name'),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peopleEmailLabel,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peoplePhoneLabel,
            controller: _phone,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: Space.md),
          Text(l10n.peopleRelationshipLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<RelationshipType>(
            initialValue: _relationship,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final r in RelationshipType.values)
                DropdownMenuItem(
                    value: r, child: Text(relationshipTypeLabel(l10n, r))),
            ],
            onChanged: _saving
                ? null
                : (v) => setState(() => _relationship = v ?? _relationship),
          ),
          const SizedBox(height: Space.md),
          AppTextField(
              label: l10n.peopleNotesLabel, controller: _notes, maxLines: 3),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.p2Cadence,
            controller: _cadence,
            hint: '30',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: Space.md),
          AreaSelectorField(
            areaId: _areaId,
            areaName: _areaName,
            areaColor: _areaColor,
            onChanged: (area) => setState(() {
              _areaId = area?.id;
              _areaName = area?.name;
              _areaColor = area?.color;
            }),
          ),
          const SizedBox(height: Space.md),
          TagSelectorField(
            tagIds: _tagIds,
            onChanged: (ids) => setState(() => _tagIds = ids),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Checkbox(
                value: _favorite,
                activeColor: c.accent,
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _favorite = v ?? false),
              ),
              const SizedBox(width: Space.xs),
              Text(l10n.peopleFavoriteLabel, style: t.body),
            ],
          ),
          const SizedBox(height: Space.md),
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
                label: isEdit ? l10n.save : l10n.peopleCreate,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
