import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../domain/relations.dart';
import 'relations_labels.dart';
import 'relations_providers.dart';

/// Colored area icon disc (icon + color from the area itself).
class AreaIconDisc extends StatelessWidget {
  const AreaIconDisc({super.key, required this.area, this.size = 34});

  final Area area;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.jewelFor(area.color.isEmpty ? area.name : area.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.jewelSoft(color),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(areaIconData(area.icon), size: size * 0.52, color: color),
    );
  }
}

/// Reused area filter chips for list/board pages. Selection is the
/// area id (null = all areas); the caller wires it to its controller
/// so the list request carries `?area=<id>`. Renders nothing until
/// the user has created at least one area (no seeded defaults).
class AreaFilterChips extends ConsumerWidget {
  const AreaFilterChips({
    super.key,
    required this.selectedAreaId,
    required this.onChanged,
  });

  final String? selectedAreaId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final areas = (ref.watch(areasProvider).value ?? const <Area>[])
        .where((a) => !a.archived)
        .toList()
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
      });
    if (areas.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.type;

    Widget chip({
      required String label,
      required bool selected,
      required VoidCallback onTap,
      Color? dot,
      IconData? icon,
    }) {
      return Material(
        color: selected ? c.surfaceSelected : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.allSm,
          side: BorderSide(color: selected ? c.accent : c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.xs + 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: dot, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: Space.xs),
                ],
                if (icon != null) ...[
                  Icon(icon,
                      size: 14,
                      color: selected ? c.accentText : c.textSecondary),
                  const SizedBox(width: Space.xs),
                ],
                Text(
                  label,
                  style: t.label.copyWith(
                    color: selected ? c.accentText : c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: l10n.areaFilterLabel,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(
              label: l10n.areaFilterAll,
              selected: selectedAreaId == null,
              icon: Icons.dashboard_customize_outlined,
              onTap: () => onChanged(null),
            ),
            for (final area in areas) ...[
              const SizedBox(width: Space.xs),
              chip(
                label: area.name,
                selected: selectedAreaId == area.id,
                dot: c.jewelFor(area.color.isEmpty ? area.name : area.color),
                onTap: () => onChanged(area.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
