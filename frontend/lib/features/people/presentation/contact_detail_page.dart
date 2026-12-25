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
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/domain/boards.dart';
import '../../boards/presentation/board_widgets.dart';
import '../domain/contact.dart';
import 'people_controller.dart';
import 'people_labels.dart';
import 'people_page.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/domain/relations.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../../finance/presentation/transactions_section.dart';
import '../../planner/presentation/tasks_page.dart';
import '../../relations/presentation/direct_add.dart';
import '../../relations/presentation/related_panel.dart';

class ContactDetailPage extends ConsumerStatefulWidget {
  const ContactDetailPage({super.key, required this.contactId});

  final String contactId;

  @override
  ConsumerState<ContactDetailPage> createState() => _ContactDetailPageState();
}

class _ContactDetailPageState extends ConsumerState<ContactDetailPage> {
  void _snack(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool?> _confirmDestructive(String title, String body) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(title, style: ctx.type.sectionTitle),
        content: Text(body, style: ctx.type.bodySecondary),
        actions: [
          AppButton(
            label: AppLocalizations.of(ctx).cancel,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: AppLocalizations.of(ctx).delete,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFavorite(Contact contact) async {
    final l10n = AppLocalizations.of(context);
    final error = await toggleContactFavorite(ref, contact);
    if (!mounted) {
      return;
    }
    if (error != null) {
      _snack(localizedErrorMessage(l10n, error));
    }
  }

  Future<void> _setArchived(Contact contact, {required bool archived}) async {
    final l10n = AppLocalizations.of(context);
    final error = await setContactArchived(ref, contact.id, archived: archived);
    if (!mounted) {
      return;
    }
    final done =
        archived ? l10n.peopleArchivedToast : l10n.peopleUnarchivedToast;
    _snack(error == null ? done : localizedErrorMessage(l10n, error));
  }

  Future<void> _deleteContact(Contact contact) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(
      l10n.peopleDeleteTitle,
      l10n.peopleDeleteBody(contact.name),
    );
    if (ok != true || !mounted) {
      return;
    }
    final error = await deleteContact(ref, contact.id);
    if (!mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (error != null) {
      messenger?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, error))),
      );
      return;
    }
    context.go('/people');
    messenger?.showSnackBar(SnackBar(content: Text(l10n.peopleDeleted)));
  }

  Future<void> _deleteInteraction(Interaction interaction) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(
      l10n.peopleInteractionDeleteTitle,
      l10n.peopleInteractionDeleteBody(interaction.title),
    );
    if (ok != true || !mounted) {
      return;
    }
    final error = await deleteInteraction(
      ref,
      contactId: widget.contactId,
      interactionId: interaction.id,
    );
    if (!mounted) {
      return;
    }
    _snack(
      error == null
          ? l10n.peopleInteractionDeleted
          : localizedErrorMessage(l10n, error),
    );
  }

  Future<void> _deleteEvent(ContactEvent event) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(
      l10n.peopleEventDeleteTitle,
      l10n.peopleEventDeleteBody(event.title),
    );
    if (ok != true || !mounted) {
      return;
    }
    final error = await deleteContactEvent(
      ref,
      contactId: widget.contactId,
      eventId: event.id,
    );
    if (!mounted) {
      return;
    }
    _snack(
      error == null
          ? l10n.peopleEventDeleted
          : localizedErrorMessage(l10n, error),
    );
  }

  Future<void> _deleteRule(AvailabilityRule rule) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirmDestructive(
      l10n.peopleAvailabilityDeleteTitle,
      l10n.peopleAvailabilityDeleteBody,
    );
    if (ok != true || !mounted) {
      return;
    }
    final error = await deleteAvailabilityRule(
      ref,
      contactId: widget.contactId,
      ruleId: rule.id,
    );
    if (!mounted) {
      return;
    }
    _snack(
      error == null
          ? l10n.peopleAvailabilityRuleDeleted
          : localizedErrorMessage(l10n, error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(contactDetailProvider(widget.contactId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.peopleBack,
            icon: Icons.arrow_back_rounded,
            variant: AppButtonVariant.ghost,
            onPressed: () => context.go('/people'),
          ),
        ),
        const SizedBox(height: Space.sm),
        Expanded(
          child: AsyncRegion<ContactDetailData>(
            value: detail,
            loading: const SkeletonRows(rows: 8),
            onRetry: () =>
                ref.invalidate(contactDetailProvider(widget.contactId)),
            builder: (data) => _buildContent(context, l10n, data),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    ContactDetailData data,
  ) {
    final contact = data.contact;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = contact.name.isEmpty ? l10n.peopleUnnamed : contact.name;
    final reach = [
      contact.email,
      contact.phone,
    ].where((v) => v.trim().isNotEmpty).join(' · ');

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: name,
          subtitle: reach.isEmpty ? null : reach,
          leading: AppAvatar(name: name, id: contact.id, size: 44),
          actions: [
            AppIconButton(
              icon: contact.isFavorite
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              tooltip: contact.isFavorite
                  ? l10n.peopleUnfavoriteTooltip
                  : l10n.peopleFavoriteTooltip,
              selected: contact.isFavorite,
              onPressed: () => _toggleFavorite(contact),
            ),
            AppButton(
              label: l10n.peopleEdit,
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () =>
                  showContactEditor(context, ref, contact: contact),
            ),
            AppButton(
              label: contact.isArchived
                  ? l10n.peopleUnarchiveAction
                  : l10n.peopleArchiveAction,
              icon: contact.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () =>
                  _setArchived(contact, archived: !contact.isArchived),
            ),
            AppButton(
              label: l10n.delete,
              icon: Icons.delete_outline_rounded,
              variant: AppButtonVariant.danger,
              onPressed: () => _deleteContact(contact),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppBadge(
              label: relationshipTypeLabel(l10n, contact.relationshipType),
              tone: relationshipTypeTone(contact.relationshipType),
            ),
            if (contact.isFavorite)
              AppBadge(
                label: l10n.peopleFavoriteLabel,
                tone: BadgeTone.warning,
                icon: Icons.star_rounded,
              ),
            if (contact.isArchived)
              AppBadge(
                label: l10n.peopleArchivedBadge,
                tone: BadgeTone.neutral,
                icon: Icons.archive_outlined,
              ),
            if (contact.birthday != null)
              AppBadge(
                label:
                    '${l10n.peopleBirthdayLabel}: ${formatAppDate(contact.birthday!, locale)}',
                tone: BadgeTone.info,
                icon: Icons.cake_outlined,
              ),
            AreaChip(
              areaId: contact.areaId,
              areaName: contact.areaName,
              areaColor: contact.areaColor,
            ),
            if (contact.rollup != null) RollupChips(rollup: contact.rollup),
            AppBadge(
              label: cadenceLabel(
                l10n,
                contact.cadenceStatus != null
                    ? cadenceStatusFromWire(contact.cadenceStatus)
                    : deriveCadence(
                        cadenceDays: contact.cadenceDays,
                        lastTouch:
                            contact.lastTouch ?? contact.rollup?.lastContactAt,
                        nextDue: contact.nextDue,
                        archived: contact.isArchived,
                      ),
              ),
              tone: BadgeTone.info,
              icon: Icons.schedule_rounded,
            ),
            if (contact.nextDue != null)
              AppBadge(
                label:
                    '${l10n.p2NextDue}: ${formatAppDate(contact.nextDue!, locale)}',
                tone: BadgeTone.warning,
              ),
            if (contact.openPromise.isNotEmpty)
              AppBadge(
                label: '${l10n.p2OpenPromise}: ${contact.openPromise}',
                tone: BadgeTone.accent,
              ),
          ],
        ),
      ],
    );

    final overview = _overviewPanel(context, l10n, contact);
    final directAdd = _PersonDirectAdd(contact: contact);
    final interactions = _interactionsPanel(context, l10n, data);
    final events = _eventsPanel(context, l10n, data);
    final availability = _availabilityPanel(context, l10n, data);
    final timeline = _relationshipTimelinePanel(context, l10n, data);
    final personEvents = PersonEventsSection(
      contactId: contact.id,
      birthday: contact.birthday,
    );
    final relations = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        personEvents,
        const SizedBox(height: Space.lg),
        RelationsSection(
          entityType: EntityTypes.contact,
          entityId: contact.id,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: Space.lg),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= Breakpoints.expanded) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          overview,
                          const SizedBox(height: Space.lg),
                          directAdd,
                          const SizedBox(height: Space.lg),
                          timeline,
                          const SizedBox(height: Space.lg),
                          availability,
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: ListView(
                        children: [
                          interactions,
                          const SizedBox(height: Space.lg),
                          events,
                          const SizedBox(height: Space.lg),
                          relations,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return ListView(
                children: [
                  overview,
                  const SizedBox(height: Space.lg),
                  directAdd,
                  const SizedBox(height: Space.lg),
                  timeline,
                  const SizedBox(height: Space.lg),
                  interactions,
                  const SizedBox(height: Space.lg),
                  events,
                  const SizedBox(height: Space.lg),
                  availability,
                  const SizedBox(height: Space.lg),
                  relations,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Unified relationship timeline (47): interactions + contact events
  /// merged chronologically (ContactEvent/CalendarEvent unification is
  /// backend-side; both shapes render in one stream here).
  Widget _relationshipTimelinePanel(
    BuildContext context,
    AppLocalizations l10n,
    ContactDetailData data,
  ) {
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final entries = <(DateTime?, String, String, IconData)>[
      for (final interaction in data.interactions)
        (
          interaction.occurredAt ?? interaction.createdAt,
          interaction.title.isEmpty
              ? interactionTypeLabel(l10n, interaction.interactionType)
              : interaction.title,
          interaction.description,
          Icons.forum_outlined,
        ),
      for (final event in data.events)
        (
          event.start ?? event.createdAt,
          event.title,
          event.description,
          Icons.event_outlined,
        ),
    ]..sort((a, b) {
        final ad = a.$1, bd = b.$1;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });
    return AppPanel(
      title: l10n.p2RelationshipTimeline,
      child: entries.isEmpty
          ? Text(l10n.p2NeverContacted, style: t.bodySecondary)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (date, title, body, icon) in entries.take(20))
                  Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon, size: 17),
                        title: Text(title, style: t.body),
                        subtitle: Text(
                          [
                            if (date != null) formatAppDate(date, locale),
                            if (body.isNotEmpty) body,
                          ].join(' · '),
                          style: t.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                const SizedBox(height: Space.sm),
                MoneyStrip(
                  spent:
                      data.contact.amount ?? data.contact.rollup?.spentAmount,
                  currency: data.contact.currencyCode ??
                      data.contact.rollup?.currencyCode,
                ),
              ],
            ),
    );
  }

  Widget _overviewPanel(
    BuildContext context,
    AppLocalizations l10n,
    Contact contact,
  ) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final info = <(String, String)>[
      if (contact.email.trim().isNotEmpty)
        (l10n.peopleEmailLabel, contact.email),
      if (contact.phone.trim().isNotEmpty)
        (l10n.peoplePhoneLabel, contact.phone),
      if (contact.address.trim().isNotEmpty)
        (l10n.peopleAddressLabel, contact.address),
      if (contact.birthday != null)
        (l10n.peopleBirthdayLabel, formatAppDate(contact.birthday!, locale)),
      if (contact.timezone.trim().isNotEmpty)
        (l10n.peopleTimezoneLabel, contact.timezone),
    ];
    final hasDescription = contact.description.trim().isNotEmpty;
    final hasNotes = contact.notes.trim().isNotEmpty;

    return AppPanel(
      title: l10n.peopleOverviewTitle,
      child: info.isEmpty && !hasDescription && !hasNotes
          ? EmptyState(
              title: l10n.peopleOverviewEmptyTitle,
              body: l10n.peopleOverviewEmptyBody,
              icon: Icons.badge_outlined,
              compact: true,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in info)
                  _InfoBlock(label: label, value: value),
                if (hasDescription)
                  _InfoBlock(
                    label: l10n.peopleDescriptionLabel,
                    value: contact.description,
                  ),
                if (hasNotes)
                  _InfoBlock(
                    label: l10n.peopleNotesLabel,
                    value: contact.notes,
                  ),
              ],
            ),
    );
  }

  Widget _interactionsPanel(
    BuildContext context,
    AppLocalizations l10n,
    ContactDetailData data,
  ) {
    final colors = context.colors;
    return AppPanel(
      title: l10n.peopleInteractionsTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.peopleAddInteraction,
          onPressed: () =>
              _showInteractionEditor(context, contactId: data.contact.id),
        ),
      ],
      child: data.interactions.isEmpty
          ? EmptyState(
              title: l10n.peopleInteractionsEmpty,
              body: l10n.peopleInteractionsEmptyBody,
              icon: Icons.forum_outlined,
              compact: true,
            )
          : Column(
              children: [
                for (var i = 0; i < data.interactions.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: colors.divider),
                  _InteractionRow(
                    interaction: data.interactions[i],
                    onEdit: () => _showInteractionEditor(
                      context,
                      contactId: data.contact.id,
                      existing: data.interactions[i],
                    ),
                    onDelete: () => _deleteInteraction(data.interactions[i]),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _eventsPanel(
    BuildContext context,
    AppLocalizations l10n,
    ContactDetailData data,
  ) {
    final colors = context.colors;
    return AppPanel(
      title: l10n.peopleEventsTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.peopleAddEvent,
          onPressed: () =>
              _showEventEditor(context, contactId: data.contact.id),
        ),
      ],
      child: data.events.isEmpty
          ? EmptyState(
              title: l10n.peopleEventsEmpty,
              body: l10n.peopleEventsEmptyBody,
              icon: Icons.event_outlined,
              compact: true,
            )
          : Column(
              children: [
                for (var i = 0; i < data.events.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: colors.divider),
                  _EventRow(
                    event: data.events[i],
                    onDelete: () => _deleteEvent(data.events[i]),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _availabilityPanel(
    BuildContext context,
    AppLocalizations l10n,
    ContactDetailData data,
  ) {
    final colors = context.colors;
    return AppPanel(
      title: l10n.peopleAvailabilityTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.peopleAddAvailabilityRule,
          onPressed: () =>
              _showAvailabilityEditor(context, contactId: data.contact.id),
        ),
      ],
      child: data.rules.isEmpty
          ? EmptyState(
              title: l10n.peopleAvailabilityEmpty,
              body: l10n.peopleAvailabilityEmptyBody,
              icon: Icons.schedule_rounded,
              compact: true,
            )
          : Column(
              children: [
                for (var i = 0; i < data.rules.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: colors.divider),
                  _AvailabilityRow(
                    rule: data.rules[i],
                    onDelete: () => _deleteRule(data.rules[i]),
                  ),
                ],
              ],
            ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.label),
          const SizedBox(height: 2),
          Text(value, style: t.body),
        ],
      ),
    );
  }
}

class _InteractionRow extends StatelessWidget {
  const _InteractionRow({
    required this.interaction,
    required this.onEdit,
    required this.onDelete,
  });

  final Interaction interaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final i = interaction;
    final followUp = i.followUpDate;
    final followUpLabel = followUp == null
        ? null
        : i.isFollowUpDue
            ? '${l10n.peopleInteractionFollowUpDue} · ${formatAppDate(followUp, locale)}'
            : l10n.peopleInteractionFollowUpOn(formatAppDate(followUp, locale));

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.title.isEmpty
                      ? interactionTypeLabel(l10n, i.interactionType)
                      : i.title,
                  style: t.heading,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    AppBadge(
                      label: interactionTypeLabel(l10n, i.interactionType),
                      tone: interactionTypeTone(i.interactionType),
                    ),
                    if (i.occurredAt != null)
                      AppBadge(
                        label:
                            '${l10n.peopleInteractionOccurredLabel}: ${formatAppDate(i.occurredAt!, locale)}',
                        tone: BadgeTone.neutral,
                        icon: Icons.schedule_rounded,
                      ),
                    if (followUpLabel != null)
                      AppBadge(
                        label: followUpLabel,
                        tone: i.isFollowUpDue
                            ? BadgeTone.warning
                            : BadgeTone.info,
                        icon: Icons.event_repeat_rounded,
                      ),
                  ],
                ),
                if (i.description.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(i.description, style: t.bodySecondary),
                ],
                if (i.followUpNotes.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    '${l10n.peopleInteractionFollowUpNotesLabel}: ${i.followUpNotes}',
                    style: t.caption,
                  ),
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
            icon: Icon(
              Icons.more_horiz_rounded,
              size: 18,
              color: c.textTertiary,
            ),
            onSelected: (v) {
              if (v == 'edit') {
                onEdit();
              } else if (v == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (ctx) => [
              _menuItem(ctx, 'edit', Icons.edit_outlined, l10n.peopleEdit),
              _menuItem(
                ctx,
                'delete',
                Icons.delete_outline_rounded,
                l10n.delete,
                danger: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.onDelete});

  final ContactEvent event;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final e = event;
    final range = _formatDateTimeRange(locale, e.start, e.end);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title.isEmpty
                      ? contactEventTypeLabel(l10n, e.eventType)
                      : e.title,
                  style: t.heading,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    AppBadge(
                      label: contactEventTypeLabel(l10n, e.eventType),
                      tone: contactEventTypeTone(e.eventType),
                    ),
                    if (e.allDay)
                      AppBadge(
                        label: l10n.peopleEventAllDay,
                        tone: BadgeTone.info,
                      ),
                    AppBadge(
                      label: eventSourceLabel(l10n, e.source),
                      tone: eventSourceTone(e.source),
                    ),
                  ],
                ),
                if (range.isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: context.colors.textTertiary,
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(child: Text(range, style: t.caption)),
                    ],
                  ),
                ],
                if (e.location.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.place_outlined,
                          size: 13,
                          color: context.colors.textTertiary,
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(child: Text(e.location, style: t.bodySecondary)),
                    ],
                  ),
                ],
                if (e.description.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(e.description, style: t.bodySecondary),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          AppIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: l10n.delete,
            danger: true,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _AvailabilityRow extends StatelessWidget {
  const _AvailabilityRow({required this.rule, required this.onDelete});

  final AvailabilityRule rule;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final r = rule;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    AppBadge(
                      label: weekdayLabel(l10n, r.weekday),
                      tone: BadgeTone.accent,
                    ),
                    AppBadge(
                      label: availabilityTypeLabel(l10n, r.availabilityType),
                      tone: availabilityTypeTone(r.availabilityType),
                      dot: true,
                    ),
                    AppBadge(
                      label: eventSourceLabel(l10n, r.source),
                      tone: eventSourceTone(r.source),
                    ),
                  ],
                ),
                const SizedBox(height: Space.xs),
                Text(
                  '${_shortTime(r.startTime)} – ${_shortTime(r.endTime)}',
                  style: t.numeric,
                ),
                if (r.validFrom != null)
                  Text(
                    l10n.peopleAvailabilityValidFrom(
                      formatAppDate(r.validFrom!, locale),
                    ),
                    style: t.caption,
                  ),
                if (r.validUntil != null)
                  Text(
                    l10n.peopleAvailabilityValidUntil(
                      formatAppDate(r.validUntil!, locale),
                    ),
                    style: t.caption,
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          AppIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: l10n.delete,
            danger: true,
            onPressed: onDelete,
          ),
        ],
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
        Text(
          label,
          style: context.type.body.copyWith(color: danger ? c.error : null),
        ),
      ],
    ),
  );
}

String _shortTime(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '—';
  }
  return trimmed.length >= 5 ? trimmed.substring(0, 5) : trimmed;
}

String _formatTimeOfDay(TimeOfDay value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(value.hour)}:${two(value.minute)}';
}

String _formatDateTimeRange(String locale, DateTime? start, DateTime? end) {
  if (start != null && end != null) {
    return '${formatAppDateTimeJm(start, locale)} – ${formatAppDateTimeJm(end, locale)}';
  }
  if (start != null) {
    return formatAppDateTimeJm(start, locale);
  }
  if (end != null) {
    return formatAppDateTimeJm(end, locale);
  }
  return '';
}

/// Desktop: dialog; compact: bottom sheet.
Future<void> _showEditor(BuildContext context, Widget body) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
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
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(child: body),
          ),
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

Future<void> _showInteractionEditor(
  BuildContext context, {
  required String contactId,
  Interaction? existing,
}) {
  return _showEditor(
    context,
    _InteractionEditor(contactId: contactId, existing: existing),
  );
}

Future<void> _showEventEditor(
  BuildContext context, {
  required String contactId,
}) {
  return _showEditor(context, _EventEditor(contactId: contactId));
}

Future<void> _showAvailabilityEditor(
  BuildContext context, {
  required String contactId,
}) {
  return _showEditor(context, _AvailabilityEditor(contactId: contactId));
}

String? _fieldErrorOf(AppError? error, String field) {
  if (error is ValidationError) {
    final messages = error.fieldErrors[field];
    if (messages != null && messages.isNotEmpty) {
      return messages.first;
    }
  }
  return null;
}

String _errorMessageOf(AppLocalizations l10n, AppError error) {
  if (error is ValidationError && error.allMessages.isNotEmpty) {
    return error.allMessages.first;
  }
  return localizedErrorMessage(l10n, error);
}

class _InteractionEditor extends ConsumerStatefulWidget {
  const _InteractionEditor({required this.contactId, this.existing});

  final String contactId;
  final Interaction? existing;

  @override
  ConsumerState<_InteractionEditor> createState() => _InteractionEditorState();
}

class _InteractionEditorState extends ConsumerState<_InteractionEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _followUpNotes;
  late InteractionType _type;
  DateTime? _followUpDate;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _followUpNotes = TextEditingController(text: existing?.followUpNotes ?? '');
    _type = existing?.interactionType ?? InteractionType.note;
    _followUpDate = existing?.followUpDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _followUpNotes.dispose();
    super.dispose();
  }

  Future<void> _pickFollowUp() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _followUpDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) {
      return;
    }
    setState(() => _followUpDate = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      setState(() {
        _error = ValidationError(
          fieldErrors: {
            'title': [l10n.peopleInteractionTitleRequired],
          },
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.existing;
    final error = await saveInteraction(
      ref,
      contactId: widget.contactId,
      existing: existing,
      draft: InteractionDraft(
        contactId: widget.contactId,
        interactionType: _type,
        title: _title.text,
        description: _description.text,
        occurredAt: existing?.occurredAt,
        followUpDate: _followUpDate,
        followUpNotes: _followUpNotes.text,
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
          content: Text(
            existing == null
                ? l10n.peopleInteractionAdded
                : l10n.peopleInteractionSaved,
          ),
        ),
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
    final isEdit = widget.existing != null;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEdit
                      ? l10n.peopleEditInteraction
                      : l10n.peopleAddInteraction,
                  style: t.sectionTitle,
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: _errorMessageOf(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.peopleInteractionTitleLabel,
            controller: _title,
            autofocus: !isEdit,
            errorText: _fieldErrorOf(_error, 'title'),
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peopleDescriptionLabel,
            controller: _description,
            maxLines: 2,
          ),
          const SizedBox(height: Space.md),
          Text(l10n.peopleInteractionTypeLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<InteractionType>(
            initialValue: _type,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final value in InteractionType.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(interactionTypeLabel(l10n, value)),
                ),
            ],
            onChanged:
                _saving ? null : (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: Space.md),
          _DateField(
            label: l10n.peopleInteractionFollowUpLabel,
            value: _followUpDate,
            onPick: _pickFollowUp,
            onClear: () => setState(() => _followUpDate = null),
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peopleInteractionFollowUpNotesLabel,
            controller: _followUpNotes,
            maxLines: 2,
          ),
          const SizedBox(height: Space.lg),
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
                label: l10n.save,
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

class _EventEditor extends ConsumerStatefulWidget {
  const _EventEditor({required this.contactId});

  final String contactId;

  @override
  ConsumerState<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends ConsumerState<_EventEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _location;
  late ContactEventType _type;
  late DateTime _start;
  late DateTime _end;
  bool _allDay = false;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final nextHour = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
    ).add(const Duration(hours: 1));
    _start = nextHour;
    _end = nextHour.add(const Duration(hours: 1));
    _title = TextEditingController();
    _description = TextEditingController();
    _location = TextEditingController();
    _type = ContactEventType.meeting;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? _start : _end;
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (start) {
        _start = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _start.hour,
          _start.minute,
        );
      } else {
        _end = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _end.hour,
          _end.minute,
        );
      }
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (start) {
        _start = DateTime(
          _start.year,
          _start.month,
          _start.day,
          picked.hour,
          picked.minute,
        );
      } else {
        _end = DateTime(
          _end.year,
          _end.month,
          _end.day,
          picked.hour,
          picked.minute,
        );
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final fieldErrors = <String, List<String>>{};
    if (_title.text.trim().isEmpty) {
      fieldErrors['title'] = [l10n.peopleEventTitleRequired];
    }
    if (!_end.isAfter(_start)) {
      fieldErrors['end'] = [l10n.peopleEventEndAfterStart];
    }
    if (fieldErrors.isNotEmpty) {
      setState(() => _error = ValidationError(fieldErrors: fieldErrors));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await saveContactEvent(
      ref,
      contactId: widget.contactId,
      draft: ContactEventDraft(
        contactId: widget.contactId,
        title: _title.text,
        description: _description.text,
        eventType: _type,
        start: _start,
        end: _end,
        allDay: _allDay,
        location: _location.text,
      ),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.peopleEventAdded)));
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

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.peopleAddEvent, style: t.sectionTitle)),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: _errorMessageOf(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.peopleEventTitleLabel,
            controller: _title,
            autofocus: true,
            errorText: _fieldErrorOf(_error, 'title'),
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peopleDescriptionLabel,
            controller: _description,
            maxLines: 2,
          ),
          const SizedBox(height: Space.md),
          Text(l10n.peopleEventTypeLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<ContactEventType>(
            initialValue: _type,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final value in ContactEventType.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(contactEventTypeLabel(l10n, value)),
                ),
            ],
            onChanged:
                _saving ? null : (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: Space.md),
          _DateTimeField(
            label: l10n.peopleEventStartLabel,
            value: _start,
            onPickDate: () => _pickDate(start: true),
            onPickTime: () => _pickTime(start: true),
          ),
          const SizedBox(height: Space.md),
          _DateTimeField(
            label: l10n.peopleEventEndLabel,
            value: _end,
            onPickDate: () => _pickDate(start: false),
            onPickTime: () => _pickTime(start: false),
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.peopleEventLocationLabel,
            controller: _location,
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Checkbox(
                value: _allDay,
                activeColor: c.accent,
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _allDay = v ?? false),
              ),
              const SizedBox(width: Space.xs),
              Text(l10n.peopleEventAllDay, style: t.body),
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
                label: l10n.save,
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

class _AvailabilityEditor extends ConsumerStatefulWidget {
  const _AvailabilityEditor({required this.contactId});

  final String contactId;

  @override
  ConsumerState<_AvailabilityEditor> createState() =>
      _AvailabilityEditorState();
}

class _AvailabilityEditorState extends ConsumerState<_AvailabilityEditor> {
  int _weekday = 0;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 17, minute: 0);
  AvailabilityType _type = AvailabilityType.free;
  ContactEventSource _source = ContactEventSource.assumed;
  bool _saving = false;
  AppError? _error;

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null) {
      return;
    }
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final startMinutes = _start.hour * 60 + _start.minute;
    final endMinutes = _end.hour * 60 + _end.minute;
    if (startMinutes >= endMinutes) {
      setState(() {
        _error = ValidationError(
          fieldErrors: {
            'start_time': [l10n.peopleAvailabilityStartBeforeEnd],
          },
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await saveAvailabilityRule(
      ref,
      contactId: widget.contactId,
      draft: AvailabilityRuleDraft(
        contactId: widget.contactId,
        weekday: _weekday,
        startTime: _formatTimeOfDay(_start),
        endTime: _formatTimeOfDay(_end),
        availabilityType: _type,
        source: _source,
      ),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.peopleAvailabilityRuleAdded)),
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

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.peopleAddAvailabilityRule,
                  style: t.sectionTitle,
                ),
              ),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: _errorMessageOf(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          Text(l10n.peopleAvailabilityWeekdayLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<int>(
            initialValue: _weekday,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              // Saturday-first display order; values stay 0=Monday..6=Sunday.
              for (final day in const [5, 6, 0, 1, 2, 3, 4])
                DropdownMenuItem(
                  value: day,
                  child: Text(weekdayLabel(l10n, day)),
                ),
            ],
            onChanged: _saving
                ? null
                : (v) => setState(() => _weekday = v ?? _weekday),
          ),
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TimeField(
                  label: l10n.peopleAvailabilityStartLabel,
                  value: _start,
                  onPick: () => _pickTime(start: true),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _TimeField(
                  label: l10n.peopleAvailabilityEndLabel,
                  value: _end,
                  onPick: () => _pickTime(start: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Text(l10n.peopleAvailabilityTypeLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<AvailabilityType>(
            initialValue: _type,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final value in AvailabilityType.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(availabilityTypeLabel(l10n, value)),
                ),
            ],
            onChanged:
                _saving ? null : (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: Space.md),
          Text(l10n.peopleAvailabilitySourceLabel, style: t.label),
          const SizedBox(height: Space.labelGap),
          DropdownButtonFormField<ContactEventSource>(
            initialValue: _source,
            isDense: true,
            dropdownColor: c.surfaceRaised,
            style: t.body.copyWith(color: c.textPrimary),
            items: [
              for (final value in ContactEventSource.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(eventSourceLabel(l10n, value)),
                ),
            ],
            onChanged:
                _saving ? null : (v) => setState(() => _source = v ?? _source),
          ),
          const SizedBox(height: Space.lg),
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
                label: l10n.save,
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

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label, overflow: TextOverflow.ellipsis, maxLines: 1),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, Space.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: c.textPrimary,
        side: BorderSide(color: c.borderStrong),
        shape: const RoundedRectangleBorder(borderRadius: Radii.allSm),
        textStyle: t.body,
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.label),
        const SizedBox(height: Space.labelGap),
        Row(
          children: [
            Expanded(
              child: _PickerButton(
                icon: Icons.calendar_today_rounded,
                label: value == null
                    ? l10n.peopleNoDate
                    : formatAppDate(value!, locale),
                onPressed: onPick,
              ),
            ),
            if (value != null)
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.peopleClearDate,
                size: 32,
                onPressed: onClear,
              ),
          ],
        ),
      ],
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    required this.label,
    required this.value,
    required this.onPickDate,
    required this.onPickTime,
  });

  final String label;
  final DateTime value;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.label),
        const SizedBox(height: Space.labelGap),
        Row(
          children: [
            Expanded(
              child: _PickerButton(
                icon: Icons.calendar_today_rounded,
                label: formatAppDate(value, locale),
                onPressed: onPickDate,
              ),
            ),
            const SizedBox(width: Space.sm),
            _PickerButton(
              icon: Icons.schedule_rounded,
              label: formatAppTime(value, locale),
              onPressed: onPickTime,
            ),
          ],
        ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final TimeOfDay value;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.label),
        const SizedBox(height: Space.labelGap),
        SizedBox(
          width: double.infinity,
          child: _PickerButton(
            icon: Icons.schedule_rounded,
            label: _formatTimeOfDay(value),
            onPressed: onPick,
          ),
        ),
      ],
    );
  }
}

/// Direct-add from the person: task / note / transaction prefilled
/// and linked to this contact (and their area).
class _PersonDirectAdd extends ConsumerWidget {
  const _PersonDirectAdd({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final personRef = EntityRef(
        type: EntityTypes.contact, id: contact.id, title: contact.name);
    return AppPanel(
      title: l10n.hubQuickAdd,
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          AppButton(
            label: l10n.directAddTask,
            icon: Icons.add_task_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => showTaskEditor(context, ref,
                initialAreaId: contact.areaId, initialPeople: [personRef]),
          ),
          AppButton(
            label: l10n.directAddNote,
            icon: Icons.note_add_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => showDirectAddNote(context, ref,
                areaId: contact.areaId,
                contactId: contact.id,
                parentType: EntityTypes.contact,
                parentId: contact.id),
          ),
          AppButton(
            label: l10n.directAddTransaction,
            icon: Icons.account_balance_wallet_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () => showTransactionEditor(context, ref,
                initialAreaId: contact.areaId, initialPerson: personRef),
          ),
        ],
      ),
    );
  }
}
