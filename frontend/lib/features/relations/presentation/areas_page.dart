import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/motif.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../phase3/presentation/phase3_sections.dart';
import '../domain/relations.dart';
import 'area_room_page.dart';
import 'area_widgets.dart';
import 'related_panel.dart';
import 'relations_labels.dart';
import 'relations_providers.dart';

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

List<Area> _sortedAreas(List<Area> data) => List.of(data)
  ..sort((a, b) {
    if (a.archived != b.archived) return a.archived ? 1 : -1;
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
  });

/// Areas list / manage page. Areas are entirely user-defined: there
/// are no seeded defaults, so a fresh account sees an inviting empty
/// state (examples only ever appear as form hint text).
class AreasPage extends ConsumerWidget {
  const AreasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final areas = ref.watch(areasProvider);
    final known = areas.value;
    final isEmpty = known != null && known.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.areasTitle,
          subtitle: l10n.areasSubtitle,
          // Empty state carries the single primary CTA; a second
          // identical header action would compete with it.
          actions: isEmpty
              ? null
              : [
                  AppButton(
                    label: l10n.areasNew,
                    icon: Icons.add_rounded,
                    onPressed: () => showAreaEditor(context, ref),
                  ),
                ],
        ),
        if (!isEmpty) ...[
          const SizedBox(height: Space.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 1000) {
                return const AreaBalancePanel();
              }
              return const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: AreaBalancePanel()),
                  SizedBox(width: Space.lg),
                  Expanded(flex: 2, child: StandingKpiSection()),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: Space.lg),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(areasProvider);
              try {
                await ref.read(areasProvider.future);
              } on Object {
                // AsyncRegion renders the failure.
              }
            },
            child: AsyncRegion<List<Area>>(
              value: areas,
              loading: const SkeletonRows(rows: 5),
              isEmpty: (data) => data.isEmpty,
              empty: EmptyState(
                icon: Icons.dashboard_customize_outlined,
                title: l10n.areasEmptyTitle,
                body: l10n.areasEmptyBody,
                action: AppButton(
                  label: l10n.areaCreateFirst,
                  icon: Icons.add_rounded,
                  onPressed: () => showAreaEditor(context, ref),
                ),
              ),
              onRetry: () => ref.invalidate(areasProvider),
              builder: (data) {
                final sorted = _sortedAreas(data);
                return LayoutBuilder(builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 1100
                      ? 3
                      : constraints.maxWidth >= 680
                          ? 2
                          : 1;
                  final width =
                      (constraints.maxWidth - Space.lg * (cols - 1)) / cols;
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Wrap(
                      spacing: Space.lg,
                      runSpacing: Space.lg,
                      children: [
                        for (var i = 0; i < sorted.length; i++)
                          SizedBox(
                            width: width,
                            child: _AreaCard(
                              area: sorted[i],
                              canMoveUp: i > 0 && !sorted[i].archived,
                              canMoveDown: i < sorted.length - 1 &&
                                  !sorted[i + 1].archived,
                              onMove: (dir) =>
                                  _moveArea(context, ref, sorted, i, dir),
                            ),
                          ),
                        SizedBox(
                          width: width,
                          child: _CreateAreaCard(
                              onTap: () => showAreaEditor(context, ref)),
                        ),
                      ],
                    ),
                  );
                });
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Swap sort orders with the neighbour (order UI).
Future<void> _moveArea(
  BuildContext context,
  WidgetRef ref,
  List<Area> sorted,
  int index,
  int direction,
) async {
  final l10n = AppLocalizations.of(context);
  final otherIndex = index + direction;
  if (otherIndex < 0 || otherIndex >= sorted.length) return;
  final a = sorted[index];
  final b = sorted[otherIndex];
  final repo = ref.read(relationsRepositoryProvider);
  // Equal orders (legacy rows) get distinct values from positions.
  final aOrder = a.sortOrder == b.sortOrder ? otherIndex : b.sortOrder;
  final bOrder = a.sortOrder == b.sortOrder ? index : a.sortOrder;
  final r1 = await repo.updateArea(a.id, {'sort_order': aOrder});
  final r2 = await repo.updateArea(b.id, {'sort_order': bOrder});
  if (!context.mounted) return;
  final error = r1.errorOrNull ?? r2.errorOrNull;
  if (error != null) {
    _snack(context, localizedErrorMessage(l10n, error));
    return;
  }
  ref.invalidate(areasProvider);
  _snack(context, l10n.areasSaved);
}

class _AreaCard extends ConsumerWidget {
  const _AreaCard({
    required this.area,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMove,
  });

  final Area area;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<int> onMove;

  Future<void> _toggleArchived(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final res = await ref.read(relationsRepositoryProvider).updateArea(
      area.id,
      {'archived': !area.archived},
    );
    if (!context.mounted) return;
    if (res.errorOrNull != null) {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
      return;
    }
    ref.invalidate(areasProvider);
    ref.invalidate(areaProvider(area.id));
    _snack(context, l10n.areasSaved);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.areasDeleteTitle, style: ctx.type.sectionTitle),
        content: Text(
          l10n.areasDeleteBody(area.name),
          style: ctx.type.bodySecondary,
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
    if (ok != true || !context.mounted) return;
    final res = await ref.read(relationsRepositoryProvider).deleteArea(area.id);
    if (!context.mounted) return;
    if (res.errorOrNull != null) {
      _snack(context, localizedErrorMessage(l10n, res.errorOrNull!));
      return;
    }
    ref.invalidate(areasProvider);
    _snack(context, l10n.areasDeleted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final jewel = c.jewelFor(area.color.isEmpty ? area.name : area.color);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        hoverColor: c.surfaceHover,
        onTap: () {
          try {
            GoRouter.of(context).push('/areas/${area.id}');
          } on Object {
            // No router in this subtree (tests).
          }
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.lg,
            Space.md,
            Space.sm,
            Space.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                  width: 3,
                  height: 64,
                  decoration:
                      BoxDecoration(color: jewel, borderRadius: Radii.allFull)),
              const SizedBox(width: Space.md),
              AreaIconDisc(area: area, size: 40),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      area.name,
                      style: t.heading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (area.description.isNotEmpty) ...[
                      const SizedBox(height: Space.xxs),
                      Text(
                        area.description,
                        style: t.bodySecondary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      children: [
                        if (area.archived)
                          AppBadge(
                            label: l10n.areasArchived,
                            tone: BadgeTone.neutral,
                          ),
                        for (final entry in area.counts.entries)
                          if (entry.value > 0)
                            AppBadge(
                              label:
                                  '${entityTypeLabel(l10n, entry.key)} ${entry.value}',
                              tone: BadgeTone.neutral,
                              icon: entityTypeIcon(entry.key),
                            ),
                        if (area.rollup != null)
                          RollupChips(rollup: area.rollup),
                      ],
                    ),
                    const SizedBox(height: Space.md),
                    Sparkline(
                      color: jewel,
                      height: 26,
                      values: area.counts.isEmpty
                          ? const [0, 0, 0, 0]
                          : area.counts.values
                              .map((v) => v.toDouble())
                              .toList(),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l10n.areasEdit,
                color: c.surfaceRaised,
                surfaceTintColor: Colors.transparent,
                position: PopupMenuPosition.under,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      showAreaEditor(context, ref, area: area);
                    case 'archive':
                      _toggleArchived(context, ref);
                    case 'delete':
                      _delete(context, ref);
                    case 'up':
                      onMove(-1);
                    case 'down':
                      onMove(1);
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(value: 'edit', child: Text(l10n.areasEdit)),
                  if (canMoveUp)
                    PopupMenuItem(value: 'up', child: Text(l10n.areasMoveUp)),
                  if (canMoveDown)
                    PopupMenuItem(
                        value: 'down', child: Text(l10n.areasMoveDown)),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(
                      area.archived ? l10n.areasUnarchive : l10n.areasArchive,
                    ),
                  ),
                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Create/edit area dialog: name (example only as hint), description,
/// color palette, icon choices, order and archive toggle.
Future<void> showAreaEditor(
  BuildContext context,
  WidgetRef ref, {
  Area? area,
}) async {
  final l10n = AppLocalizations.of(context);
  final nameController = TextEditingController(text: area?.name ?? '');
  final descriptionController =
      TextEditingController(text: area?.description ?? '');
  final orderController =
      TextEditingController(text: (area?.sortOrder ?? 0).toString());
  var color = parseHexColor(area?.color ?? '') ?? areaPalette.first;
  var icon = (area?.icon.isNotEmpty ?? false) ? area!.icon : 'dashboard';
  var archived = area?.archived ?? false;
  var saving = false;
  String? error;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final c = ctx.colors;
        final t = ctx.type;
        Future<void> save() async {
          final name = nameController.text.trim();
          if (name.isEmpty || saving) return;
          setState(() {
            saving = true;
            error = null;
          });
          final repo = ref.read(relationsRepositoryProvider);
          final draft = Area(
            id: area?.id ?? '',
            name: name,
            color: colorToHex(color),
            icon: icon,
            sortOrder: int.tryParse(orderController.text.trim()) ?? 0,
            archived: archived,
            description: descriptionController.text.trim(),
          );
          final res = area == null
              ? await repo.createArea(draft)
              : await repo.updateArea(area.id, draft.toJson());
          if (!ctx.mounted) return;
          if (res.errorOrNull != null) {
            setState(() {
              saving = false;
              error = localizedErrorMessage(l10n, res.errorOrNull!);
            });
            return;
          }
          ref.invalidate(areasProvider);
          if (area != null) {
            ref.invalidate(areaProvider(area.id));
            ref.invalidate(areaAggregateProvider(area.id));
          }
          Navigator.of(ctx).pop();
          _snack(context, area == null ? l10n.areasCreated : l10n.areasSaved);
        }

        return AlertDialog(
          backgroundColor: c.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(
            area == null ? l10n.areasNew : l10n.areasEdit,
            style: t.sectionTitle,
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    AppNotice(message: error!, tone: BadgeTone.error),
                    const SizedBox(height: Space.md),
                  ],
                  AppTextField(
                    label: l10n.areasNameLabel,
                    hint: l10n.areasNameHint,
                    controller: nameController,
                    autofocus: true,
                    onSubmitted: (_) => save(),
                  ),
                  const SizedBox(height: Space.md),
                  AppTextField(
                    label: l10n.areasDescriptionLabel,
                    controller: descriptionController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: Space.md),
                  Text(l10n.areasColorLabel, style: t.label),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      for (final swatch in areaPalette)
                        InkWell(
                          borderRadius: Radii.allFull,
                          onTap: () => setState(() => color = swatch),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: swatch,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    swatch == color ? c.textPrimary : c.border,
                                width: swatch == color ? 2.5 : 1,
                              ),
                            ),
                            child: swatch == color
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  Text(l10n.areasIconLabel, style: t.label),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      for (final (wire, data) in areaIconChoices)
                        InkWell(
                          borderRadius: Radii.allFull,
                          onTap: () => setState(() => icon = wire),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: wire == icon
                                  ? color.withValues(alpha: 0.18)
                                  : c.surfaceSunken,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: wire == icon ? color : c.border,
                                width: wire == icon ? 2 : 1,
                              ),
                            ),
                            child: Icon(data,
                                size: 18,
                                color: wire == icon ? color : c.textSecondary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: l10n.areasOrderLabel,
                          hint: l10n.areasOrderHint,
                          controller: orderController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Row(
                          children: [
                            Checkbox(
                              value: archived,
                              onChanged: (v) =>
                                  setState(() => archived = v ?? false),
                            ),
                            Flexible(
                              child: Text(l10n.areasArchive, style: t.body),
                            ),
                          ],
                        ),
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
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
            ),
            AppButton(
              label: l10n.save,
              loading: saving,
              onPressed: saving ? null : save,
            ),
          ],
        );
      },
    ),
  );
  Future<void>.delayed(const Duration(milliseconds: 400), () {
    nameController.dispose();
    descriptionController.dispose();
    orderController.dispose();
  });
}

/// Area detail: the rich room dashboard (pulse, attention, KPIs,
/// charts, lenses with direct add). See area_room_page.dart.
class AreaDetailPage extends ConsumerWidget {
  const AreaDetailPage({super.key, required this.areaId});

  final String areaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AreaRoomPage(
      areaId: areaId,
      onEdit: (area) => showAreaEditor(context, ref, area: area),
    );
  }
}

/// Dashed invitation card — always last in the areas grid.
class _CreateAreaCard extends StatelessWidget {
  const _CreateAreaCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: c.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        hoverColor: c.surfaceHover,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GirihStar(size: 40, color: c.accent.withValues(alpha: 0.5)),
              const SizedBox(height: Space.sm),
              Text(l10n.areasNew, style: t.heading),
              const SizedBox(height: Space.xs),
              Text(l10n.areasSubtitle,
                  style: t.caption,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
