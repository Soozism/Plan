import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/components/async_region.dart';
import '../../core/design_system/components/buttons.dart';
import '../../core/design_system/components/fields.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../core/errors/app_error.dart';
import '../../core/errors/error_copy.dart';
import '../../core/utils/clipboard.dart';
import '../../core/utils/jalali.dart';
import '../../features/notes/data/notes_repository.dart';
import '../../features/notes/domain/note.dart';
import '../../features/notes/presentation/notes_controller.dart';
import '../../features/notifications/domain/app_notification.dart';
import '../../features/notifications/presentation/notifications_controller.dart';
import '../../features/planner/domain/calendar_event.dart';
import '../../features/planner/domain/planner_task.dart';
import '../../features/planner/presentation/calendar_controller.dart';
import '../../features/planner/presentation/tasks_controller.dart';
import '../../features/search/data/search_repository.dart';
import '../../features/search/domain/search_result.dart';
import '../localization/generated/app_localizations.dart';

enum _CaptureKind { task, note, event, idea, reminder }

/// Global Quick Capture. Desktop: centered dialog; mobile: bottom sheet.
/// Every kind posts to its real endpoint: task → planner, note/idea →
/// notes (BR-05), event → planner calendar (starts in one hour, editable
/// in Calendar), reminder → task due in one hour (notifications are
/// server-created; the due-task generator surfaces it in the bell).
Future<void> showQuickCapture(BuildContext context, WidgetRef ref) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: _SheetFrame(child: const _QuickCaptureBody()),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (ctx) => Dialog(
      backgroundColor: ctx.colors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Space.xl),
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: const _QuickCaptureBody(),
      ),
    ),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: Elevation.level3,
      ),
      child: SafeArea(top: false, child: child),
    );
  }
}

class _QuickCaptureBody extends ConsumerStatefulWidget {
  const _QuickCaptureBody();

  @override
  ConsumerState<_QuickCaptureBody> createState() => _QuickCaptureBodyState();
}

class _QuickCaptureBodyState extends ConsumerState<_QuickCaptureBody> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  _CaptureKind _kind = _CaptureKind.task;
  TaskPriority _priority = TaskPriority.medium;
  bool _saving = false;
  AppError? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<AppError?> _create(String title) async {
    switch (_kind) {
      case _CaptureKind.task:
        return ref
            .read(tasksControllerProvider.notifier)
            .create(TaskDraft(title: title, priority: _priority));
      case _CaptureKind.note:
      case _CaptureKind.idea:
        final res = await ref
            .read(notesRepositoryProvider)
            .createNote(NoteDraft(title: title));
        if (res.errorOrNull == null) {
          await ref.read(notesControllerProvider.notifier).refresh();
        }
        return res.errorOrNull;
      case _CaptureKind.event:
        final start = DateTime.now().add(const Duration(hours: 1));
        return saveCalendarEvent(
          ref,
          draft: CalendarEventDraft(
            title: title,
            start: start,
            end: start.add(const Duration(hours: 1)),
          ),
        );
      case _CaptureKind.reminder:
        // Notifications are server-created only; a reminder is a task due
        // in one hour, which the backend's due-task generator surfaces
        // in the bell.
        return ref.read(tasksControllerProvider.notifier).create(
              TaskDraft(
                title: title,
                priority: _priority,
                dueDate: DateTime.now().add(const Duration(hours: 1)),
              ),
            );
    }
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await _create(title);
    if (!mounted) return;
    if (error == null) {
      final message = switch (_kind) {
        _CaptureKind.note || _CaptureKind.idea => l10n.quickCaptureNoteSaved,
        _CaptureKind.reminder => l10n.quickCaptureReminderSaved,
        _ => 'Captured “$title”',
      };
      Navigator.of(context).pop();
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(message)));
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(l10n.quickCapture, style: t.sectionTitle),
              const Spacer(),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final k in _CaptureKind.values)
                _KindChip(
                  label: switch (k) {
                    _CaptureKind.task => l10n.navTasks,
                    _CaptureKind.note => l10n.entityTypeNote,
                    _CaptureKind.event => l10n.entityTypeEvent,
                    _CaptureKind.idea => l10n.projectStatusIdea,
                    _CaptureKind.reminder => l10n.eventTypeReminder,
                  },
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.goalsTitleLabel,
            helper: l10n.tasksTitleRequired,
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            hint: l10n.p3CaptureBarHint,
            errorText:
                _error == null ? null : localizedErrorMessage(l10n, _error!),
            onSubmitted: (_) => _submit(),
          ),
          if (_kind == _CaptureKind.task) ...[
            const SizedBox(height: Space.md),
            Text(l10n.projectPriorityLabel, style: t.label),
            const SizedBox(height: Space.xs),
            Wrap(
              spacing: Space.xs,
              children: [
                for (final p in TaskPriority.values)
                  _KindChip(
                    label: p.wire[0].toUpperCase() + p.wire.substring(1),
                    selected: _priority == p,
                    onTap: () => setState(() => _priority = p),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Space.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: l10n.cancel,
                variant: AppButtonVariant.ghost,
                onPressed:
                    _saving ? null : () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: Space.sm),
              AppButton(
                label: l10n.save,
                icon: Icons.add_rounded,
                loading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: selected ? c.accentSubtle : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allSm,
        side: BorderSide(color: selected ? c.accent : c.border),
      ),
      child: InkWell(
        borderRadius: Radii.allSm,
        focusColor: c.accentSubtle,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
              minHeight: Space.controlHeight, minWidth: Space.controlHeight),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: t.label.copyWith(
              color: selected ? c.accentText : c.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Global search overlay (⌘/Ctrl+K), BR-04: debounced `GET /search/`,
/// grouped results, tap navigates to the hit's route.
Future<void> showGlobalSearch(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (ctx) => const _GlobalSearchDialog(),
  );
}

class _GlobalSearchDialog extends ConsumerStatefulWidget {
  const _GlobalSearchDialog();

  @override
  ConsumerState<_GlobalSearchDialog> createState() =>
      _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends ConsumerState<_GlobalSearchDialog> {
  final _controller = TextEditingController();
  Timer? _debounce;
  SearchResults? _results;
  AppError? _error;
  bool _loading = false;
  int _requestSeq = 0;
  String? _typeFilter;
  int _selected = 0;

  static const _searchTypes = [
    'task',
    'project',
    'contact',
    'note',
    'goal',
    'habit',
    'finance',
    'event',
    'attachment',
    'interaction',
    'area',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _selected = 0;
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _results = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String value) async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ref.read(searchRepositoryProvider).search(
          value,
          types: _typeFilter == null ? _searchTypes : [_typeFilter!],
        );
    if (!mounted || seq != _requestSeq) return;
    setState(() {
      _loading = false;
      _results = res.dataOrNull;
      _error = res.errorOrNull;
    });
  }

  void _open(SearchItem item) {
    final route = item.route;
    final router = GoRouter.maybeOf(context);
    Navigator.of(context).pop();
    if (route != null && router != null) router.go(route);
  }

  IconData _iconFor(String type) => switch (type) {
        'task' => Icons.check_circle_outline_rounded,
        'project' => Icons.account_tree_outlined,
        'contact' || 'person' => Icons.person_outline_rounded,
        'note' => Icons.sticky_note_2_outlined,
        'goal' => Icons.flag_outlined,
        'habit' => Icons.repeat_rounded,
        'finance' ||
        'transaction' ||
        'budget' ||
        'account' =>
          Icons.account_balance_wallet_outlined,
        'event' || 'calendar_event' => Icons.event_outlined,
        'attachment' => Icons.attach_file_rounded,
        'interaction' => Icons.forum_outlined,
        'area' => Icons.dashboard_customize_outlined,
        _ => Icons.search_rounded,
      };

  String _typeLabel(AppLocalizations l10n, String type) => switch (type) {
        'task' => l10n.navTasks,
        'project' => l10n.navProjects,
        'contact' || 'person' => l10n.navPeople,
        'note' => l10n.navNotes,
        'goal' => l10n.navGoals,
        'habit' => l10n.navHabits,
        'finance' ||
        'transaction' ||
        'budget' ||
        'account' =>
          l10n.p2TypeFinance,
        'event' || 'calendar_event' => l10n.p2TypeEvent,
        'attachment' => l10n.p2TypeAttachment,
        'interaction' => l10n.p2TypeInteraction,
        'area' => l10n.navAreas,
        _ => type,
      };


  String _norm(String v) => v
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('\u200c', ' ')
      .trim();

  List<_PaletteCommand> _commands(AppLocalizations l10n, String query) {
    final all = <_PaletteCommand>[
      _PaletteCommand(l10n.paletteCreateTask, l10n.paletteActions, Icons.add_task_rounded, 'C', () {
        Navigator.of(context).pop();
        showQuickCapture(context, ref);
      }),
      _PaletteCommand(l10n.paletteCreateNote, l10n.paletteActions, Icons.sticky_note_2_outlined, 'N', () => _go('/notes')),
      _PaletteCommand(l10n.quickCapture, l10n.paletteActions, Icons.bolt_outlined, shortcutLabel('J'), () {
        Navigator.of(context).pop();
        showQuickCapture(context, ref);
      }),
      _PaletteCommand(l10n.paletteAskAi, l10n.paletteActions, Icons.auto_awesome_outlined, '', () => _go('/ai')),
      _PaletteCommand(l10n.navOverview, l10n.paletteGoTo, Icons.grid_view_outlined, '', () => _go('/overview')),
      _PaletteCommand(l10n.navMyDay, l10n.paletteGoTo, Icons.wb_sunny_outlined, '', () => _go('/planner/my-day')),
      _PaletteCommand(l10n.navTasks, l10n.paletteGoTo, Icons.check_circle_outline_rounded, '', () => _go('/planner/tasks')),
      _PaletteCommand(l10n.navCalendar, l10n.paletteGoTo, Icons.calendar_month_outlined, '', () => _go('/planner/calendar')),
      _PaletteCommand(l10n.navAreas, l10n.paletteGoTo, Icons.dashboard_customize_outlined, '', () => _go('/areas')),
      _PaletteCommand(l10n.navProjects, l10n.paletteGoTo, Icons.account_tree_outlined, '', () => _go('/projects')),
      _PaletteCommand(l10n.navGoals, l10n.paletteGoTo, Icons.flag_outlined, '', () => _go('/goals')),
      _PaletteCommand(l10n.navHabits, l10n.paletteGoTo, Icons.repeat_rounded, '', () => _go('/habits')),
      _PaletteCommand(l10n.navPeople, l10n.paletteGoTo, Icons.people_outline_rounded, '', () => _go('/people')),
      _PaletteCommand(l10n.navFinance, l10n.paletteGoTo, Icons.account_balance_wallet_outlined, '', () => _go('/finance')),
      _PaletteCommand(l10n.navNotes, l10n.paletteGoTo, Icons.sticky_note_2_outlined, '', () => _go('/notes')),
      _PaletteCommand(l10n.navSettings, l10n.paletteGoTo, Icons.settings_outlined, '', () => _go('/settings')),
    ];
    if (query.isEmpty) return all;
    final q = _norm(query);
    return all.where((cmd) => _norm(cmd.label).contains(q)).toList();
  }

  void _go(String route) {
    final router = GoRouter.maybeOf(context);
    Navigator.of(context).pop();
    router?.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final query = _controller.text.trim();
    final commands = _commands(l10n, query);
    return Dialog(
      backgroundColor: c.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(
          top: 72, left: Space.lg, right: Space.lg, bottom: Space.xl),
      shape: RoundedRectangleBorder(
          borderRadius: Radii.allLg, side: BorderSide(color: c.border)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 600),
        child: Focus(
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            if (event.logicalKey == LogicalKeyboardKey.arrowDown && commands.isNotEmpty) {
              setState(() => _selected = (_selected + 1) % commands.length);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowUp && commands.isNotEmpty) {
              setState(() => _selected = (_selected - 1 + commands.length) % commands.length);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.enter && commands.isNotEmpty) {
              commands[_selected.clamp(0, commands.length - 1)].run();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSearchField(
                controller: _controller,
                hint: l10n.palettePlaceholder,
                autofocus: true,
                trailingHint: 'Esc',
                onChanged: _onChanged,
                onSubmitted: _search,
              ),
              const SizedBox(height: Space.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(l10n.p2SearchAllTypes),
                      selected: _typeFilter == null,
                      onSelected: (_) {
                        setState(() => _typeFilter = null);
                        if (query.isNotEmpty) _search(query);
                      },
                    ),
                    for (final type in _searchTypes) ...[
                      const SizedBox(width: Space.xs),
                      ChoiceChip(
                        label: Text(_typeLabel(l10n, type)),
                        selected: _typeFilter == type,
                        onSelected: (_) {
                          setState(() => _typeFilter = type);
                          if (query.isNotEmpty) _search(query);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Space.sm),
              if (commands.isNotEmpty)
                Flexible(
                  child: SingleChildScrollView(
                    child: _PaletteCommandList(
                      commands: commands,
                      selected: _selected.clamp(0, commands.length - 1),
                      onHover: (i) => setState(() => _selected = i),
                    ),
                  ),
                )
              else if (query.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(l10n.searchHintBody,
                      style: t.bodySecondary, textAlign: TextAlign.center),
                )
              else if (_loading)
                const Padding(
                    padding: EdgeInsets.all(Space.lg),
                    child: SkeletonRows(rows: 4))
              else if (_error != null)
                ErrorStateView(
                    error: _error!,
                    compact: true,
                    onRetry: () => _search(query))
              else if (_results == null || _results!.isEmpty)
                EmptyState(
                  compact: true,
                  icon: Icons.search_off_rounded,
                  title: l10n.searchNoResultsTitle,
                  body: l10n.searchNoResultsBody,
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                              top: Space.sm, bottom: Space.xs),
                          child: Text(
                            l10n.p2SearchRanked,
                            style:
                                t.caption.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        for (final item in _results!.ranked(query).take(5))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(_iconFor(item.type),
                                size: 18, color: c.accentText),
                            title: Text(item.title,
                                style: t.body,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                              [
                                _typeLabel(l10n, item.type),
                                if (item.subtitle.isNotEmpty) item.subtitle,
                              ].join(' · '),
                              style: t.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _open(item),
                          ),
                        for (final group in _results!.groups)
                          if (group.items.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                  top: Space.sm, bottom: Space.xs),
                              child: Text(
                                '${_typeLabel(l10n, group.type)} (${group.total})',
                                style: t.caption
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            for (final item in group.items.where(
                              (item) => !_results!.ranked(query).take(5).any(
                                  (r) =>
                                      r.id == item.id && r.type == item.type),
                            ))
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(_iconFor(item.type),
                                    size: 18, color: c.textSecondary),
                                title: Text(item.title,
                                    style: t.body,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                subtitle: item.subtitle.isEmpty
                                    ? null
                                    : Text(item.subtitle,
                                        style: t.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                onTap: () => _open(item),
                              ),
                          ],
                      ],
                    ),
                  ),
                ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Text(l10n.paletteFooter, style: t.caption),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _PaletteCommand {
  const _PaletteCommand(this.label, this.group, this.icon, this.shortcut, this.run);
  final String label;
  final String group;
  final IconData icon;
  final String shortcut;
  final VoidCallback run;
}

class _PaletteCommandList extends StatelessWidget {
  const _PaletteCommandList({required this.commands, required this.selected, required this.onHover});
  final List<_PaletteCommand> commands;
  final int selected;
  final ValueChanged<int> onHover;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final children = <Widget>[];
    String? lastGroup;
    for (var i = 0; i < commands.length; i++) {
      final cmd = commands[i];
      if (cmd.group != lastGroup) {
        lastGroup = cmd.group;
        children.add(Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Space.sm, Space.md, Space.sm, Space.xs),
          child: Text(fa ? cmd.group : cmd.group.toUpperCase(), style: t.label),
        ));
      }
      final isSel = i == selected;
      children.add(MouseRegion(
        onEnter: (_) => onHover(i),
        child: Material(
          color: isSel ? c.surfaceSelected : Colors.transparent,
          borderRadius: Radii.allSm,
          child: InkWell(
            borderRadius: Radii.allSm,
            onTap: cmd.run,
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                child: Row(
                  children: [
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(color: c.accentSubtle, borderRadius: Radii.allXs),
                      child: Icon(cmd.icon, size: 16, color: c.accentText),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(child: Text(cmd.label, style: t.bodySecondary.copyWith(color: c.textPrimary, fontWeight: isSel ? FontWeight.w700 : FontWeight.w500))),
                    if (cmd.shortcut.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: c.surface, borderRadius: Radii.allXs, border: Border.all(color: c.border)),
                        child: Text(cmd.shortcut, style: t.caption),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

/// Shell bell with the real unread count (BR-06). No badge while loading
/// or on error — never a fabricated count.
class NotificationsBellButton extends ConsumerWidget {
  const NotificationsBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final count = ref.watch(unreadNotificationCountProvider).value ?? 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppIconButton(
          icon: count > 0
              ? Icons.notifications_rounded
              : Icons.notifications_none_rounded,
          tooltip: l10n.notifications,
          onPressed: () => showNotifications(context),
        ),
        if (count > 0)
          PositionedDirectional(
            top: 2,
            end: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration:
                  BoxDecoration(color: c.error, borderRadius: Radii.allFull),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                    color: Colors.white, fontSize: 9, height: 1.2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Notifications list (BR-06): unread filter, mark read / read-all,
/// tap marks read and navigates when the item carries an app route.
Future<void> showNotifications(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => const _NotificationsDialog(),
  );
}

class _NotificationsDialog extends ConsumerWidget {
  const _NotificationsDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final notifications = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);
    return AlertDialog(
      backgroundColor: context.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Row(
        children: [
          Expanded(child: Text(l10n.notifications, style: t.sectionTitle)),
          AppButton(
            label: l10n.notificationsMarkAllRead,
            variant: AppButtonVariant.ghost,
            onPressed: () => controller.markAllRead(),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: Space.xs,
              children: [
                ChoiceChip(
                  label: Text(l10n.notificationsAll),
                  selected: !controller.unreadOnly,
                  onSelected: (_) => controller.setUnreadOnly(false),
                ),
                ChoiceChip(
                  label: Text(l10n.notificationsUnreadOnly),
                  selected: controller.unreadOnly,
                  onSelected: (_) => controller.setUnreadOnly(true),
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Flexible(
              child: SingleChildScrollView(
                child: AsyncRegion<List<AppNotification>>(
                  value: notifications,
                  loading: const SkeletonRows(rows: 4),
                  isEmpty: (list) => list.isEmpty,
                  empty: EmptyState(
                    compact: true,
                    icon: Icons.notifications_none_rounded,
                    title: l10n.notificationsEmptyTitle,
                    body: l10n.notificationsEmptyBody,
                  ),
                  onRetry: () =>
                      ref.invalidate(notificationsControllerProvider),
                  builder: (list) => Column(
                    children: [
                      for (final n in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            n.isRead
                                ? Icons.notifications_none_rounded
                                : Icons.notifications_rounded,
                            size: 18,
                            color: n.isRead ? null : context.colors.accentText,
                          ),
                          title: Text(
                            n.title,
                            style: t.body.copyWith(
                              fontWeight:
                                  n.isRead ? FontWeight.w400 : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            [
                              if (n.body.isNotEmpty) n.body,
                              if (n.createdAt != null)
                                formatAppDateTime(n.createdAt!, locale),
                            ].join(' · '),
                            style: t.caption,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () async {
                            if (!n.isRead) await controller.markRead(n.id);
                            if (!context.mounted) return;
                            final route = _notificationRoute(n);
                            if (route != null) {
                              final router = GoRouter.maybeOf(context);
                              Navigator.of(context).pop();
                              router?.go(route);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: l10n.p4NavNotifications,
          variant: AppButtonVariant.ghost,
          onPressed: () {
            final router = GoRouter.maybeOf(context);
            Navigator.of(context).pop();
            router?.go('/notifications');
          },
        ),
        AppButton(
          label: l10n.close,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Backend notification urls (`/ai/approvals/{id}`, `/planner/tasks/{id}`,
/// `/habits/{id}`, …) mapped to routes that exist in this app.
String? _notificationRoute(AppNotification n) {
  final url = n.url;
  if (url == null || !url.startsWith('/')) return null;
  final path = url.replaceFirst(RegExp(r'^/api/v1'), '');
  if (path.startsWith('/ai/')) return '/ai';
  if (path.startsWith('/planner/tasks')) return '/planner/tasks';
  if (path.startsWith('/habits')) return '/habits';
  return path;
}

/// Keyboard shortcut helper text per platform.
String shortcutLabel(String key) {
  final isApple = defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;
  return isApple ? '⌘$key' : 'Ctrl+$key';
}

/// Copies technical details for support without exposing tokens.
Future<void> copyErrorDetails(BuildContext context, AppError error) async {
  final text = 'code=${errorCodeOf(error)} request=${error.requestId ?? '-'}';
  await copyText(text);
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text('Copied: $text')),
    );
  }
}
