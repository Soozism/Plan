import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../domain/relations.dart';

String entityTypeLabel(AppLocalizations l10n, String type) =>
    switch (EntityTypes.normalize(type)) {
      EntityTypes.task => l10n.entityTypeTask,
      EntityTypes.project => l10n.entityTypeProject,
      EntityTypes.projectNode => l10n.entityTypeProjectNode,
      EntityTypes.goal => l10n.entityTypeGoal,
      EntityTypes.habit => l10n.entityTypeHabit,
      EntityTypes.contact => l10n.entityTypeContact,
      EntityTypes.note => l10n.entityTypeNote,
      EntityTypes.event => l10n.entityTypeEvent,
      EntityTypes.transaction => l10n.entityTypeTransaction,
      EntityTypes.account => l10n.areasAccounts,
      EntityTypes.budget => l10n.areasBudgets,
      EntityTypes.envelope => l10n.areasEnvelopes,
      EntityTypes.area => l10n.entityTypeArea,
      EntityTypes.tag => l10n.entityTypeTag,
      _ => type,
    };

IconData entityTypeIcon(String type) => switch (EntityTypes.normalize(type)) {
      EntityTypes.task => Icons.check_circle_outline_rounded,
      EntityTypes.project => Icons.account_tree_outlined,
      EntityTypes.projectNode => Icons.account_tree_rounded,
      EntityTypes.goal => Icons.flag_outlined,
      EntityTypes.habit => Icons.repeat_rounded,
      EntityTypes.contact => Icons.person_outline_rounded,
      EntityTypes.note => Icons.sticky_note_2_outlined,
      EntityTypes.event => Icons.event_outlined,
      EntityTypes.transaction => Icons.account_balance_wallet_outlined,
      EntityTypes.account => Icons.account_balance_outlined,
      EntityTypes.budget => Icons.pie_chart_outline_rounded,
      EntityTypes.envelope => Icons.mail_outline_rounded,
      EntityTypes.area => Icons.dashboard_customize_outlined,
      EntityTypes.tag => Icons.label_outline_rounded,
      _ => Icons.link_rounded,
    };

String relationTypeLabel(AppLocalizations l10n, RelationType type) =>
    switch (type) {
      RelationType.belongsTo => l10n.relationBelongsTo,
      RelationType.blocks => l10n.relationBlocks,
      RelationType.related => l10n.relationRelated,
      RelationType.mentions => l10n.relationMentions,
      RelationType.waitingOn => l10n.relationWaitingOn,
      RelationType.funds => l10n.relationFunds,
      RelationType.serves => l10n.relationServes,
      RelationType.involves => l10n.relationInvolves,
    };

/// Parses `#RRGGBB` / `RRGGBB` area/tag colors; null when unusable.
Color? parseHexColor(String raw) {
  final hex = raw.trim().replaceFirst('#', '');
  if (hex.length != 6) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}

String colorToHex(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Palette offered by the area editor (also the fallback dot colors).
const List<Color> areaPalette = [
  Color(0xFF0C5F56),
  Color(0xFF2456A6),
  Color(0xFFB45309),
  Color(0xFF6D4A7A),
  Color(0xFFA63A50),
  Color(0xFF5F7028),
  Color(0xFF9A5B3C),
  Color(0xFF0E7C86),
  Color(0xFFA63A50),
  Color(0xFF55606E),
];

/// Icon choices offered by the area editor; stored as a stable wire
/// string on the area (`icon` field), unknown values fall back.
const List<(String, IconData)> areaIconChoices = [
  ('dashboard', Icons.dashboard_customize_outlined),
  ('work', Icons.work_outline_rounded),
  ('health', Icons.favorite_outline_rounded),
  ('home', Icons.home_outlined),
  ('school', Icons.school_outlined),
  ('money', Icons.account_balance_wallet_outlined),
  ('people', Icons.people_outline_rounded),
  ('flight', Icons.flight_takeoff_rounded),
  ('fitness', Icons.fitness_center_rounded),
  ('book', Icons.menu_book_outlined),
  ('code', Icons.code_rounded),
  ('star', Icons.star_outline_rounded),
];

IconData areaIconData(String? icon) {
  for (final (wire, data) in areaIconChoices) {
    if (wire == icon) return data;
  }
  return Icons.dashboard_customize_outlined;
}
