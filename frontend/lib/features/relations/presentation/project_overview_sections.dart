import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/money.dart';
import '../domain/relations.dart';
import 'related_panel.dart';
import 'relations_providers.dart';

/// Project detail linked-view sections (feature 38): tasks, goals,
/// people, money, notes, attachments from
/// `GET /projects/projects/{id}/overview/`. Sections with no data
/// still render (honest empty state) once the overview loaded; when
/// the endpoint is unavailable the whole block hides so the existing
/// detail page keeps working.
class ProjectOverviewSections extends ConsumerWidget {
  const ProjectOverviewSections({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(projectOverviewProvider(projectId));
    return overview.when(
      loading: () => const AppPanel(child: SkeletonRows(rows: 3)),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        if (data == null) return const SizedBox.shrink();
        return _Sections(overview: data);
      },
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.overview});

  final ProjectOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final t = context.type;
    final moneyCurrency =
        overview.moneyCurrency ?? overview.rollup?.currencyCode;
    final spent = overview.moneySpent ?? overview.rollup?.spentAmount;
    final budget = overview.moneyBudget ?? overview.rollup?.budgetAmount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (overview.rollup != null) ...[
          AppPanel(
            title: l10n.areasCountsTitle,
            child: ProjectRollupSummary(
              rollup: overview.rollup,
              budgetAmount: budget,
              currencyCode: moneyCurrency,
            ),
          ),
          const SizedBox(height: Space.lg),
        ],
        _section(context, l10n.projSecTasks, overview.tasks),
        const SizedBox(height: Space.lg),
        _section(context, l10n.projSecGoals, overview.goals),
        const SizedBox(height: Space.lg),
        _section(context, l10n.projSecPeople, overview.people),
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.projSecMoney,
          child: spent == null && budget == null
              ? Text(l10n.projSecEmpty, style: t.bodySecondary)
              : Wrap(
                  spacing: Space.lg,
                  runSpacing: Space.sm,
                  children: [
                    if (spent != null)
                      _MoneyStat(
                        label: l10n.rollupSpent('').trim(),
                        value: formatMoney(
                          spent,
                          moneyCurrency,
                          locale,
                          unknown: spent,
                        ),
                      ),
                    if (budget != null)
                      _MoneyStat(
                        label: l10n.rollupBudget('').trim(),
                        value: formatMoney(
                          budget,
                          moneyCurrency,
                          locale,
                          unknown: budget,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: Space.lg),
        _section(context, l10n.projSecNotes, overview.notes),
        const SizedBox(height: Space.lg),
        AppPanel(
          title: l10n.projSecAttachments,
          flush: true,
          child: overview.attachments.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.attach_file_rounded,
                  title: l10n.projSecEmpty,
                  body: '',
                )
              : Column(
                  children: [
                    for (final item in overview.attachments)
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
                            color: context.colors.textSecondary,
                          ),
                          title: Text(
                            item.name,
                            style: t.body,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: item.createdAt == null
                              ? null
                              : Text(
                                  formatAppDate(item.createdAt!, locale),
                                  style: t.caption,
                                ),
                        ),
                      ),
                    const SizedBox(height: Space.sm),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<OverviewItem> items,
  ) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppPanel(
      title: title,
      flush: true,
      child: items.isEmpty
          ? EmptyState(
              compact: true,
              icon: Icons.link_rounded,
              title: l10n.projSecEmpty,
              body: '',
            )
          : Column(
              children: [
                for (final item in items)
                  EntityRefTile(
                    entity: EntityRef(
                      type: item.type,
                      id: item.id,
                      title: item.title,
                      subtitle: [
                        if (item.status != null && item.status!.isNotEmpty)
                          item.status!,
                        if (item.subtitle != null && item.subtitle!.isNotEmpty)
                          item.subtitle!,
                        if (item.date != null)
                          formatAppDate(item.date!, locale),
                        if (item.amount != null)
                          formatMoney(
                            item.amount,
                            item.currencyCode,
                            locale,
                            unknown: item.amount!,
                          ),
                      ].join(' · '),
                    ),
                  ),
                const SizedBox(height: Space.sm),
              ],
            ),
    );
  }
}

class _MoneyStat extends StatelessWidget {
  const _MoneyStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.caption),
        const SizedBox(height: 2),
        Text(value, style: t.numeric),
      ],
    );
  }
}
