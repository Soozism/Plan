import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/generated/app_localizations.dart';
import '../../app/widgets/global_actions.dart';
import '../../app/widgets/orbit_composer.dart';
import '../../core/design_system/components/buttons.dart';
import '../../core/design_system/components/glass.dart';
import '../../core/design_system/components/motif.dart';
import '../../core/design_system/components/surfaces.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../core/di/preferences.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/relations/presentation/relations_providers.dart';
import 'nav_destinations.dart';
import 'orbit_dock.dart';

/// Orbit shell — the anti-sidebar.
///
/// One living stage, three fixed elements:
///  1. Thread bar (top): brand orb, entity trail, area rooms, actions.
///  2. Stage (center): the current room/lens, full width, no chrome.
///  3. Orbit dock (bottom, floating): five lenses + the composer orb.
/// Everything else is reached through the composer (create anything),
/// the palette (find anything) or the All sheet (every route).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _focus = false;

  void _composer([OrbitKind? kind]) {
    final location = GoRouterState.of(context).uri.path;
    showOrbitComposer(
      context,
      ref,
      initialKind: kind ?? OrbitKind.task,
      orbitContext: OrbitContext.fromLocation(location),
    );
  }

  void _allSheet() {
    final location = GoRouterState.of(context).uri.path;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.surfaceRaised,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _AllSheet(location: location),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wc = Breakpoints.of(width);
    final c = context.colors;
    final location = GoRouterState.of(context).uri.path;

    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
          showGlobalSearch(context, ref),
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
          showGlobalSearch(context, ref),
      const SingleActivator(LogicalKeyboardKey.keyJ, control: true): _composer,
      const SingleActivator(LogicalKeyboardKey.keyJ, meta: true): _composer,
      const SingleActivator(LogicalKeyboardKey.slash): _composer,
      const SingleActivator(LogicalKeyboardKey.period, control: true): () =>
          setState(() => _focus = !_focus),
      const SingleActivator(LogicalKeyboardKey.slash, shift: true): () =>
          _showShortcuts(context),
    };

    final dockConfig =
        ref.watch(dockConfigProvider).value ?? const DockConfig();
    final verticalDock = !wc.isCompact && !_focus;
    final dockInset = verticalDock
        ? (dockConfig.compactSize ? 96.0 : 108.0)
        : Space.sheetMargin;
    final stage = Container(
      margin: wc.isCompact
          ? EdgeInsets.zero
          : EdgeInsetsDirectional.fromSTEB(
              dockConfig.side == 'start' ? dockInset : Space.sheetMargin,
              0,
              dockConfig.side == 'end' ? dockInset : Space.sheetMargin,
              Space.sheetMargin),
      decoration: BoxDecoration(
        color: c.sheet,
        borderRadius: wc.isCompact ? BorderRadius.zero : Radii.allXl,
        border: wc.isCompact ? null : Border.all(color: c.border),
        boxShadow: wc.isCompact ? null : Elevation.sheet,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          wc.gutter,
          Space.md,
          wc.gutter,
          (_focus || verticalDock) ? wc.gutter : 104,
        ),
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: _focus ? 880 : Space.contentMaxWidth,
            ),
            child: widget.child,
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: c.canvas,
          body: AmbientBackground(
            child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    if (!_focus)
                      _ThreadBar(
                        location: location,
                        compact: wc.isCompact,
                        onComposer: _composer,
                        onFocus: () => setState(() => _focus = true),
                      ),
                    Expanded(child: stage),
                  ],
                ),
                if (!_focus && verticalDock)
                  PositionedDirectional(
                    start: dockConfig.side == 'start' ? 14 : null,
                    end: dockConfig.side == 'end' ? 14 : null,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: OrbitDock(
                        location: location,
                        vertical: true,
                        onComposer: _composer,
                        onAll: _allSheet,
                      ),
                    ),
                  ),
                if (!_focus && wc.isCompact)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 10,
                    child: Center(
                      child: OrbitDock(
                        location: location,
                        vertical: false,
                        onComposer: _composer,
                        onAll: _allSheet,
                      ),
                    ),
                  ),
                if (_focus)
                  PositionedDirectional(
                    end: 18,
                    bottom: 18,
                    child: FloatingActionButton.small(
                      tooltip: _s(context, 'خروج از تمرکز', 'Exit focus'),
                      backgroundColor: c.surfaceRaised,
                      foregroundColor: c.textSecondary,
                      onPressed: () => setState(() => _focus = false),
                      child: const Icon(Icons.fullscreen_exit_rounded),
                    ),
                  ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

bool _fa(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa';
String _s(BuildContext context, String fa, String en) =>
    _fa(context) ? fa : en;

/// Top thread bar: where am I (trail), which rooms exist (area dots),
/// one composer pill, palette/bell/account. No module menu.
class _ThreadBar extends ConsumerWidget {
  const _ThreadBar({
    required this.location,
    required this.compact,
    required this.onComposer,
    required this.onFocus,
  });
  final String location;
  final bool compact;
  final VoidCallback onComposer;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final auth = ref.watch(authControllerProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;
    final areas = ref.watch(areasProvider).value ?? const [];

    return SizedBox(
      height: Space.headerHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            InkWell(
              borderRadius: Radii.allFull,
              onTap: () => context.go('/overview'),
              child: const BrandMark(size: 28),
            ),
            const SizedBox(width: Space.sm),
            if (!compact)
              Flexible(child: _Trail(location: location))
            else
              Expanded(
                child: Text(
                  _titleForLocation(l10n, location),
                  style: t.heading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (!compact && areas.isNotEmpty) ...[
              const SizedBox(width: Space.md),
              for (final area in areas.take(6))
                Tooltip(
                  message: area.name,
                  child: InkWell(
                    borderRadius: Radii.allFull,
                    onTap: () => context.go('/areas/${area.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: JewelDot(
                        color:
                            c.jewelFor(area.color.isEmpty ? area.name : area.color),
                        size: location == '/areas/${area.id}' ? 13 : 10,
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(width: Space.md),
            if (!compact) _ComposerPill(onTap: onComposer),
            AppIconButton(
              icon: Icons.search_rounded,
              tooltip: l10n.searchShortcutHint,
              onPressed: () => showGlobalSearch(context, ref),
            ),
            const SizedBox(width: Space.xs),
            if (!compact)
              AppIconButton(
                icon: Icons.center_focus_strong_outlined,
                tooltip: _s(context, 'حالت تمرکز (Ctrl+.)', 'Focus (Ctrl+.)'),
                onPressed: onFocus,
              ),
            const NotificationsBellButton(),
            _AccountMenu(user: user),
          ],
        ),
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

/// Entity trail: خانه › حوزه‌ها › … — recognition over recall.
class _Trail extends StatelessWidget {
  const _Trail({required this.location});
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final crumbs = <(String, String)>[(_s(context, 'امروز', 'Today'), '/overview')];
    final all = [...buildNavItems(l10n), settingsNavItem(l10n)];
    for (final item in all) {
      if (item.path == '/overview') continue;
      if (isPathActive(location, item.path)) {
        crumbs.add((item.label, item.path));
        for (final child in item.children) {
          if (child.path != item.path && isPathActive(location, child.path)) {
            crumbs.add((child.label, child.path));
          }
        }
        break;
      }
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < crumbs.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Icon(
                _fa(context)
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 15,
                color: c.thread,
              ),
            ),
          InkWell(
            borderRadius: Radii.allXs,
            onTap: () => context.go(crumbs[i].$2),
            child: Text(
              crumbs[i].$1,
              style: t.bodySecondary.copyWith(
                color: i == crumbs.length - 1 ? c.textPrimary : c.textTertiary,
                fontWeight:
                    i == crumbs.length - 1 ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ComposerPill extends StatelessWidget {
  const _ComposerPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Semantics(
      button: true,
      label: _s(context, 'ساخت هر چیزی', 'Create anything'),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.allFull,
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          borderRadius: Radii.allFull,
          hoverColor: c.surfaceHover,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 16, color: c.accent),
                const SizedBox(width: 7),
                Text(
                  _s(context, 'هر چیزی را بساز…', 'Create anything…'),
                  style: t.bodySecondary.copyWith(color: c.textTertiary),
                ),
                const SizedBox(width: Space.md),
                _Keycap(label: '/'),
              ],
            ),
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
      child: Text(
        label,
        style: context.type.caption.copyWith(fontSize: 11, height: 1.2),
      ),
    );
  }
}

/// Every route stays reachable: the All sheet is the index, the dock
/// is the daily path. Grouped, searchable by eye, one tap each.
class _AllSheet extends ConsumerWidget {
  const _AllSheet({required this.location});
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final items = [
      ...buildNavItems(l10n),
      ...secondaryNavItems(l10n),
      settingsNavItem(l10n),
    ];
    final flat = <NavItem>[
      for (final item in items)
        if (item.hasChildren) ...item.children else item,
    ];
    final seen = <String>{};
    flat.retainWhere((i) => seen.add(i.path));

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          maxWidth: 860,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(_s(context, 'همه بخش‌ها', 'All sections'),
                      style: t.sectionTitle),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      showGlobalSearch(context, ref);
                    },
                    icon: const Icon(Icons.search_rounded, size: 16),
                    label: Text(_s(context, 'جستجو (Ctrl+K)', 'Search (Ctrl+K)')),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 170,
                    mainAxisExtent: 92,
                    crossAxisSpacing: Space.sm,
                    mainAxisSpacing: Space.sm,
                  ),
                  itemCount: flat.length,
                  itemBuilder: (ctx, i) {
                    final item = flat[i];
                    final selected = isPathActive(location, item.path);
                    return Material(
                      color: selected ? c.surfaceSelected : c.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: Radii.allMd,
                        side: BorderSide(
                            color: selected ? c.accent : c.border),
                      ),
                      child: InkWell(
                        borderRadius: Radii.allMd,
                        hoverColor: c.surfaceHover,
                        onTap: () {
                          Navigator.of(context).pop();
                          context.go(item.path);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(item.icon,
                                  size: 22,
                                  color:
                                      selected ? c.accent : c.textSecondary),
                              const SizedBox(height: Space.sm),
                              Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySecondary.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showShortcuts(BuildContext context) {
  final c = context.colors;
  final t = context.type;
  final rows = <(String, String)>[
    ('/', _s(context, 'کامپوزر: ساخت هر چیزی', 'Composer: create anything')),
    ('Ctrl+K', _s(context, 'پالت فرمان و جستجو', 'Command palette & search')),
    ('Ctrl+J', _s(context, 'کامپوزر', 'Composer')),
    ('Ctrl+.', _s(context, 'حالت تمرکز', 'Focus mode')),
    ('?', _s(context, 'همین راهنما', 'This help')),
    ('Esc', _s(context, 'بستن', 'Close')),
  ];
  showDialog<void>(
    context: context,
    barrierColor: c.overlay,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(_s(context, 'میانبرها', 'Shortcuts'), style: t.sectionTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (key, label) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  _Keycap(label: key),
                  const SizedBox(width: Space.md),
                  Expanded(child: Text(label, style: t.body)),
                ],
              ),
            ),
        ],
      ),
      actions: [
        AppButton(
          label: AppLocalizations.of(ctx).close,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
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
      shape: const RoundedRectangleBorder(borderRadius: Radii.allMd),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: (value) async {
        if (value == 'settings') context.go('/settings');
        if (value == 'theme') {
          final dark = Theme.of(context).brightness == Brightness.dark;
          ref
              .read(prefsProvider.notifier)
              .setThemeMode(dark ? ThemeMode.light : ThemeMode.dark);
        }
        if (value == 'language') {
          ref
              .read(prefsProvider.notifier)
              .setLocale(_fa(context) ? 'en' : 'fa');
        }
        if (value == 'shortcuts') _showShortcuts(context);
        if (value == 'dock') showDockCustomize(context);
        if (value == 'logout') {
          await ref.read(authControllerProvider.notifier).logout();
        }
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
        _menuItem(ctx, 'settings', Icons.settings_outlined, l10n.navSettings),
        _menuItem(
          ctx,
          'theme',
          Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined,
          _s(context, 'روشن / تیره', 'Light / dark'),
        ),
        _menuItem(ctx, 'language', Icons.language_rounded,
            _s(context, 'English', 'فارسی')),
        _menuItem(ctx, 'dock', Icons.tune_rounded,
            _s(context, 'شخصی‌سازی داک', 'Customize dock')),
        _menuItem(ctx, 'shortcuts', Icons.keyboard_outlined,
            _s(context, 'میانبرها (?)', 'Shortcuts (?)')),
        _menuItem(ctx, 'logout', Icons.logout_rounded, l10n.signOut),
      ],
      child: SizedBox(
        width: Space.touchTarget,
        height: Space.touchTarget,
        child: Center(
          child: AppAvatar(
            name: name.isEmpty ? '?' : name,
            id: user?.id,
            size: 28,
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    BuildContext ctx,
    String value,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem<String>(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(icon, size: 16, color: ctx.colors.textSecondary),
          const SizedBox(width: Space.sm),
          Text(label, style: ctx.type.body),
        ],
      ),
    );
  }
}
