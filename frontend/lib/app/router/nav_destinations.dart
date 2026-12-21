import 'package:material_ui/material_ui.dart';

import '../../app/localization/generated/app_localizations.dart';

class NavItem {
  const NavItem({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.children = const [],
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final List<NavItem> children;

  bool get hasChildren => children.isNotEmpty;
}

/// Primary navigation tree from the product spec. One definition is used by
/// the sidebar, the rail, the mobile bottom bar and the "More" sheet.
List<NavItem> buildNavItems(AppLocalizations l10n) => [
      NavItem(
        path: '/overview',
        label: l10n.navOverview,
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
      NavItem(
        path: '/planner/my-day',
        label: l10n.navPlanner,
        icon: Icons.event_note_outlined,
        selectedIcon: Icons.event_note_rounded,
        children: [
          NavItem(path: '/planner/my-day', label: l10n.navMyDay, icon: Icons.wb_sunny_outlined, selectedIcon: Icons.wb_sunny_rounded),
          NavItem(path: '/planner/calendar', label: l10n.navCalendar, icon: Icons.calendar_month_outlined, selectedIcon: Icons.calendar_month_rounded),
          NavItem(path: '/planner/tasks', label: l10n.navTasks, icon: Icons.check_circle_outline_rounded, selectedIcon: Icons.check_circle_rounded),
          NavItem(path: '/planner/inbox', label: l10n.navInbox, icon: Icons.inbox_outlined, selectedIcon: Icons.inbox_rounded),
        ],
      ),
      NavItem(path: '/projects', label: l10n.navProjects, icon: Icons.account_tree_outlined, selectedIcon: Icons.account_tree_rounded),
      NavItem(path: '/people', label: l10n.navPeople, icon: Icons.group_outlined, selectedIcon: Icons.group_rounded),
      NavItem(path: '/goals', label: l10n.navGoals, icon: Icons.flag_outlined, selectedIcon: Icons.flag_rounded),
      NavItem(path: '/habits', label: l10n.navHabits, icon: Icons.check_circle_outline_rounded, selectedIcon: Icons.check_circle_rounded),
      NavItem(path: '/notes', label: l10n.navNotes, icon: Icons.sticky_note_2_outlined, selectedIcon: Icons.sticky_note_2_rounded),
      NavItem(path: '/finance', label: l10n.navFinance, icon: Icons.account_balance_wallet_outlined, selectedIcon: Icons.account_balance_wallet_rounded),
      NavItem(path: '/ai', label: l10n.navAi, icon: Icons.auto_awesome_outlined, selectedIcon: Icons.auto_awesome_rounded),
      NavItem(path: '/voice', label: l10n.navVoice, icon: Icons.mic_none_outlined, selectedIcon: Icons.mic_rounded),
      NavItem(path: '/insights', label: l10n.navInsights, icon: Icons.insights_outlined, selectedIcon: Icons.insights_rounded),
    ];

NavItem settingsNavItem(AppLocalizations l10n) => NavItem(
      path: '/settings',
      label: l10n.navSettings,
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    );

/// Mobile bottom bar shows the five highest-frequency destinations.
List<NavItem> bottomBarItems(AppLocalizations l10n) {
  final all = buildNavItems(l10n);
  NavItem find(String path) => all.firstWhere((e) => e.path == path);
  return [
    find('/overview'),
    NavItem(path: '/planner/my-day', label: l10n.navMyDay, icon: Icons.wb_sunny_outlined, selectedIcon: Icons.wb_sunny_rounded),
    NavItem(path: '/planner/tasks', label: l10n.navTasks, icon: Icons.check_circle_outline_rounded, selectedIcon: Icons.check_circle_rounded),
    find('/finance'),
  ];
}

/// True when [location] is [path] or nested beneath it.
bool isPathActive(String location, String path) {
  if (location == path) return true;
  return location.startsWith('$path/');
}
