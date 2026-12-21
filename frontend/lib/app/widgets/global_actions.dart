import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design_system/components/async_region.dart';
import '../../core/design_system/components/buttons.dart';
import '../../core/design_system/components/fields.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../core/errors/app_error.dart';
import '../../core/errors/error_copy.dart';
import '../../features/planner/domain/planner_task.dart';
import '../../features/planner/presentation/tasks_controller.dart';
import '../localization/generated/app_localizations.dart';

enum _CaptureKind { task, note, event, idea, reminder }

/// Global Quick Capture. Desktop: centered dialog; mobile: bottom sheet.
/// Only Task is wired to a live endpoint today; other kinds state their
/// backend dependency instead of pretending to save.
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
      backgroundColor: ctx.colors.surface,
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
        color: context.colors.surface,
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

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    if (_kind != _CaptureKind.task) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref.read(tasksControllerProvider.notifier).create(
          TaskDraft(title: title, priority: _priority),
        );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('Captured “$title” as a task')),
      );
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
                    _CaptureKind.note => 'Note',
                    _CaptureKind.event => 'Event',
                    _CaptureKind.idea => 'Idea',
                    _CaptureKind.reminder => 'Reminder',
                  },
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_kind == _CaptureKind.task) ...[
            AppTextField(
              label: 'Title',
              controller: _controller,
              focusNode: _focus,
              autofocus: true,
              hint: 'What needs doing?',
              errorText: _error == null ? null : localizedErrorMessage(l10n, _error!),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Space.md),
            Text('Priority', style: t.label),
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
            const SizedBox(height: Space.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.ghost,
                  onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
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
          ] else
            BackendDependencyNotice(
              capability: switch (_kind) {
                _CaptureKind.note || _CaptureKind.idea => 'notes (BR-05)',
                _CaptureKind.event => 'calendar event creation',
                _CaptureKind.reminder => 'notifications / reminders (BR-06)',
                _CaptureKind.task => 'tasks',
              },
              detail: '${_kind.name[0].toUpperCase()}${_kind.name.substring(1)} capture '
                  'will be enabled when its backend endpoint is available. Nothing was saved.',
            ),
        ],
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({required this.label, required this.selected, required this.onTap});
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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: t.label.copyWith(color: selected ? c.accentText : c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

/// Global search overlay (⌘/Ctrl+K). Calls the real `/search/` contract; the
/// endpoint is still a backend stub, so the overlay states the dependency.
Future<void> showGlobalSearch(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (ctx) => const _GlobalSearchDialog(),
  );
}

class _GlobalSearchDialog extends StatefulWidget {
  const _GlobalSearchDialog();

  @override
  State<_GlobalSearchDialog> createState() => _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends State<_GlobalSearchDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.only(top: 96, left: Space.lg, right: Space.lg, bottom: Space.xl),
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSearchField(
                controller: _controller,
                hint: l10n.searchPlaceholder,
                autofocus: true,
                trailingHint: 'Esc',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Space.sm),
              if (_controller.text.trim().isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    'Search tasks, projects, people, notes and more from one place.',
                    style: t.bodySecondary,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: BackendDependencyNotice(
                    capability: 'global search (BR-04)',
                    detail: 'Searching for “${_controller.text.trim()}” needs GET /api/v1/search/?q=… '
                        'which the backend has not implemented yet.',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notifications popover content. Backend `/notifications/` is a stub (BR-06).
Future<void> showNotificationsNotice(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(AppLocalizations.of(ctx).notifications, style: ctx.type.sectionTitle),
      content: const SizedBox(
        width: 380,
        child: BackendDependencyNotice(
          capability: 'notifications (BR-06)',
          detail: 'No fake unread counts are shown. Notification delivery and read state '
              'activate when the backend module is implemented.',
        ),
      ),
      actions: [
        AppButton(
          label: AppLocalizations.of(ctx).close,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}

/// Keyboard shortcut helper text per platform.
String shortcutLabel(String key) {
  final isApple = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
  return isApple ? '⌘$key' : 'Ctrl+$key';
}

/// Copies technical details for support without exposing tokens.
Future<void> copyErrorDetails(BuildContext context, AppError error) async {
  final text = 'code=${errorCodeOf(error)} request=${error.requestId ?? '-'}';
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text('Copied: $text')),
    );
  }
}
