import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/error_copy.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../overview/presentation/overview_page.dart' show TaskRow;
import '../data/planner_repository.dart';
import '../domain/planner_task.dart';
import 'tasks_controller.dart';
import 'tasks_page.dart' show showTaskEditor;

final inboxTasksProvider = FutureProvider.autoDispose<List<PlannerTask>>((
  ref,
) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.watch(plannerRepositoryProvider);
  final res = await repo.listTasks(
    const TaskQuery(
      statuses: [TaskStatus.inbox],
      ordering: '-created_at',
      pageSize: 100,
    ),
  );
  return switch (res) {
    ApiSuccess(:final data) => data.items,
    ApiFailure(:final error) => throw error,
  };
});

class InboxPage extends ConsumerWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final inbox = ref.watch(inboxTasksProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navInbox,
          subtitle: l10n.inboxSubtitle,
          actions: [
            AppButton(
              label: l10n.p3InboxTriage,
              icon: Icons.bolt_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/capture'),
            ),
            AppButton(
              label: l10n.inboxNewTask,
              icon: Icons.add_rounded,
              onPressed: () => _createInboxTask(context, ref),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            flush: true,
            child: AsyncRegion<List<PlannerTask>>(
              value: inbox,
              loading: const Padding(
                padding: EdgeInsets.all(Space.lg),
                child: SkeletonRows(rows: 6),
              ),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                title: l10n.inboxEmptyTitle,
                body: l10n.inboxEmptyBody,
                icon: Icons.inbox_outlined,
                action: AppButton(
                  label: l10n.inboxNewTask,
                  icon: Icons.add_rounded,
                  onPressed: () => _createInboxTask(context, ref),
                ),
              ),
              onRetry: () => ref.invalidate(inboxTasksProvider),
              builder: (items) => RefreshIndicator(
                onRefresh: () async => ref.invalidate(inboxTasksProvider),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final task = items[index];
                    return _InboxRow(task: task);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> _createInboxTask(BuildContext context, WidgetRef ref) async {
  await showTaskEditor(context, ref, initialStatus: TaskStatus.inbox);
  ref.invalidate(inboxTasksProvider);
}

class _InboxRow extends ConsumerWidget {
  const _InboxRow({required this.task});
  final PlannerTask task;

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    TaskStatus status,
  ) async {
    final l10n = AppLocalizations.of(context);
    final err = await ref.read(tasksControllerProvider.notifier).updateTask(
      task.id,
      {'status': status.wire},
    );
    if (!context.mounted) return;
    if (err != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, err))),
      );
    } else {
      ref.invalidate(inboxTasksProvider);
      ref.invalidate(todayTasksProvider);
      ref.invalidate(overdueTasksProvider);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final err =
        await ref.read(tasksControllerProvider.notifier).delete(task.id);
    if (!context.mounted) return;
    if (err != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(l10n, err))),
      );
    } else {
      ref.invalidate(inboxTasksProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    return TaskRow(
      task: task,
      showDate: true,
      onToggle: () => _setStatus(context, ref, TaskStatus.done),
      onTap: () async {
        await showTaskEditor(context, ref, task: task);
        ref.invalidate(inboxTasksProvider);
        ref.invalidate(todayTasksProvider);
        ref.invalidate(overdueTasksProvider);
      },
      trailing: Wrap(
        spacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton(
            onPressed: () => _setStatus(context, ref, TaskStatus.todo),
            child: Text(
              l10n.inboxMoveToTodo,
              style: t.label.copyWith(color: c.accentText),
            ),
          ),
          TextButton(
            onPressed: () => _setStatus(context, ref, TaskStatus.inProgress),
            child: Text(
              l10n.inboxMoveToInProgress,
              style: t.label.copyWith(color: c.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => _setStatus(context, ref, TaskStatus.done),
            child: Text(
              l10n.inboxMoveToDone,
              style: t.label.copyWith(color: c.textSecondary),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: c.textTertiary,
            ),
            tooltip: l10n.delete,
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}
