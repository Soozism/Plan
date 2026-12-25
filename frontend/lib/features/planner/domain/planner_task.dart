import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

enum TaskStatus {
  inbox('inbox'),
  todo('todo'),
  inProgress('in_progress'),
  done('done'),
  cancelled('cancelled');

  const TaskStatus(this.wire);
  final String wire;

  static TaskStatus fromWire(String? value) => TaskStatus.values
      .firstWhere((e) => e.wire == value, orElse: () => TaskStatus.todo);
}

enum TaskPriority {
  low('low'),
  medium('medium'),
  high('high'),
  urgent('urgent');

  const TaskPriority(this.wire);
  final String wire;

  static TaskPriority fromWire(String? value) => TaskPriority.values
      .firstWhere((e) => e.wire == value, orElse: () => TaskPriority.medium);
}

/// Planner task. Mirrors `TaskSerializer` (API_INTEGRATION.md §5) and
/// tolerates the raw `TaskDTO` list shape (`project_id` / `tag_ids` / …
/// instead of `project` / `tags` / …, no `is_overdue` /
/// `subtasks_count`, durations as ISO-8601 timedeltas).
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
    this.projectNodeName,
    this.goalId,
    this.goalTitle,
    this.contactIds = const [],
    this.habitId,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.rollup,
    this.parentTaskId,
    this.parentTaskTitle,
    this.tagIds = const [],
    this.categoryId,
    this.categoryName,
    this.isOverdue = false,
    this.subtasksCount = 0,
    this.horizon,
    this.rolloverCount = 0,
    this.isBlocked = false,
    this.blockedByIds = const [],
    this.isNextAction = false,
    this.amount,
    this.currencyCode,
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
  final String? projectNodeName;
  final String? goalId;
  final String? goalTitle;
  final List<String> contactIds;
  final String? habitId;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final Rollup? rollup;
  final String? parentTaskId;
  final String? parentTaskTitle;
  final List<String> tagIds;
  final String? categoryId;
  final String? categoryName;
  final bool isOverdue;
  final int subtasksCount;

  /// Phase 2: Things horizon wire value, rollover badge, blocked /
  /// next-action flags (feature 9/28), attached money (feature 10).
  final String? horizon;
  final int rolloverCount;
  final bool isBlocked;
  final List<String> blockedByIds;
  final bool isNextAction;
  final String? amount;
  final String? currencyCode;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isDone => status == TaskStatus.done;
  bool get isOpen =>
      status != TaskStatus.done && status != TaskStatus.cancelled;

  factory PlannerTask.fromJson(Map<String, dynamic> json) {
    final status = TaskStatus.fromWire(json['status']?.toString());
    final dueDate = parseApiDateTime(json['due_date']);
    // Serializer shape carries is_overdue; the DTO property is not
    // serialized, so derive it the same way the backend does.
    final isOverdue = json['is_overdue'] != null
        ? boolOr(json['is_overdue'])
        : dueDate != null &&
            status != TaskStatus.done &&
            status != TaskStatus.cancelled &&
            dueDate.isBefore(DateTime.now());
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return PlannerTask(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: status,
      priority: TaskPriority.fromWire(json['priority']?.toString()),
      startDate: parseApiDateTime(json['start_date']),
      dueDate: dueDate,
      completedAt: parseApiDateTime(json['completed_at']),
      estimatedMinutes: parseApiDurationMinutes(json['estimated_duration']),
      actualMinutes: parseApiDurationMinutes(json['actual_duration']),
      projectId:
          stringOrNull(json['project']) ?? stringOrNull(json['project_id']),
      projectName: stringOrNull(json['project_name']),
      projectNodeId: stringOrNull(json['project_node']) ??
          stringOrNull(json['project_node_id']),
      goalId: stringOrNull(json['goal']) ?? stringOrNull(json['goal_id']),
      projectNodeName: stringOrNull(json['project_node_name']),
      goalTitle: stringOrNull(json['goal_title']),
      contactIds: stringIdList(json['contacts'] ?? json['contact_ids']),
      habitId: stringOrNull(json['habit']) ?? stringOrNull(json['habit_id']),
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      parentTaskId: stringOrNull(json['parent_task']) ??
          stringOrNull(json['parent_task_id']),
      parentTaskTitle: stringOrNull(json['parent_task_title']),
      tagIds: stringIdList(json['tags'] ?? json['tag_ids']),
      categoryId:
          stringOrNull(json['category']) ?? stringOrNull(json['category_id']),
      categoryName: stringOrNull(json['category_name']),
      isOverdue: isOverdue,
      subtasksCount: intOrNull(json['subtasks_count']) ?? 0,
      horizon: stringOrNull(json['horizon']),
      rolloverCount: intOrNull(json['rollover_count']) ?? 0,
      isBlocked: boolOr(json['is_blocked'] ?? json['blocked']),
      blockedByIds: stringIdList(json['blocked_by'] ?? json['blocked_by_ids']),
      isNextAction: boolOr(json['is_next_action'] ?? json['next_action']),
      amount: json['amount']?.toString(),
      currencyCode: stringOrNull(json['currency_code'] ?? json['currency']),
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
    );
  }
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
    this.projectNodeId,
    this.goalId,
    this.contactIds = const [],
    this.habitId,
    this.areaId,
    this.categoryId,
    this.tagIds = const [],
    this.horizon,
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
  final String? projectNodeId;
  final String? goalId;
  final List<String> contactIds;
  final String? habitId;
  final String? areaId;
  final String? categoryId;
  final List<String> tagIds;
  final String? horizon;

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
        'project_node': projectNodeId,
        'goal': goalId,
        'contacts': contactIds,
        'contact_ids': contactIds,
        'habit': habitId,
        'area_id': areaId,
        'category': categoryId,
        'tags': tagIds,
        'tag_ids': tagIds,
        if (horizon != null) 'horizon': horizon,
      };
}
