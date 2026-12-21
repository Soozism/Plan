import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/generated/app_localizations.dart';
import '../../app/widgets/global_actions.dart';
import '../../core/design_system/components/buttons.dart';
import '../../core/design_system/components/surfaces.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/auth_controller.dart';
import 'nav_destinations.dart';

/// The one application shell for every authenticated screen.
/// Desktop/large: persistent sidebar (collapsible). Medium: 72px rail + drawer.
/// Compact: compact header, bottom navigation, fixed Quick Capture FAB.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wc = Breakpoints.of(width);
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final location = GoRouterState.of(context).uri.path;

    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => showGlobalSearch(context, ref),
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => showGlobalSearch(context, ref),
      const SingleActivator(LogicalKeyboardKey.keyJ, control: true): () => showQuickCapture(context, ref),
      const SingleActivator(LogicalKeyboardKey.keyJ, meta: true): () => showQuickCapture(context, ref),
    };

    final content = Expanded(
      child: Column(
        children: [
          _Header(
            compact: wc.isCompact,
            showSidebarToggle: wc.isMedium,
            onToggleSidebar: () => _scaffoldKey.currentState?.openDrawer(),
            location: location,
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(wc.gutter),
              child: Align(
                alignment: AlignmentDirectional.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final body = switch (wc) {
      WindowClass.compact => content,
      WindowClass.medium => Row(
          children: [
            _Rail(location: location),
            VerticalDivider(width: 1, thickness: 1, color: c.border),
            content,
          ],
        ),
      WindowClass.expanded || WindowClass.large => Row(
          children: [
            _Sidebar(
              location: location,
              collapsed: _collapsed,
              onToggle: () => setState(() => _collapsed = !_collapsed),
            ),
            VerticalDivider(width: 1, thickness: 1, color: c.border),
            content,
          ],
        ),
    };

    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: c.canvas,
          drawer: wc.isMedium ? const Drawer(child: SafeArea(child: _DrawerNav())) : null,
          body: SafeArea(child: body),
          bottomNavigationBar: wc.isCompact ? const _CompactBottomBar() : null,
          floatingActionButton: wc.isCompact
              ? FloatingActionButton(
                  tooltip: l10n.quickCapture,
                  backgroundColor: c.accent,
                  foregroundColor: Colors.white,
                  shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
                  onPressed: () => showQuickCapture(context, ref),
                  child: const Icon(Icons.add_rounded),
                )
              : null,
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.compact,
    required this.showSidebarToggle,
    required this.onToggleSidebar,
    required this.location,
  });

  final bool compact;
  final bool showSidebarToggle;
  final VoidCallback onToggleSidebar;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final auth = ref.watch(authControllerProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;

    final title = _titleForLocation(l10n, location);

    return Container(
      height: Space.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          if (showSidebarToggle)
            AppIconButton(icon: Icons.menu_rounded, tooltip: l10n.openNavigation, onPressed: onToggleSidebar),
          if (compact) ...[
            const _BrandMark(size: 24),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(title, style: t.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ] else
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: _SearchTrigger(l10n: l10n),
                ),
              ),
            ),
          if (compact)
            AppIconButton(
              icon: Icons.search_rounded,
              tooltip: l10n.searchPlaceholder,
              onPressed: () => showGlobalSearch(context, ref),
            )
          else ...[
            AppButton(
              label: l10n.quickCapture,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => showQuickCapture(context, ref),
            ),
            const SizedBox(width: Space.sm),
          ],
          AppIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: l10n.notifications,
            onPressed: () => showNotificationsNotice(context),
          ),
          const SizedBox(width: Space.xs),
          _AccountMenu(user: user),
        ],
      ),
    );
  }

  String _titleForLocation(AppLocalizations l10n, String location) {
    final all = [...buildNavItems(l10n), settingsNavItem(l10n)];
    for (final item in all) {
      if (isPathActive(location, item.path)) return item.label;
      for (final child in item.children) {
        if (isPathActive(location, child.path)) return child.label;
      }
    }
    return l10n.appName;
  }
}

class _SearchTrigger extends ConsumerWidget {
  const _SearchTrigger({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: c.surfaceSunken,
      shape: const RoundedRectangleBorder(
        borderRadius: Radii.allMd,
        side: BorderSide(color: Colors.transparent),
      ),
      child: InkWell(
        borderRadius: Radii.allMd,
        onTap: () => showGlobalSearch(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 16, color: c.textTertiary),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(l10n.searchPlaceholder, style: t.bodySecondary.copyWith(color: c.textTertiary))),
              _Keycap(label: shortcutLabel('K')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keycap extends StatelessWidget {
  const _Keycap({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        border: Border.all(color: c.border),
      ),
      child: Text(label, style: context.type.caption.copyWith(fontSize: 11, height: 1.2)),
    );
  }
}

class _AccountMenu extends ConsumerWidget {
  const _AccountMenu({required this.user});
  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final name = user?.fullName ?? '';
    return PopupMenuButton<String>(
      tooltip: l10n.accountMenu,
      color: c.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allMd, side: BorderSide(color: Colors.transparent)),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: (value) async {
        if (value == 'settings') context.go('/settings');
        if (value == 'logout') await ref.read(authControllerProvider.notifier).logout();
      },
      itemBuilder: (ctx) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 48,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name.isEmpty ? '—' : name, style: ctx.type.heading),
              Text(user?.email ?? '', style: ctx.type.caption),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'settings',
          height: 36,
          child: Row(children: [Icon(Icons.settings_outlined, size: 16, color: c.textSecondary), const SizedBox(width: Space.sm), Text(l10n.navSettings, style: ctx.type.body)]),
        ),
        PopupMenuItem<String>(
          value: 'logout',
          height: 36,
          child: Row(children: [Icon(Icons.logout_rounded, size: 16, color: c.textSecondary), const SizedBox(width: Space.sm), Text(l10n.signOut, style: ctx.type.body)]),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AppAvatar(name: name.isEmpty ? '?' : name, id: user?.id, size: 28),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(size * 0.28)),
      alignment: Alignment.center,
      child: Icon(Icons.circle_outlined, color: Colors.white, size: size * 0.55),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.location, required this.collapsed, required this.onToggle});
  final String location;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final items = buildNavItems(l10n);
    final settings = settingsNavItem(l10n);

    return Container(
      width: collapsed ? Space.railWidth : Space.sidebarWidth,
      color: c.surface,
      child: Column(
        children: [
          SizedBox(
            height: Space.headerHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 8 : Space.md),
              child: Row(
                mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const _BrandMark(size: 26),
                  if (!collapsed) ...[
                    const SizedBox(width: Space.sm),
                    Expanded(child: Text(l10n.appName, style: t.heading, overflow: TextOverflow.ellipsis)),
                  ],
                ],
              ),
            ),
          ),
          Divider(height: 1, color: c.divider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
              children: [
                for (final item in items) ...[
                  if (item.hasChildren) ...[
                    _NavTile(item: item, location: location, collapsed: collapsed, isGroupHeader: true),
                    if (!collapsed)
                      for (final child in item.children)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 14),
                          child: _NavTile(item: child, location: location, collapsed: false),
                        ),
                  ] else
                    _NavTile(item: item, location: location, collapsed: collapsed),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: c.divider),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
            child: Column(
              children: [
                _NavTile(item: settings, location: location, collapsed: collapsed),
                Align(
                  alignment: collapsed ? Alignment.center : AlignmentDirectional.centerEnd,
                  child: AppIconButton(
                    icon: collapsed ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
                    tooltip: collapsed ? l10n.expandSidebar : l10n.collapseSidebar,
                    onPressed: onToggle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.location,
    required this.collapsed,
    this.isGroupHeader = false,
  });

  final NavItem item;
  final String location;
  final bool collapsed;
  final bool isGroupHeader;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final childActive = item.children.any((ch) => isPathActive(location, ch.path));
    final selected = !isGroupHeader && (isPathActive(location, item.path) || (item.hasChildren && childActive));
    final fg = selected ? c.accentText : c.textSecondary;

    final tile = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected && !isGroupHeader ? c.accentSubtle : Colors.transparent,
        borderRadius: Radii.allMd,
        child: InkWell(
          borderRadius: Radii.allMd,
          hoverColor: c.surfaceSunken,
          onTap: isGroupHeader
              ? (item.hasChildren && !collapsed ? () => context.go(item.children.first.path) : null)
              : () => context.go(item.path),
          child: SizedBox(
            height: 34,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 10),
              child: Row(
                mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Icon(selected ? item.selectedIcon : item.icon, size: 18, color: fg),
                  if (!collapsed) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body.copyWith(
                          color: selected ? c.accentText : c.textPrimary,
                          fontWeight: selected || isGroupHeader ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!collapsed) return tile;
    return Tooltip(message: item.label, child: tile);
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final items = buildNavItems(l10n);
    final settings = settingsNavItem(l10n);
    // In the rail, the Planner group links to its first child (My Day).
    String pathOf(NavItem i) => i.hasChildren ? i.children.first.path : i.path;
    return Container(
      width: Space.railWidth,
      color: c.surface,
      child: Column(
        children: [
          const SizedBox(height: Space.headerHeight, child: Center(child: _BrandMark(size: 26))),
          Divider(height: 1, color: c.divider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: Space.sm),
              children: [
                for (final item in [...items, settings])
                  _NavTile(
                    item: NavItem(
                      path: pathOf(item),
                      label: item.label,
                      icon: item.icon,
                      selectedIcon: item.selectedIcon,
                    ),
                    location: location,
                    collapsed: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerNav extends ConsumerWidget {
  const _DrawerNav();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final items = buildNavItems(l10n);
    final settings = settingsNavItem(l10n);
    final location = GoRouterState.of(context).uri.path;
    return Container(
      color: c.surface,
      child: ListView(
        padding: const EdgeInsets.all(Space.sm),
        children: [
          Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Row(children: [
              const _BrandMark(size: 26),
              const SizedBox(width: Space.sm),
              Text(l10n.appName, style: context.type.heading),
            ]),
          ),
          for (final item in items) ...[
            if (item.hasChildren) ...[
              _NavTile(item: item, location: location, collapsed: false, isGroupHeader: true),
              for (final child in item.children)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: _DrawerLeaf(item: child),
                ),
            ] else
              _DrawerLeaf(item: item),
          ],
          const Divider(),
          _DrawerLeaf(item: settings),
        ],
      ),
    );
  }
}

class _DrawerLeaf extends StatelessWidget {
  const _DrawerLeaf({required this.item});
  final NavItem item;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    return _NavTile(item: item, location: location, collapsed: false);
  }
}

class _CompactBottomBar extends ConsumerWidget {
  const _CompactBottomBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final location = GoRouterState.of(context).uri.path;
    final items = bottomBarItems(l10n);

    Widget destination(IconData icon, String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: selected ? c.accent : c.textTertiary),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: t.caption.copyWith(
                    fontSize: 11,
                    color: selected ? c.accentText : c.textTertiary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final item in items)
              destination(
                isPathActive(location, item.path) ? item.selectedIcon : item.icon,
                item.label,
                isPathActive(location, item.path),
                () => context.go(item.path),
              ),
            destination(
              Icons.more_horiz_rounded,
              'More',
              false,
              () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: c.surface,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (ctx) => _MoreSheet(location: location),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  const _MoreSheet({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final items = [...buildNavItems(l10n), settingsNavItem(l10n)];
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.lg),
        children: [
          for (final item in items)
            if (item.hasChildren)
              for (final child in item.children)
                ListTile(
                  leading: Icon(child.icon, size: 20, color: c.textSecondary),
                  title: Text(child.label, style: context.type.body),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(child.path);
                  },
                )
            else
              ListTile(
                leading: Icon(item.icon, size: 20, color: c.textSecondary),
                title: Text(item.label, style: context.type.body),
                trailing: isPathActive(location, item.path) ? Icon(Icons.check_rounded, size: 16, color: c.accent) : null,
                onTap: () {
                  Navigator.of(context).pop();
                  context.go(item.path);
                },
              ),
        ],
      ),
    );
  }
}
