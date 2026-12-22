import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/planner/domain/planner_task.dart';

void main() {
  test('PlannerTask.fromJson parses the DRF TaskSerializer payload', () {
    final task = PlannerTask.fromJson({
      'id': 't-1',
      'title': 'Write spec',
      'description': 'Draft',
      'status': 'in_progress',
      'priority': 'urgent',
      'start_date': null,
      'due_date': '2026-12-19T20:00:00Z',
      'completed_at': null,
      'estimated_duration': 90,
      'actual_duration': '00:45:00',
      'project': 'p-1',
      'project_name': 'Personal OS',
      'project_node': null,
      'goal': null,
      'parent_task': null,
      'parent_task_title': null,
      'tags': ['tag-1', 'tag-2'],
      'tag_details': [
        {'id': 'tag-1', 'name': 'deep-work', 'color': '#2F6F62'},
      ],
      'category': null,
      'category_name': null,
      'is_overdue': true,
      'subtasks_count': 3,
      'created_at': '2026-12-18T09:00:00Z',
      'updated_at': '2026-12-18T09:00:00Z',
    });

    expect(task.id, 't-1');
    expect(task.title, 'Write spec');
    expect(task.status, TaskStatus.inProgress);
    expect(task.priority, TaskPriority.urgent);
    expect(task.dueDate?.toUtc(), DateTime.utc(2026, 12, 19, 20));
    expect(task.estimatedMinutes, 90);
    expect(task.actualMinutes, 45);
    expect(task.projectId, 'p-1');
    expect(task.projectName, 'Personal OS');
    expect(task.tagIds, ['tag-1', 'tag-2']);
    expect(task.isOverdue, isTrue);
    expect(task.subtasksCount, 3);
    expect(task.isOpen, isTrue);
  });

  test('PlannerTask.fromJson parses the raw TaskDTO list shape', () {
    final task = PlannerTask.fromJson({
      'id': 't-2',
      'owner_id': 'u-1',
      'title': 'DTO task',
      'description': '',
      'status': 'todo',
      'priority': 'high',
      'start_date': null,
      // Past due date, and no is_overdue key: the DTO property is not
      // serialized, so fromJson must derive it.
      'due_date': '2020-01-01T00:00:00Z',
      'estimated_duration': 'P0DT01H30M00S',
      'actual_duration': 'P0DT00H45M00S',
      'project_id': 'p-1',
      'project_node_id': 'n-1',
      'goal_id': 'g-1',
      'parent_task_id': 't-0',
      'tag_ids': ['tag-1', 'tag-2'],
      'category_id': 'cat-1',
      'project_name': 'Personal OS',
      'category_name': 'Work',
      'parent_task_title': 'Parent',
      'completed_at': null,
      'created_at': '2026-12-18T09:00:00Z',
      'updated_at': '2026-12-18T09:00:00Z',
    });

    expect(task.projectId, 'p-1');
    expect(task.projectNodeId, 'n-1');
    expect(task.goalId, 'g-1');
    expect(task.parentTaskId, 't-0');
    expect(task.tagIds, ['tag-1', 'tag-2']);
    expect(task.categoryId, 'cat-1');
    expect(task.estimatedMinutes, 90);
    expect(task.actualMinutes, 45);
    expect(task.isOverdue, isTrue);
    expect(task.subtasksCount, 0);
  });

  test('done DTO task with a past due date is not overdue', () {
    final task = PlannerTask.fromJson({
      'id': 't-3',
      'title': 'Done',
      'status': 'done',
      'due_date': '2020-01-01T00:00:00Z',
    });
    expect(task.isOverdue, isFalse);
  });

  test('unknown enum wire values fall back to safe defaults', () {
    final task = PlannerTask.fromJson({'id': 'x', 'title': 't', 'status': 'weird', 'priority': 'weird'});
    expect(task.status, TaskStatus.todo);
    expect(task.priority, TaskPriority.medium);
    expect(task.isDone, isFalse);
    expect(task.isOpen, isTrue);
  });

  test('done tasks are not open', () {
    final task = PlannerTask.fromJson({'id': 'x', 'title': 't', 'status': 'done'});
    expect(task.isDone, isTrue);
    expect(task.isOpen, isFalse);
  });

  test('TaskDraft.toJson trims text and emits wire formats', () {
    final due = DateTime.utc(2026, 12, 20, 8, 30);
    final json = TaskDraft(
      title: '  Call Ali  ',
      description: '  about launch ',
      status: TaskStatus.inbox,
      priority: TaskPriority.high,
      dueDate: due,
      estimatedMinutes: 25,
      tagIds: const ['a'],
    ).toJson();

    expect(json['title'], 'Call Ali');
    expect(json['description'], 'about launch');
    expect(json['status'], 'inbox');
    expect(json['priority'], 'high');
    expect(json['due_date'], '2026-12-20T08:30:00Z');
    expect(json['estimated_duration'], 25);
    expect(json['tags'], ['a']);
    expect(json['parent_task'], isNull);
  });
}
