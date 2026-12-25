import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/widgets/orbit_composer.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../features/projects/presentation/projects_controller.dart';
import '../../features/relations/presentation/relations_providers.dart';
import '../../features/settings/data/settings_repository.dart';
import 'nav_destinations.dart';

bool _fa(BuildContext c) => Localizations.localeOf(c).languageCode == 'fa';
String _s(BuildContext c, String fa, String en) => _fa(c) ? fa : en;

/// One dock lens. [id] is stable for persisted customization.
class DockItemDef {
  const DockItemDef(this.id, this.path, this.icon, this.fa, this.en,
      {this.match = const [], this.locked = false});
  final String id;
  final String? path; // null = composer orb / all sheet
  final IconData icon;
  final String fa;
  final String en;
  final List<String> match;
  final bool locked; // cannot be hidden (orb, all)
  String label(BuildContext c) => _s(c, fa, en);
  bool active(String loc) =>
      path != null &&
      (isPathActive(loc, path!) || match.any((m) => isPathActive(loc, m)));
}

const dockItemDefs = <DockItemDef>[
  DockItemDef('today', '/overview', Icons.wb_sunny_outlined, 'امروز', 'Today'),
  DockItemDef('week', '/planner/week', Icons.view_column_outlined, 'هفته',
      'Week',
      match: ['/planner']),
  DockItemDef('rooms', '/areas', Icons.dashboard_customize_outlined,
      'اتاق‌ها', 'Rooms'),
  DockItemDef(
      'projects', '/projects', Icons.account_tree_outlined, 'پروژه‌ها',
      'Projects'),
  DockItemDef('orb', null, Icons.add_rounded, 'ساخت', 'Create', locked: true),
  DockItemDef('goals', '/goals', Icons.flag_outlined, 'هدف‌ها', 'Goals'),
  DockItemDef('money', '/finance', Icons.account_balance_wallet_outlined,
      'پول', 'Money'),
  DockItemDef('habits', '/habits', Icons.loop_rounded, 'عادت‌ها', 'Habits'),
  DockItemDef('all', null, Icons.grid_view_rounded, 'همه', 'All',
      locked: true),
];

/// Persisted dock customization: order, hidden, side, size, labels.
class DockConfig {
  const DockConfig({
    this.order = const [],
    this.hidden = const {},
    this.side = 'start', // start | end (logical, mirrors in RTL)
    this.compactSize = false,
    this.showLabels = true,
  });
  final List<String> order;
  final Set<String> hidden;
  final String side;
  final bool compactSize;
  final bool showLabels;

  List<DockItemDef> get visible {
    final byId = {for (final d in dockItemDefs) d.id: d};
    final ids = <String>[
      for (final id in order)
        if (byId.containsKey(id)) id,
      for (final d in dockItemDefs)
        if (!order.contains(d.id)) d.id,
    ];
    return [
      for (final id in ids)
        if (byId[id]!.locked || !hidden.contains(id)) byId[id]!,
    ];
  }

  List<DockItemDef> get orderedAll {
    final byId = {for (final d in dockItemDefs) d.id: d};
    return [
      for (final id in order)
        if (byId.containsKey(id)) byId[id]!,
      for (final d in dockItemDefs)
        if (!order.contains(d.id)) d,
    ];
  }

  DockConfig copyWith({
    List<String>? order,
    Set<String>? hidden,
    String? side,
    bool? compactSize,
    bool? showLabels,
  }) =>
      DockConfig(
        order: order ?? this.order,
        hidden: hidden ?? this.hidden,
        side: side ?? this.side,
        compactSize: compactSize ?? this.compactSize,
        showLabels: showLabels ?? this.showLabels,
      );

  Map<String, dynamic> toJson() => {
        'order': order,
        'hidden': hidden.toList(),
        'side': side,
        'compact_size': compactSize,
        'show_labels': showLabels,
      };

  factory DockConfig.fromJson(Map<String, dynamic> j) => DockConfig(
        order: [for (final e in (j['order'] as List? ?? [])) e.toString()],
        hidden: {for (final e in (j['hidden'] as List? ?? [])) e.toString()},
        side: j['side'] == 'end' ? 'end' : 'start',
        compactSize: j['compact_size'] == true,
        showLabels: j['show_labels'] != false,
      );
}

class DockConfigController extends AsyncNotifier<DockConfig> {
  static const _key = 'personal_os.dock_config';

  @override
  Future<DockConfig> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var config = const DockConfig();
    if (raw != null) {
      try {
        config = DockConfig.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {/* corrupted local copy: defaults */}
    }
    // Backend copy wins when present (cross-device sync); failures are
    // silent because the local copy already applied.
    unawaited(_syncFromBackend());
    return config;
  }

  Future<void> _syncFromBackend() async {
    try {
      final res = await ref.read(settingsRepositoryProvider).getSettings();
      final remote = res.dataOrNull?.dockConfig;
      if (remote != null && remote.isNotEmpty) {
        final config = DockConfig.fromJson(remote);
        await _persistLocal(config);
        state = AsyncData(config);
      }
    } catch (_) {/* offline: local config stands */}
  }

  Future<void> _persistLocal(DockConfig config) async {
    await (await SharedPreferences.getInstance())
        .setString(_key, jsonEncode(config.toJson()));
  }

  Future<void> save(DockConfig config) async {
    await _persistLocal(config);
    state = AsyncData(config);
    unawaited(() async {
      try {
        await ref
            .read(settingsRepositoryProvider)
            .updateSettings({'dock_config': config.toJson()});
      } catch (_) {/* local copy is already saved */}
    }());
  }

  Future<void> reset() => save(const DockConfig());
}

final dockConfigProvider =
    AsyncNotifierProvider<DockConfigController, DockConfig>(
        DockConfigController.new);

/// A semicircle sub-option.
class DockSubOption {
  const DockSubOption(this.icon, this.fa, this.en, this.action,
      {this.dotColor});
  final IconData icon;
  final String fa;
  final String en;
  final void Function(BuildContext, WidgetRef) action;
  final Color? dotColor;
  String label(BuildContext c) => _s(c, fa, en);
}

/// Adaptive arc geometry, from radial-menu research: one ring holds
/// at most 8 directions (Blender PIE_MAX_ITEMS; marking-menu error
/// rates climb past 8), and labelled pills cannot sit centred on an
/// arc -- near the ends their centres converge horizontally and the
/// labels stack (the bug in the 2026-12-25 screenshots). So desktop
/// uses an arc-rail fan: pill inner edges follow a semicircle curve
/// while rows keep a fixed 54px pitch, guaranteeing no overlap at
/// any count. Mobile uses round icon+label buttons centred on a
/// true semicircle, sized so neighbours never touch.
({double spanDeg, double radius, double pitch}) dockArcGeometry(int count,
    {required bool vertical}) {
  final span = switch (count) {
    <= 1 => 0.0,
    2 => 56.0,
    3 => 84.0,
    4 => 108.0,
    5 => 128.0,
    6 => 144.0,
    7 => 152.0,
    8 => 158.0,
    _ => 164.0,
  };
  if (vertical) return (spanDeg: span, radius: 0, pitch: 54);
  if (count <= 1) return (spanDeg: span, radius: 118, pitch: 0);
  final step = span / (count - 1) * math.pi / 180;
  final radius =
      (57 / (2 * math.sin(step / 2))).clamp(118.0, 160.0).toDouble();
  return (spanDeg: span, radius: radius, pitch: 0);
}

/// Vertical floating orbit dock (desktop) / compact bottom dock
/// (mobile). Hover (desktop) or tap (mobile) fans sub-options out in
/// a semicircle beside the item.
class OrbitDock extends ConsumerStatefulWidget {
  const OrbitDock({
    super.key,
    required this.location,
    required this.vertical,
    required this.onComposer,
    required this.onAll,
  });
  final String location;
  final bool vertical;
  final void Function([OrbitKind? kind]) onComposer;
  final VoidCallback onAll;

  @override
  ConsumerState<OrbitDock> createState() => _OrbitDockState();
}

class _OrbitDockState extends ConsumerState<OrbitDock> {
  String? _openId;
  Timer? _intent;
  Timer? _grace;

  @override
  void dispose() {
    _intent?.cancel();
    _grace?.cancel();
    super.dispose();
  }

  void _hoverEnter(String id) {
    if (!widget.vertical) return;
    _grace?.cancel();
    _intent?.cancel();
    _intent = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _openId = id);
    });
  }

  void _hoverExit() {
    if (!widget.vertical) return;
    _intent?.cancel();
    _grace?.cancel();
    _grace = Timer(const Duration(milliseconds: 320), () {
      if (mounted) setState(() => _openId = null);
    });
  }

  void _close() {
    _intent?.cancel();
    _grace?.cancel();
    if (_openId != null) setState(() => _openId = null);
  }

  List<DockSubOption> _subOptions(BuildContext context, DockItemDef item) {
    void go(String path) => context.go(path);
    void compose(OrbitKind kind) => widget.onComposer(kind);
    final areas = ref.read(areasProvider).value ?? const [];
    final projects =
        ref.read(projectsControllerProvider).value?.items ?? const [];
    final c = context.colors;
    return switch (item.id) {
      'today' => [
          DockSubOption(Icons.wb_sunny_outlined, 'امروز', 'Today',
              (_, __) => go('/overview')),
          DockSubOption(Icons.play_circle_outline_rounded, 'قدم بعدی',
              'Next step', (_, __) => go('/planner/my-day')),
          DockSubOption(Icons.self_improvement_outlined, 'آیین روز',
              'Rituals', (_, __) => go('/planner/ritual')),
          DockSubOption(Icons.inbox_outlined, 'اینباکس', 'Inbox',
              (_, __) => go('/planner/inbox')),
          DockSubOption(Icons.bolt_outlined, 'ثبت سریع', 'Quick capture',
              (_, __) => go('/capture')),
        ],
      'week' => [
          DockSubOption(Icons.view_column_outlined, 'برد هفته', 'Week board',
              (_, __) => go('/planner/week')),
          DockSubOption(Icons.calendar_month_outlined, 'تقویم', 'Calendar',
              (_, __) => go('/planner/calendar')),
          DockSubOption(Icons.schedule_outlined, 'ساعتی', 'Hourly',
              (_, __) => go('/planner/hourly')),
          DockSubOption(Icons.timeline_outlined, 'گانت', 'Gantt',
              (_, __) => go('/planner/gantt')),
          DockSubOption(Icons.check_circle_outline_rounded, 'کارها', 'Tasks',
              (_, __) => go('/planner/tasks')),
        ],
      'rooms' => [
          DockSubOption(Icons.dashboard_customize_outlined, 'همه اتاق‌ها',
              'All rooms', (_, __) => go('/areas')),
          for (final a in areas.take(4))
            DockSubOption(Icons.circle, a.name, a.name,
                (_, __) => go('/areas/${a.id}'),
                dotColor: c.jewelFor(a.color.isEmpty ? a.name : a.color)),
          DockSubOption(Icons.add_rounded, 'حوزه تازه', 'New area',
              (_, __) => compose(OrbitKind.area)),
        ],
      'projects' => [
          DockSubOption(Icons.account_tree_outlined, 'همه پروژه‌ها',
              'All projects', (_, __) => go('/projects')),
          for (final p in projects.take(4))
            DockSubOption(Icons.folder_outlined, p.title, p.title,
                (_, __) => go('/projects/${p.id}')),
          DockSubOption(Icons.add_rounded, 'پروژه تازه', 'New project',
              (_, __) => compose(OrbitKind.project)),
        ],
      // Radial-menu research caps one ring at 8 directions (Blender
      // PIE_MAX_ITEMS; marking-menu errors climb past 8), so the orb
      // shows the 7 most frequent kinds plus More, which opens the
      // composer where habit/person/area remain one tap away.
      'orb' => [
          for (final kind in OrbitKind.values.take(7))
            DockSubOption(kind.icon, kind.labelFa, kind.labelEn,
                (_, __) => compose(kind)),
          DockSubOption(Icons.more_horiz_rounded, 'بیشتر…', 'More…',
              (_, __) => widget.onComposer()),
        ],
      'goals' => [
          DockSubOption(Icons.flag_outlined, 'هدف‌ها', 'Goals',
              (_, __) => go('/goals')),
          DockSubOption(Icons.account_tree_outlined, 'درخت هدف', 'Goal tree',
              (_, __) => go('/goals')),
          DockSubOption(Icons.fact_check_outlined, 'چک‌این KR', 'KR check-in',
              (_, __) => go('/weekly-review')),
          DockSubOption(Icons.add_rounded, 'هدف تازه', 'New goal',
              (_, __) => compose(OrbitKind.goal)),
        ],
      'money' => [
          DockSubOption(Icons.account_balance_wallet_outlined, 'رود پول',
              'Money river', (_, __) => go('/finance')),
          DockSubOption(Icons.arrow_upward_rounded, 'هزینه', 'Expense',
              (_, __) => compose(OrbitKind.expense)),
          DockSubOption(Icons.arrow_downward_rounded, 'درآمد', 'Income',
              (_, __) => compose(OrbitKind.income)),
          DockSubOption(Icons.mail_outline_rounded, 'پاکت‌ها', 'Envelopes',
              (_, __) => go('/finance')),
          DockSubOption(Icons.pie_chart_outline_rounded, 'بودجه‌ها',
              'Budgets', (_, __) => go('/finance')),
        ],
      'habits' => [
          DockSubOption(Icons.loop_rounded, 'عادت‌ها', 'Habits',
              (_, __) => go('/habits')),
          DockSubOption(Icons.check_circle_outline_rounded, 'تیک امروز',
              "Today's check", (_, __) => go('/habits')),
          DockSubOption(Icons.grid_on_rounded, 'هیت‌مپ', 'Heatmap',
              (_, __) => go('/habits')),
          DockSubOption(Icons.add_rounded, 'عادت تازه', 'New habit',
              (_, __) => compose(OrbitKind.habit)),
        ],
      _ => [
          DockSubOption(Icons.grid_view_rounded, 'همه بخش‌ها', 'All sections',
              (_, __) => widget.onAll()),
          DockSubOption(Icons.sticky_note_2_outlined, 'یادداشت‌ها', 'Notes',
              (_, __) => go('/notes')),
          DockSubOption(Icons.people_outline_rounded, 'آدم‌ها', 'People',
              (_, __) => go('/people')),
          DockSubOption(Icons.hub_outlined, 'کانوس', 'Canvas',
              (_, __) => go('/canvas')),
          DockSubOption(Icons.auto_awesome_outlined, 'AI', 'AI',
              (_, __) => go('/ai')),
          DockSubOption(Icons.settings_outlined, 'تنظیمات', 'Settings',
              (_, __) => go('/settings')),
          DockSubOption(Icons.tune_rounded, 'شخصی‌سازی داک', 'Customize dock',
              (ctx, __) => showDockCustomize(ctx)),
        ],
    };
  }

  void _activate(BuildContext context, DockItemDef item) {
    if (item.id == 'orb') {
      widget.onComposer();
    } else if (item.id == 'all') {
      widget.onAll();
    } else if (item.path != null) {
      context.go(item.path!);
    }
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(dockConfigProvider).value ?? const DockConfig();
    var items = config.visible;
    if (!widget.vertical && items.length > 5) {
      // Phone dock keeps five lenses; the rest live in All/palette.
      const priority = ['today', 'rooms', 'orb', 'money', 'all'];
      final picked = [
        for (final id in priority)
          ...items.where((i) => i.id == id),
      ];
      if (picked.length == 5) items = picked;
    }
    final c = context.colors;
    final vertical = widget.vertical;
    final itemExtent = config.compactSize ? 52.0 : 62.0;
    final dockWidth = config.compactSize ? 68.0 : 78.0;
    final openIndex = items.indexWhere((i) => i.id == _openId);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Arc opens toward content: away from the dock's screen edge.
    final dockAtStart = config.side == 'start';
    final arcOpensRight = vertical ? (dockAtStart != rtl) : true;

    final dockBar = GestureDetector(
      onLongPress: () => showDockCustomize(context),
      onSecondaryTap: () => showDockCustomize(context),
      child: Container(
        width: vertical ? dockWidth : null,
        padding: EdgeInsets.symmetric(
            horizontal: vertical ? 7 : 10, vertical: vertical ? 10 : 7),
        decoration: BoxDecoration(
          color: c.surfaceRaised.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: c.border),
          boxShadow: Elevation.level3,
        ),
        child: vertical
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in items)
                    _DockButton(
                      item: item,
                      location: widget.location,
                      extent: itemExtent,
                      showLabel: config.showLabels,
                      open: _openId == item.id,
                      onHover: (enter) =>
                          enter ? _hoverEnter(item.id) : _hoverExit(),
                      onTap: () => _activate(context, item),
                    ),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final item in items)
                    _DockButton(
                      item: item,
                      location: widget.location,
                      extent: itemExtent,
                      showLabel: config.showLabels,
                      open: _openId == item.id,
                      onHover: (_) {},
                      onTap: () => setState(() =>
                          _openId = _openId == item.id ? null : item.id),
                    ),
                ],
              ),
      ),
    );

    // The stack is deliberately oversized so arc chips stay inside
    // hit-test bounds; the dock bar itself is aligned to its edge.
    return LayoutBuilder(
      builder: (context, constraints) {
        final dockHeight = vertical ? items.length * itemExtent + 20 : itemExtent + 14;
        final dockBarWidth =
            vertical ? dockWidth : items.length * itemExtent + 20;
        final areaWidth = vertical ? 470.0 : constraints.maxWidth;
        final areaHeight = vertical ? constraints.maxHeight : 310.0;
        final dockLeft = vertical
            ? (arcOpensRight ? 0.0 : areaWidth - dockWidth)
            : (areaWidth - dockBarWidth) / 2;
        final dockTop = vertical
            ? (areaHeight - dockHeight) / 2
            : areaHeight - dockHeight;
        final anchorX = vertical
            ? dockLeft + dockWidth / 2
            : dockLeft + 10 + itemExtent * openIndex + itemExtent / 2;
        final anchorY = vertical
            ? dockTop + 10 + itemExtent * openIndex + itemExtent / 2
            : dockTop + dockHeight / 2;
        final options =
            openIndex < 0 ? const <DockSubOption>[] : _subOptions(context, items[openIndex]);
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        final geo = dockArcGeometry(options.length, vertical: vertical);
        final count = options.length;
        // Anchor point + horizontal alignment per option.
        final points = <Offset>[];
        var alignX = -0.5;
        if (vertical) {
          alignX = arcOpensRight ? 0 : -1;
          final totalH = (count - 1) * geo.pitch;
          final centerY = anchorY.clamp(
              totalH / 2 + 30, areaHeight - totalH / 2 - 30);
          for (var i = 0; i < count; i++) {
            final frac = count == 1 ? 0.5 : i / (count - 1);
            final t = 2 * frac - 1;
            // Inner edge follows a semicircle: bulge is max in the
            // middle, ends tuck back toward the dock. Two items get
            // a small equal offset so they read as one compact pair.
            final bulge = count <= 2 ? 30.0 : 22 + 66 * (1 - t * t);
            final dir = arcOpensRight ? 1 : -1;
            points.add(Offset(
              anchorX + dir * (50 + bulge),
              centerY - totalH / 2 + i * geo.pitch,
            ));
          }
        } else {
          final halfSpan = geo.spanDeg / 2 * math.pi / 180;
          final extent = geo.radius * math.sin(halfSpan);
          final centerX =
              anchorX.clamp(extent + 32, areaWidth - extent - 32);
          for (var i = 0; i < count; i++) {
            final frac = count == 1 ? 0.5 : i / (count - 1);
            final offset =
                (-geo.spanDeg / 2 + geo.spanDeg * frac) * math.pi / 180;
            points.add(Offset(
              centerX + math.sin(offset) * geo.radius,
              anchorY - math.cos(offset) * geo.radius,
            ));
          }
        }

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _close,
          },
          child: SizedBox(
            width: areaWidth,
            height: areaHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (openIndex >= 0)
                  Positioned.fill(
                    child: MouseRegion(
                      onEnter: (_) => _grace?.cancel(),
                      onExit: (_) => _hoverExit(),
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: vertical ? null : _close,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                Positioned(left: dockLeft, top: dockTop, child: dockBar),
                if (options.isNotEmpty)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ArcRailPainter(
                          points: points,
                          anchor: Offset(anchorX, anchorY),
                          color: c.border,
                          hubColor: c.accent,
                        ),
                      ),
                    ),
                  ),
                for (var i = 0; i < options.length; i++)
                  _ArcOption(
                    option: options[i],
                    index: i,
                    count: options.length,
                    vertical: vertical,
                    arcOpensRight: arcOpensRight,
                    point: points[i],
                    alignX: alignX,
                    reduceMotion: reduceMotion,
                    onHover: (enter) {
                      if (enter) {
                        _grace?.cancel();
                      } else {
                        _hoverExit();
                      }
                    },
                    onTap: () {
                      final action = options[i].action;
                      _close();
                      action(context, ref);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.item,
    required this.location,
    required this.extent,
    required this.showLabel,
    required this.open,
    required this.onHover,
    required this.onTap,
  });
  final DockItemDef item;
  final String location;
  final double extent;
  final bool showLabel;
  final bool open;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final selected = item.active(location);
    final isOrb = item.id == 'orb';
    final content = isOrb
        ? Container(
            width: extent - 8,
            height: extent - 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.accent,
              boxShadow: [
                BoxShadow(
                    color: c.accent.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Icon(Icons.add_rounded, color: c.onAccent, size: 27),
          )
        : Container(
            width: extent,
            height: extent,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: selected || open
                  ? c.surfaceSelected
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon,
                    size: 21,
                    color: selected || open ? c.accent : c.textSecondary),
                if (showLabel) ...[
                  const SizedBox(height: 2),
                  Text(item.label(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption.copyWith(
                        fontSize: 10.5,
                        color:
                            selected || open ? c.accentText : c.textTertiary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      )),
                ],
                const SizedBox(height: 2),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? c.thread : Colors.transparent,
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label(context),
      child: MouseRegion(
        onEnter: (_) => onHover(true),
        onExit: (_) => onHover(false),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          hoverColor: c.surfaceHover,
          onFocusChange: (focused) {
            if (focused) onHover(true);
          },
          onTap: onTap,
          onLongPress: () => showDockCustomize(context),
          child: SizedBox(
            width: extent,
            height: extent,
            child: Center(child: content),
          ),
        ),
      ),
    );
  }
}

/// One sub-option. Desktop: labelled pill whose inner edge sits on
/// the arc rail. Mobile: round icon+label button on the semicircle.
class _ArcOption extends StatelessWidget {
  const _ArcOption({
    required this.option,
    required this.index,
    required this.count,
    required this.vertical,
    required this.arcOpensRight,
    required this.point,
    required this.alignX,
    required this.reduceMotion,
    required this.onHover,
    required this.onTap,
  });
  final DockSubOption option;
  final int index;
  final int count;
  final bool vertical;
  final bool arcOpensRight;
  final Offset point;
  final double alignX;
  final bool reduceMotion;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final Widget chip;
    if (vertical) {
      chip = Material(
        color: c.surfaceRaised,
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          hoverColor: c.surfaceHover,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: 46, minWidth: 44, maxWidth: 170),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (option.dotColor != null)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: option.dotColor),
                    )
                  else
                    Icon(option.icon, size: 17, color: c.accent),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(option.label(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySecondary.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      chip = Material(
        color: c.surfaceRaised,
        elevation: 3,
        shadowColor: Colors.black26,
        shape: CircleBorder(side: BorderSide(color: c.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          hoverColor: c.surfaceHover,
          onTap: onTap,
          child: SizedBox(
            width: 58,
            height: 58,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (option.dotColor != null)
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, color: option.dotColor),
                  )
                else
                  Icon(option.icon, size: 19, color: c.accent),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(option.label(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: t.caption.copyWith(
                          fontSize: 9.5,
                          height: 1.1,
                          color: c.textPrimary,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final hoverable = MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: chip,
    );
    final animated = reduceMotion
        ? hoverable
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 180 + index * 28),
            curve: Curves.easeOutBack,
            builder: (ctx, v, child) => Opacity(
              opacity: v.clamp(0, 1),
              child: Transform.scale(scale: 0.7 + 0.3 * v, child: child),
            ),
            child: hoverable,
          );
    return Positioned(
      left: point.dx,
      top: point.dy,
      child: FractionalTranslation(
        translation: Offset(alignX, -0.5),
        child: animated,
      ),
    );
  }
}

/// Faint rail through the option anchor points, plus a leader from
/// the dock item to the nearest point when the fan shifted to fit.
class _ArcRailPainter extends CustomPainter {
  const _ArcRailPainter({
    required this.points,
    required this.anchor,
    required this.color,
    required this.hubColor,
  });
  final List<Offset> points;
  final Offset anchor;
  final Color color;
  final Color hubColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(path, paint);
    for (final p in points) {
      canvas.drawCircle(p, 2.6, Paint()..color = hubColor);
    }
  }

  @override
  bool shouldRepaint(_ArcRailPainter old) =>
      points != old.points || anchor != old.anchor || color != old.color;
}

/// Customize panel: reorder (drag), show/hide, side, size, labels.
Future<void> showDockCustomize(BuildContext context) {
  final compact = MediaQuery.sizeOf(context).width < 600;
  final body = const _DockCustomizeBody();
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surfaceRaised,
      builder: (_) => body,
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (_) => Dialog(
      backgroundColor: context.colors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460), child: body),
    ),
  );
}

class _DockCustomizeBody extends ConsumerWidget {
  const _DockCustomizeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(dockConfigProvider).value ?? const DockConfig();
    final c = context.colors;
    final t = context.type;
    void save(DockConfig next) =>
        ref.read(dockConfigProvider.notifier).save(next);
    final items = config.orderedAll;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.tune_rounded, color: c.accent, size: 20),
                  const SizedBox(width: 8),
                  Text(_s(context, 'شخصی‌سازی داک', 'Customize dock'),
                      style: t.sectionTitle),
                  const Spacer(),
                  TextButton(
                    onPressed: () =>
                        ref.read(dockConfigProvider.notifier).reset(),
                    child: Text(_s(context, 'بازنشانی', 'Reset')),
                  ),
                ],
              ),
              Text(
                _s(context,
                    'بکش تا ترتیب عوض شود؛ روی هر آیتم نگه دار یا راست‌کلیک کن تا این پنل باز شود.',
                    'Drag to reorder; long-press or right-click the dock to reopen this panel.'),
                style: t.caption.copyWith(color: c.textTertiary),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemCount: items.length,
                  onReorderItem: (oldIndex, newIndex) {
                    final ids = [for (final i in items) i.id];
                    ids.insert(newIndex, ids.removeAt(oldIndex));
                    save(config.copyWith(order: ids));
                  },
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    final visible =
                        item.locked || !config.hidden.contains(item.id);
                    return ListTile(
                      key: ValueKey(item.id),
                      dense: true,
                      leading: ReorderableDragStartListener(
                        index: i,
                        child: Icon(Icons.drag_handle_rounded,
                            color: c.textTertiary),
                      ),
                      title: Row(
                        children: [
                          Icon(item.icon, size: 18, color: c.textSecondary),
                          const SizedBox(width: 8),
                          Text(item.label(context), style: t.body),
                          if (item.locked) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.lock_outline_rounded,
                                size: 13, color: c.textTertiary),
                          ],
                        ],
                      ),
                      trailing: Switch(
                        value: visible,
                        onChanged: item.locked
                            ? null
                            : (v) {
                                final hidden = {...config.hidden};
                                if (v) {
                                  hidden.remove(item.id);
                                } else {
                                  hidden.add(item.id);
                                }
                                save(config.copyWith(hidden: hidden));
                              },
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 24),
              _SegmentedRow(
                label: _s(context, 'جای داک', 'Dock side'),
                options: [
                  ('start', _s(context, 'شروع', 'Start')),
                  ('end', _s(context, 'پایان', 'End')),
                ],
                value: config.side,
                onChanged: (v) => save(config.copyWith(side: v)),
              ),
              _SegmentedRow(
                label: _s(context, 'اندازه', 'Size'),
                options: [
                  ('cozy', _s(context, 'راحت', 'Comfortable')),
                  ('compact', _s(context, 'جمع‌وجور', 'Compact')),
                ],
                value: config.compactSize ? 'compact' : 'cozy',
                onChanged: (v) =>
                    save(config.copyWith(compactSize: v == 'compact')),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(_s(context, 'برچسب زیر آیکن', 'Labels'),
                    style: t.body),
                value: config.showLabels,
                onChanged: (v) => save(config.copyWith(showLabels: v)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final List<(String, String)> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.type.body)),
          SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: c.surfaceSelected,
              selectedForegroundColor: c.accentText,
              side: BorderSide(color: c.border),
            ),
            segments: [
              for (final (v, label) in options)
                ButtonSegment(value: v, label: Text(label)),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );
  }
}

extension on OrbitKind {
  String get labelFa => switch (this) {
        OrbitKind.task => 'کار',
        OrbitKind.expense => 'هزینه',
        OrbitKind.income => 'درآمد',
        OrbitKind.note => 'یادداشت',
        OrbitKind.event => 'رویداد',
        OrbitKind.project => 'پروژه',
        OrbitKind.goal => 'هدف',
        OrbitKind.habit => 'عادت',
        OrbitKind.person => 'شخص',
        OrbitKind.area => 'حوزه',
      };
  String get labelEn => switch (this) {
        OrbitKind.task => 'Task',
        OrbitKind.expense => 'Expense',
        OrbitKind.income => 'Income',
        OrbitKind.note => 'Note',
        OrbitKind.event => 'Event',
        OrbitKind.project => 'Project',
        OrbitKind.goal => 'Goal',
        OrbitKind.habit => 'Habit',
        OrbitKind.person => 'Person',
        OrbitKind.area => 'Area',
      };
}
