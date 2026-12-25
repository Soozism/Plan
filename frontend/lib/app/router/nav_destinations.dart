import 'package:material_ui/material_ui.dart';

import '../../app/localization/generated/app_localizations.dart';

class NavItem {
  const NavItem({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.children = const [],
    this.group,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final List<NavItem> children;

  /// Sidebar section heading this item belongs to (top level only).
  final String? group;

  bool get hasChildren => children.isNotEmpty;
}

/// Primary navigation tree from the product spec. One definition is used by
/// the sidebar, the rail, the mobile bottom bar and the "More" sheet.
List<NavItem> _allNavItems(AppLocalizations l10n) => [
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
          NavItem(
            path: '/planner/my-day',
            label: l10n.navMyDay,
            icon: Icons.wb_sunny_outlined,
            selectedIcon: Icons.wb_sunny_rounded,
          ),
          NavItem(
            path: '/planner/calendar',
            label: l10n.navCalendar,
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
          ),
          NavItem(
            path: '/planner/tasks',
            label: l10n.navTasks,
            icon: Icons.check_circle_outline_rounded,
            selectedIcon: Icons.check_circle_rounded,
          ),
          NavItem(
            path: '/planner/inbox',
            label: l10n.navInbox,
            icon: Icons.inbox_outlined,
            selectedIcon: Icons.inbox_rounded,
          ),
          NavItem(
            path: '/planner/week',
            label: l10n.navWeekBoard,
            icon: Icons.view_column_outlined,
            selectedIcon: Icons.view_column_rounded,
          ),
          NavItem(
            path: '/planner/gantt',
            label: l10n.p3Gantt,
            icon: Icons.view_timeline_outlined,
            selectedIcon: Icons.view_timeline_rounded,
          ),
          NavItem(
            path: '/planner/hourly',
            label: l10n.p3Hourly,
            icon: Icons.schedule_outlined,
            selectedIcon: Icons.schedule_rounded,
          ),
          NavItem(
            path: '/planner/daily',
            label: l10n.p3NavDaily,
            icon: Icons.today_outlined,
            selectedIcon: Icons.today_rounded,
          ),
          NavItem(
            path: '/planner/ritual',
            label: l10n.p3NavRitual,
            icon: Icons.wb_sunny_outlined,
            selectedIcon: Icons.wb_sunny_rounded,
          ),
          NavItem(
            path: '/planner/schedule',
            label: l10n.p3NavSchedule,
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome_rounded,
          ),
          NavItem(
            path: '/planner/workload',
            label: l10n.p3NavWorkload,
            icon: Icons.battery_charging_full_outlined,
            selectedIcon: Icons.battery_charging_full_rounded,
          ),
          NavItem(
            path: '/planner/estimate-bias',
            label: l10n.p4NavEstimateBias,
            icon: Icons.balance_outlined,
            selectedIcon: Icons.balance_rounded,
          ),
          NavItem(
            path: '/capture',
            label: l10n.p3NavCapture,
            icon: Icons.bolt_outlined,
            selectedIcon: Icons.bolt_rounded,
          ),
        ],
      ),
      NavItem(
        path: '/weekly-review',
        label: l10n.navWeeklyReview,
        icon: Icons.rate_review_outlined,
        selectedIcon: Icons.rate_review_rounded,
      ),
      NavItem(
        path: '/areas',
        label: l10n.navAreas,
        icon: Icons.dashboard_customize_outlined,
        selectedIcon: Icons.dashboard_customize_rounded,
      ),
      NavItem(
        path: '/projects',
        label: l10n.navProjects,
        icon: Icons.account_tree_outlined,
        selectedIcon: Icons.account_tree_rounded,
      ),
      NavItem(
        path: '/people',
        label: l10n.navPeople,
        icon: Icons.group_outlined,
        selectedIcon: Icons.group_rounded,
      ),
      NavItem(
        path: '/goals',
        label: l10n.navGoals,
        icon: Icons.flag_outlined,
        selectedIcon: Icons.flag_rounded,
      ),
      NavItem(
        path: '/habits',
        label: l10n.navHabits,
        icon: Icons.check_circle_outline_rounded,
        selectedIcon: Icons.check_circle_rounded,
      ),
      NavItem(
        path: '/notes',
        label: l10n.navNotes,
        icon: Icons.sticky_note_2_outlined,
        selectedIcon: Icons.sticky_note_2_rounded,
      ),
      NavItem(
        path: '/finance',
        label: l10n.navFinance,
        icon: Icons.account_balance_wallet_outlined,
        selectedIcon: Icons.account_balance_wallet_rounded,
      ),
      NavItem(
        path: '/ai',
        label: l10n.navAi,
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome_rounded,
        children: [
          NavItem(
            path: '/ai/day-plan',
            label: l10n.p5NavDayPlan,
            icon: Icons.today_outlined,
            selectedIcon: Icons.today_rounded,
          ),
          NavItem(
            path: '/ai/weekly-review',
            label: l10n.p5NavWeeklyNarrative,
            icon: Icons.rate_review_outlined,
            selectedIcon: Icons.rate_review_rounded,
          ),
          NavItem(
            path: '/ai/approvals',
            label: l10n.p5NavApprovals,
            icon: Icons.fact_check_outlined,
            selectedIcon: Icons.fact_check_rounded,
          ),
        ],
      ),
      NavItem(
        path: '/export',
        label: l10n.p6NavExport,
        icon: Icons.download_outlined,
        selectedIcon: Icons.download_rounded,
      ),
      NavItem(
        path: '/voice',
        label: l10n.navVoice,
        icon: Icons.mic_none_outlined,
        selectedIcon: Icons.mic_rounded,
      ),
      NavItem(
        path: '/canvas',
        label: l10n.p4NavCanvas,
        icon: Icons.dashboard_customize_outlined,
        selectedIcon: Icons.dashboard_customize_rounded,
      ),
      NavItem(
        path: '/automation',
        label: l10n.p4NavAutomation,
        icon: Icons.bolt_outlined,
        selectedIcon: Icons.bolt_rounded,
      ),
      NavItem(
        path: '/notifications',
        label: l10n.p4NavNotifications,
        icon: Icons.notifications_none_rounded,
        selectedIcon: Icons.notifications_rounded,
      ),
      NavItem(
        path: '/insights',
        label: l10n.navInsights,
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights_rounded,
      ),
    ];

/// Primary navigation, grouped for scanning (Nielsen: recognition over
/// recall). Duplicates of header affordances (notifications bell,
/// quick-capture) live in [secondaryNavItems] for the More sheet only,
/// so every route stays reachable without two competing entries.
List<NavItem> buildNavItems(AppLocalizations l10n) {
  final all = {for (final i in _allNavItems(l10n)) i.path: i};
  NavItem grouped(String path, String group) {
    final i = all[path]!;
    return NavItem(
      path: i.path,
      label: i.label,
      icon: i.icon,
      selectedIcon: i.selectedIcon,
      group: group,
      children: [
        for (final ch in i.children)
          if (ch.path != '/capture' && ch.path != '/planner/estimate-bias') ch,
      ],
    );
  }

  return [
    grouped('/overview', l10n.navGroupToday),
    grouped('/planner/my-day', l10n.navGroupToday),
    grouped('/weekly-review', l10n.navGroupToday),
    grouped('/areas', l10n.navGroupWork),
    grouped('/projects', l10n.navGroupWork),
    grouped('/goals', l10n.navGroupWork),
    grouped('/habits', l10n.navGroupLife),
    grouped('/people', l10n.navGroupLife),
    grouped('/notes', l10n.navGroupLife),
    grouped('/canvas', l10n.navGroupLife),
    grouped('/finance', l10n.navGroupMoney),
    grouped('/insights', l10n.navGroupTools),
    grouped('/ai', l10n.navGroupTools),
    grouped('/voice', l10n.navGroupTools),
    grouped('/automation', l10n.navGroupTools),
    grouped('/export', l10n.navGroupTools),
  ];
}

/// Reachable from the More sheet / search, not the primary sidebar.
List<NavItem> secondaryNavItems(AppLocalizations l10n) => [
      NavItem(
        path: '/notifications',
        label: l10n.p4NavNotifications,
        icon: Icons.notifications_none_rounded,
        selectedIcon: Icons.notifications_rounded,
        group: l10n.navGroupTools,
      ),
      NavItem(
        path: '/capture',
        label: l10n.p3NavCapture,
        icon: Icons.bolt_outlined,
        selectedIcon: Icons.bolt_rounded,
        group: l10n.navGroupToday,
      ),
      NavItem(
        path: '/planner/estimate-bias',
        label: l10n.p4NavEstimateBias,
        icon: Icons.balance_outlined,
        selectedIcon: Icons.balance_rounded,
        group: l10n.navGroupTools,
      ),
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
    NavItem(
      path: '/planner/my-day',
      label: l10n.navMyDay,
      icon: Icons.wb_sunny_outlined,
      selectedIcon: Icons.wb_sunny_rounded,
    ),
    NavItem(
      path: '/planner/tasks',
      label: l10n.navTasks,
      icon: Icons.check_circle_outline_rounded,
      selectedIcon: Icons.check_circle_rounded,
    ),
    find('/finance'),
  ];
}

/// True when [location] is [path] or nested beneath it.
bool isPathActive(String location, String path) {
  if (location == path) return true;
  return location.startsWith('$path/');
}
