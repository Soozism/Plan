import '../../../core/utils/parsing.dart';

enum TaskStatus {
  inbox('inbox'),
  todo('todo'),
  inProgress('in_progress'),
  done('done'),
  cancelled('cancelled');

  const TaskStatus(this.wire);
  final String wire;

  static TaskStatus fromWire(String? value) =>
      TaskStatus.values.firstWhere((e) => e.wire == value, orElse: () => TaskStatus.todo);
}

enum TaskPriority {
  low('low'),
  medium('medium'),
  high('high'),
  urgent('urgent');

  const TaskPriority(this.wire);
  final String wire;

  static TaskPriority fromWire(String? value) =>
      TaskPriority.values.firstWhere((e) => e.wire == value, orElse: () => TaskPriority.medium);
}

/// Planner task. Mirrors `TaskSerializer` (API_INTEGRATION.md §5).
class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    this.description = '',
    this.status = TaskStatus.todo,
    this.priority = TaskPriority.medium,
    this.startDate,
    this.dueDate,
    this.completedAt,
    this.estimatedMinutes,
    this.actualMinutes,
    this.projectId,
    this.projectName,
    this.projectNodeId,
    this.goalId,
    this.parentTaskId,
    this.parentTaskTitle,
    this.tagIds = const [],
    this.categoryId,
    this.categoryName,
    this.isOverdue = false,
    this.subtasksCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final int? estimatedMinutes;
  final int? actualMinutes;
  final String? projectId;
  final String? projectName;
  final String? projectNodeId;
  final String? goalId;
  final String? parentTaskId;
  final String? parentTaskTitle;
  final List<String> tagIds;
  final String? categoryId;
  final String? categoryName;
  final bool isOverdue;
  final int subtasksCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isDone => status == TaskStatus.done;
  bool get isOpen => status != TaskStatus.done && status != TaskStatus.cancelled;

  factory PlannerTask.fromJson(Map<String, dynamic> json) => PlannerTask(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        status: TaskStatus.fromWire(json['status'] as String?),
        priority: TaskPriority.fromWire(json['priority'] as String?),
        startDate: parseApiDateTime(json['start_date']),
        dueDate: parseApiDateTime(json['due_date']),
        completedAt: parseApiDateTime(json['completed_at']),
        estimatedMinutes: intOrNull(json['estimated_duration']),
        actualMinutes: parseApiDurationMinutes(json['actual_duration']),
        projectId: stringOrNull(json['project']),
        projectName: stringOrNull(json['project_name']),
        projectNodeId: stringOrNull(json['project_node']),
        goalId: stringOrNull(json['goal']),
        parentTaskId: stringOrNull(json['parent_task']),
        parentTaskTitle: stringOrNull(json['parent_task_title']),
        tagIds: (json['tags'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(growable: false),
        categoryId: stringOrNull(json['category']),
        categoryName: stringOrNull(json['category_name']),
        isOverdue: boolOr(json['is_overdue']),
        subtasksCount: intOrNull(json['subtasks_count']) ?? 0,
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Writable task fields accepted by the API.
class TaskDraft {
  const TaskDraft({
    this.title = '',
    this.description = '',
    this.status = TaskStatus.todo,
    this.priority = TaskPriority.medium,
    this.startDate,
    this.dueDate,
    this.estimatedMinutes,
    this.parentTaskId,
    this.projectId,
    this.goalId,
    this.categoryId,
    this.tagIds = const [],
  });

  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? startDate;
  final DateTime? dueDate;
  final int? estimatedMinutes;
  final String? parentTaskId;
  final String? projectId;
  final String? goalId;
  final String? categoryId;
  final List<String> tagIds;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'status': status.wire,
        'priority': priority.wire,
        'start_date': formatApiDateTime(startDate),
        'due_date': formatApiDateTime(dueDate),
        'estimated_duration': estimatedMinutes,
        'parent_task': parentTaskId,
        'project': projectId,
        'goal': goalId,
        'category': categoryId,
        'tags': tagIds,
      };
}
