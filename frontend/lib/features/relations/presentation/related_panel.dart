import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../domain/relations.dart';
import 'entity_picker.dart';
import 'relations_labels.dart';
import 'relations_providers.dart';

/// Navigates to an entity's page when it has one. Safe outside a
/// GoRouter (widget tests): silently does nothing.
void openEntity(BuildContext context, EntityRef ref_) {
  final route = EntityTypes.routeFor(ref_.type, ref_.id);
  if (route == null) return;
  try {
    GoRouter.of(context).push(route);
  } on Object {
    // No router in this subtree.
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirm(BuildContext context, String title, String body) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(title, style: ctx.type.sectionTitle),
      content: Text(body, style: ctx.type.bodySecondary),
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
  return ok == true;
}

/// One entity row (icon, title, type/subtitle), tappable to its page.
class EntityRefTile extends StatelessWidget {
  const EntityRefTile({
    super.key,
    required this.entity,
    this.trailing,
    this.badge,
  });

  final EntityRef entity;
  final Widget? trailing;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
        leading: Icon(
          entityTypeIcon(entity.type),
          size: 18,
          color: c.textSecondary,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                entity.title.isEmpty
                    ? entityTypeLabel(l10n, entity.type)
                    : entity.title,
                style: t.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: Space.sm),
              AppBadge(label: badge!, tone: BadgeTone.accent),
            ],
          ],
        ),
        subtitle: Text(
          [
            entityTypeLabel(l10n, entity.type),
            if (entity.subtitle != null && entity.subtitle!.isNotEmpty)
              entity.subtitle!,
          ].join(' · '),
          style: t.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: trailing,
        onTap: () => openEntity(context, entity),
      ),
    );
  }
}

/// Related panel: outgoing/incoming typed links grouped, add-link
/// dialog (entity picker + relation type), delete link.
class RelatedPanel extends ConsumerWidget {
  const RelatedPanel({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final String entityType;
  final String entityId;

  EntityKey get _key => (entityType, entityId);

  Future<void> _addLink(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final added = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _AddLinkDialog(entityType: entityType, entityId: entityId),
    );
    if (added == true && context.mounted) {
      ref.invalidate(linksProvider(_key));
      _snack(context, l10n.relationsAdded);
    }
  }

  Future<void> _deleteLink(
    BuildContext context,
    WidgetRef ref,
    EntityLink link,
  ) async {
    final l10n = AppLocalizations.of(context);
    final other = link.otherEnd(entityType, entityId);
    final ok = await _confirm(
      context,
      l10n.relationsDeleteTitle,
      l10n.relationsDeleteBody(other.title),
    );
    if (!ok || !context.mounted) return;
    final res = await ref.read(relationsRepositoryProvider).deleteLink(link.id);
    if (!context.mounted) return;
    if (res.errorOrNull != null) {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
      return;
    }
    ref.invalidate(linksProvider(_key));
    _snack(context, l10n.relationsDeleted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final links = ref.watch(linksProvider(_key));
    return AppPanel(
      title: l10n.relationsTitle,
      flush: true,
      actions: [
        AppIconButton(
          icon: Icons.add_link_rounded,
          tooltip: l10n.relationsAdd,
          onPressed: () => _addLink(context, ref),
        ),
      ],
      child: AsyncRegion<LinksBundle>(
        value: links,
        loading: const Padding(
          padding: EdgeInsets.all(Space.lg),
          child: SkeletonRows(rows: 3),
        ),
        isEmpty: (data) => data.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.link_rounded,
          title: l10n.relationsEmpty,
          body: l10n.relationsEmptyBody,
          action: AppButton(
            label: l10n.relationsAdd,
            icon: Icons.add_rounded,
            onPressed: () => _addLink(context, ref),
          ),
        ),
        onRetry: () => ref.invalidate(linksProvider(_key)),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.outgoing.isNotEmpty) ...[
              _GroupHeader(label: l10n.relationsOutgoing),
              for (final link in data.outgoing)
                EntityRefTile(
                  entity: link.otherEnd(entityType, entityId),
                  badge: relationTypeLabel(l10n, link.relationType),
                  trailing: AppIconButton(
                    icon: Icons.link_off_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: () => _deleteLink(context, ref, link),
                  ),
                ),
            ],
            if (data.incoming.isNotEmpty) ...[
              _GroupHeader(label: l10n.relationsIncoming),
              for (final link in data.incoming)
                EntityRefTile(
                  entity: link.otherEnd(entityType, entityId),
                  badge: relationTypeLabel(l10n, link.relationType),
                  trailing: AppIconButton(
                    icon: Icons.link_off_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: () => _deleteLink(context, ref, link),
                  ),
                ),
            ],
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.lg,
        Space.md,
        Space.lg,
        Space.xs,
      ),
      child: Text(label, style: context.type.label),
    );
  }
}

class _AddLinkDialog extends ConsumerStatefulWidget {
  const _AddLinkDialog({required this.entityType, required this.entityId});

  final String entityType;
  final String entityId;

  @override
  ConsumerState<_AddLinkDialog> createState() => _AddLinkDialogState();
}

class _AddLinkDialogState extends ConsumerState<_AddLinkDialog> {
  EntityRef? _target;
  RelationType _relation = RelationType.related;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final target = _target;
    if (target == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await ref.read(relationsRepositoryProvider).createLink(
          sourceType: widget.entityType,
          sourceId: widget.entityId,
          targetType: target.type,
          targetId: target.id,
          relationType: _relation,
        );
    if (!mounted) return;
    if (res.errorOrNull != null) {
      setState(() {
        _saving = false;
        _error = localizedErrorMessage(
          AppLocalizations.of(context),
          res.errorOrNull!,
        );
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return AlertDialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(l10n.relationsAdd, style: t.sectionTitle),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                AppNotice(message: _error!, tone: BadgeTone.error),
                const SizedBox(height: Space.md),
              ],
              Text(l10n.relationsPickEntity, style: t.label),
              const SizedBox(height: Space.xs),
              EntityPicker(
                excludeKey: '${widget.entityType}:${widget.entityId}',
                onChanged: (value) => setState(
                  () => _target = value.isEmpty ? null : value.first,
                ),
              ),
              const SizedBox(height: Space.md),
              Text(l10n.relationTypeLabel, style: t.label),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  for (final type in RelationType.values)
                    ChoiceChip(
                      label: Text(relationTypeLabel(l10n, type)),
                      selected: _relation == type,
                      onSelected: (_) => setState(() => _relation = type),
                      backgroundColor: c.surface,
                      selectedColor: c.accentSubtle,
                      side: BorderSide(color: c.border),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton(
          label: l10n.relationsAdd,
          loading: _saving,
          onPressed: _target == null || _saving ? null : _save,
        ),
      ],
    );
  }
}

/// `[[mention]]` backlinks with snippet.
class BacklinksPanel extends ConsumerWidget {
  const BacklinksPanel({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final String entityType;
  final String entityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final key = (entityType, entityId);
    final backlinks = ref.watch(backlinksProvider(key));
    return AppPanel(
      title: l10n.backlinksTitle,
      flush: true,
      child: AsyncRegion<List<Backlink>>(
        value: backlinks,
        loading: const Padding(
          padding: EdgeInsets.all(Space.lg),
          child: SkeletonRows(rows: 2),
        ),
        isEmpty: (data) => data.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.alternate_email_rounded,
          title: l10n.backlinksEmpty,
          body: '',
        ),
        onRetry: () => ref.invalidate(backlinksProvider(key)),
        builder: (data) => Column(
          children: [
            for (final backlink in data)
              EntityRefTile(
                entity: EntityRef(
                  type: backlink.sourceType,
                  id: backlink.sourceId,
                  title: backlink.sourceTitle,
                  subtitle: backlink.snippet,
                ),
              ),
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
  }
}

/// Per-entity activity timeline, or the global feed when
/// [entityType]/[entityId] are null. Dates are Jalali in both locales.
class ActivityTimeline extends ConsumerWidget {
  const ActivityTimeline({
    super.key,
    this.entityType,
    this.entityId,
    this.limit = 20,
  });

  final String? entityType;
  final String? entityId;
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final key = (entityType != null && entityId != null)
        ? (entityType!, entityId!)
        : null;
    final activity = ref.watch(activityProvider(key));
    final c = context.colors;
    final t = context.type;
    return AppPanel(
      title: key == null ? l10n.activityGlobalTitle : l10n.activityTitle,
      flush: true,
      child: AsyncRegion<List<ActivityItem>>(
        value: activity,
        loading: const Padding(
          padding: EdgeInsets.all(Space.lg),
          child: SkeletonRows(rows: 3),
        ),
        isEmpty: (data) => data.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.timeline_rounded,
          title: l10n.activityEmpty,
          body: '',
        ),
        onRetry: () => ref.invalidate(activityProvider(key)),
        builder: (data) => Column(
          children: [
            for (final item in data.take(limit))
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.lg,
                  ),
                  leading: Icon(
                    entityTypeIcon(item.entityType),
                    size: 18,
                    color: c.textSecondary,
                  ),
                  title: Text(
                    [
                      if (item.verb.isNotEmpty) item.verb.replaceAll('_', ' '),
                      if (item.title.isNotEmpty) item.title,
                    ].join(' · '),
                    style: t.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (item.detail.isNotEmpty) item.detail,
                      if (item.createdAt != null)
                        formatAppDateTime(item.createdAt!, locale),
                    ].join(' · '),
                    style: t.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => openEntity(context, item.entity),
                ),
              ),
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
  }
}

/// Attachments section (feature 13): list + remove. Upload needs a
/// file picker and is deferred to integration.
class AttachmentsPanel extends ConsumerWidget {
  const AttachmentsPanel({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final String entityType;
  final String entityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final key = (entityType, entityId);
    final attachments = ref.watch(attachmentsProvider(key));
    final c = context.colors;
    final t = context.type;
    return AppPanel(
      title: l10n.attachmentsTitle,
      flush: true,
      child: AsyncRegion<List<AttachmentItem>>(
        value: attachments,
        loading: const Padding(
          padding: EdgeInsets.all(Space.lg),
          child: SkeletonRows(rows: 2),
        ),
        isEmpty: (data) => data.isEmpty,
        empty: EmptyState(
          compact: true,
          icon: Icons.attach_file_rounded,
          title: l10n.attachmentsEmpty,
          body: '',
        ),
        onRetry: () => ref.invalidate(attachmentsProvider(key)),
        builder: (data) => Column(
          children: [
            for (final item in data)
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.lg,
                  ),
                  leading: Icon(
                    Icons.attach_file_rounded,
                    size: 18,
                    color: c.textSecondary,
                  ),
                  title: Text(
                    item.name,
                    style: t.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (item.sizeBytes != null) _formatBytes(item.sizeBytes!),
                      if (item.createdAt != null)
                        formatAppDate(item.createdAt!, locale),
                    ].join(' · '),
                    style: t.caption,
                  ),
                  trailing: AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.delete,
                    danger: true,
                    onPressed: () async {
                      final ok = await _confirm(
                        context,
                        l10n.delete,
                        item.name,
                      );
                      if (!ok || !context.mounted) return;
                      final res = await ref
                          .read(relationsRepositoryProvider)
                          .deleteAttachment(item.id);
                      if (!context.mounted) return;
                      if (res.errorOrNull != null) {
                        _snack(
                          context,
                          localizedErrorMessage(l10n, res.errorOrNull!),
                        );
                        return;
                      }
                      ref.invalidate(attachmentsProvider(key));
                      _snack(context, l10n.attachmentsDeleted);
                    },
                  ),
                ),
              ),
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// The standard relations stack for a detail page: related links,
/// backlinks, attachments, activity timeline.
class RelationsSection extends StatelessWidget {
  const RelationsSection({
    super.key,
    required this.entityType,
    required this.entityId,
    this.showAttachments = true,
  });

  final String entityType;
  final String entityId;
  final bool showAttachments;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RelatedPanel(entityType: entityType, entityId: entityId),
        const SizedBox(height: Space.lg),
        LocalGraphPanel(entityType: entityType, entityId: entityId),
        const SizedBox(height: Space.lg),
        BacklinksPanel(entityType: entityType, entityId: entityId),
        if (showAttachments) ...[
          const SizedBox(height: Space.lg),
          AttachmentsPanel(entityType: entityType, entityId: entityId),
        ],
        const SizedBox(height: Space.lg),
        ActivityTimeline(entityType: entityType, entityId: entityId),
      ],
    );
  }
}

/// Area chip for cards; resolves name/color from the areas list when
/// the entity payload only carried `area_id`.
class AreaChip extends ConsumerWidget {
  const AreaChip({
    super.key,
    required this.areaId,
    this.areaName,
    this.areaColor,
  });

  final String? areaId;
  final String? areaName;
  final String? areaColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (areaId == null || areaId!.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.type;
    var name = areaName;
    var color = parseHexColor(areaColor ?? '');
    if (name == null || color == null) {
      final areas = ref.watch(areasProvider).value ?? const <Area>[];
      for (final area in areas) {
        if (area.id == areaId) {
          name ??= area.name;
          color ??= parseHexColor(area.color);
        }
      }
    }
    final dot = color ?? c.accent;
    return Material(
      color: c.surfaceSunken,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allFull),
      child: InkWell(
        borderRadius: Radii.allFull,
        onTap: () => openEntity(
          context,
          EntityRef(type: EntityTypes.area, id: areaId!, title: name ?? ''),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                name ?? AppLocalizations.of(context).areaLabel,
                style: t.label.copyWith(fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatHours(double hours) => hours == hours.roundToDouble()
    ? hours.toInt().toString()
    : hours.toStringAsFixed(1);

/// Rollup badges for cards/detail headers. Renders nothing when the
/// payload carried no rollup.
class RollupChips extends StatelessWidget {
  const RollupChips({
    super.key,
    required this.rollup,
    this.budgetAmount,
    this.currencyCode,
  });

  final Rollup? rollup;

  /// Fallbacks from the entity itself (e.g. project budget).
  final String? budgetAmount;
  final String? currencyCode;

  @override
  Widget build(BuildContext context) {
    final r = rollup;
    if (r == null || !r.hasAny) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final currency = r.currencyCode ?? currencyCode;
    final budget = r.budgetAmount ?? budgetAmount;
    final chips = <Widget>[
      if (r.tasksTotal != null)
        AppBadge(
          label: l10n.rollupTasks(r.tasksDone ?? 0, r.tasksTotal!),
          tone: BadgeTone.success,
          icon: Icons.check_circle_outline_rounded,
        ),
      if (r.hoursLogged != null)
        AppBadge(
          label: l10n.rollupHours(_formatHours(r.hoursLogged!)),
          tone: BadgeTone.info,
          icon: Icons.schedule_rounded,
        ),
      if (r.spentAmount != null)
        AppBadge(
          label: l10n.rollupSpent(
            formatMoney(
              r.spentAmount,
              currency,
              locale,
              unknown: r.spentAmount!,
            ),
          ),
          tone: BadgeTone.warning,
          icon: Icons.account_balance_wallet_outlined,
        ),
      if (budget != null && r.spentAmount != null)
        AppBadge(
          label: l10n.rollupBudget(
            formatMoney(budget, currency, locale, unknown: budget),
          ),
          tone: BadgeTone.neutral,
        ),
      if (r.nextDeadline != null)
        AppBadge(
          label: l10n.rollupNextDeadline(
            formatAppDate(r.nextDeadline!, locale),
          ),
          tone: BadgeTone.neutral,
          icon: Icons.flag_outlined,
        ),
      if (r.krPercent != null)
        AppBadge(
          label: l10n.rollupKr(r.krPercent!.round()),
          tone: BadgeTone.accent,
        ),
      if (r.habitAdherencePercent != null)
        AppBadge(
          label: l10n.rollupAdherence(r.habitAdherencePercent!.round()),
          tone: BadgeTone.success,
        ),
      if (r.lastContactAt != null)
        AppBadge(
          label: l10n.rollupLastContact(
            formatAppDate(r.lastContactAt!, locale),
          ),
          tone: BadgeTone.neutral,
          icon: Icons.forum_outlined,
        ),
      if (r.openPromises != null && r.openPromises! > 0)
        AppBadge(
          label: l10n.rollupOpenPromises(r.openPromises!),
          tone: BadgeTone.warning,
          icon: Icons.hourglass_empty_rounded,
        ),
      if (r.linkedCount != null && r.linkedCount! > 0)
        AppBadge(
          label: l10n.rollupLinked(r.linkedCount!),
          tone: BadgeTone.neutral,
          icon: Icons.link_rounded,
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: Space.xs, runSpacing: Space.xs, children: chips);
  }
}

/// Combined progress bar (feature 39): done = solid, in-progress =
/// hatched segment after it.
class CombinedProgressBar extends StatelessWidget {
  const CombinedProgressBar({
    super.key,
    required this.doneFraction,
    this.inProgressFraction = 0,
    this.height = 8,
  });

  final double doneFraction;
  final double inProgressFraction;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = doneFraction.clamp(0.0, 1.0).toDouble();
    final inProgress = inProgressFraction.clamp(0.0, 1.0 - done).toDouble();
    return Semantics(
      label: '${(done * 100).round()}%',
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _CombinedProgressPainter(
            done: done,
            inProgress: inProgress,
            track: c.surfaceSunken,
            solid: c.accent,
            hatch: c.accent.withValues(alpha: 0.55),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _CombinedProgressPainter extends CustomPainter {
  const _CombinedProgressPainter({
    required this.done,
    required this.inProgress,
    required this.track,
    required this.solid,
    required this.hatch,
  });

  final double done;
  final double inProgress;
  final Color track;
  final Color solid;
  final Color hatch;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final full = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(full, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(full);
    final doneWidth = size.width * done;
    if (doneWidth > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, doneWidth, size.height),
        Paint()..color = solid,
      );
    }
    final hatchWidth = size.width * inProgress;
    if (hatchWidth > 0) {
      final start = doneWidth;
      canvas.drawRect(
        Rect.fromLTWH(start, 0, hatchWidth, size.height),
        Paint()..color = hatch.withValues(alpha: 0.25),
      );
      final line = Paint()
        ..color = hatch
        ..strokeWidth = 2;
      const step = 6.0;
      for (var x = start - size.height; x < start + hatchWidth; x += step) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          line,
        );
      }
      // Re-clip hatch overflow on the right edge of the segment.
      canvas.drawRect(
        Rect.fromLTWH(start + hatchWidth, 0, size.width, size.height),
        Paint()..color = track,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CombinedProgressPainter old) =>
      done != old.done || inProgress != old.inProgress || solid != old.solid;
}

/// Bar + percent + chips summary used on the project card/detail.
class ProjectRollupSummary extends StatelessWidget {
  const ProjectRollupSummary({
    super.key,
    required this.rollup,
    this.budgetAmount,
    this.currencyCode,
  });

  final Rollup? rollup;
  final String? budgetAmount;
  final String? currencyCode;

  @override
  Widget build(BuildContext context) {
    final r = rollup;
    if (r == null || !r.hasAny) return const SizedBox.shrink();
    final t = context.type;
    final done = r.doneFraction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (done != null) ...[
          Row(
            children: [
              Expanded(
                child: CombinedProgressBar(
                  doneFraction: done,
                  inProgressFraction: r.inProgressFraction,
                ),
              ),
              const SizedBox(width: Space.sm),
              Text('${(done * 100).round()}%', style: t.numeric),
            ],
          ),
          const SizedBox(height: Space.sm),
        ],
        RollupChips(
          rollup: r,
          budgetAmount: budgetAmount,
          currencyCode: currencyCode,
        ),
      ],
    );
  }
}
