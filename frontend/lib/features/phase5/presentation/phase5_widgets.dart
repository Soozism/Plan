import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../relations/domain/relations.dart';

/// A cited entity as a chip that navigates to the entity's page.
class CitationChip extends StatelessWidget {
  const CitationChip({super.key, required this.ref_});

  final EntityRef ref_;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final route = EntityTypes.routeFor(ref_.type, ref_.id);
    final label = ref_.title.isEmpty ? '${ref_.type} ${ref_.id}' : ref_.title;
    return ActionChip(
      avatar: Icon(_iconFor(ref_.type), size: 16),
      label: Text(label, overflow: TextOverflow.ellipsis),
      tooltip: l10n.p5OpenEntity(label),
      onPressed: route == null
          ? null
          : () {
              try {
                context.go(route);
              } on Object {
                // No router in widget tests.
              }
            },
    );
  }

  static IconData _iconFor(String type) =>
      switch (EntityTypes.normalize(type)) {
        EntityTypes.task => Icons.check_circle_outline_rounded,
        EntityTypes.project => Icons.account_tree_outlined,
        EntityTypes.goal => Icons.flag_outlined,
        EntityTypes.habit => Icons.repeat_rounded,
        EntityTypes.contact => Icons.person_outline_rounded,
        EntityTypes.note => Icons.sticky_note_2_outlined,
        EntityTypes.event => Icons.event_outlined,
        EntityTypes.transaction => Icons.payments_outlined,
        EntityTypes.area => Icons.dashboard_customize_outlined,
        _ => Icons.link_rounded,
      };
}

class CitationChips extends StatelessWidget {
  const CitationChips({super.key, required this.citations, this.label});

  final List<EntityRef> citations;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (citations.isEmpty) return const SizedBox.shrink();
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: t.caption.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: Space.xs),
        ],
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          children: [for (final c in citations) CitationChip(ref_: c)],
        ),
      ],
    );
  }
}

/// Honest engine banner: local rule-based vs provider-pending.
class AgentModeBanner extends StatelessWidget {
  const AgentModeBanner({
    super.key,
    required this.isLocal,
    required this.isPending,
    this.pendingReason = '',
    this.provider = '',
  });

  final bool isLocal;
  final bool isPending;
  final String pendingReason;
  final String provider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (isPending) {
      return AppNotice(
        message: l10n
            .p5ModePending(pendingReason.isEmpty ? provider : pendingReason),
        tone: BadgeTone.warning,
      );
    }
    if (isLocal) {
      return AppNotice(message: l10n.p5ModeLocal, tone: BadgeTone.info);
    }
    return const SizedBox.shrink();
  }
}
