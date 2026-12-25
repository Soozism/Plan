import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

enum GoalType {
  longTerm('long_term'),
  shortTerm('short_term'),
  objective('objective');

  const GoalType(this.wire);
  final String wire;

  static GoalType fromWire(String? value) => GoalType.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => GoalType.longTerm,
      );
}

enum GoalStatus {
  notStarted('not_started'),
  inProgress('in_progress'),
  completed('completed'),
  onHold('on_hold'),
  cancelled('cancelled');

  const GoalStatus(this.wire);
  final String wire;

  static GoalStatus fromWire(String? value) => GoalStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => GoalStatus.notStarted,
      );
}

enum KeyResultType {
  number('number'),
  percentage('percentage'),
  boolean('boolean'),
  currency('currency'),
  duration('duration');

  const KeyResultType(this.wire);
  final String wire;

  static KeyResultType fromWire(String? value) =>
      KeyResultType.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => KeyResultType.number,
      );
}

enum MilestoneStatus {
  pending('pending'),
  inProgress('in_progress'),
  completed('completed'),
  overdue('overdue');

  const MilestoneStatus(this.wire);
  final String wire;

  static MilestoneStatus fromWire(String? value) =>
      MilestoneStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => MilestoneStatus.pending,
      );
}

class Goal {
  const Goal({
    required this.id,
    this.ownerId = '',
    this.title = '',
    this.description = '',
    this.goalType = GoalType.longTerm,
    this.status = GoalStatus.notStarted,
    this.startDate,
    this.targetDate,
    this.completedAt,
    this.parentGoalId,
    this.projectId,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.tagIds = const [],
    this.rollup,
    this.createdAt,
    this.updatedAt,
    this.progress,
    this.outcome = '',
    this.health,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final GoalType goalType;
  final GoalStatus status;
  final DateTime? startDate;
  final DateTime? targetDate;
  final DateTime? completedAt;
  final String? parentGoalId;
  final String? projectId;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final List<String> tagIds;
  final Rollup? rollup;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Present only when the payload embeds backend-computed progress
  /// (`summary/` embeds it on the goal; the list serializer does not).
  final GoalProgress? progress;

  /// Phase 2: outcome sentence (40) + explicit health (16).
  final String outcome;
  final String? health;

  bool get isClosed =>
      status == GoalStatus.completed || status == GoalStatus.cancelled;

  factory Goal.fromJson(Map<String, dynamic> json) {
    final rawProgress = json['progress'];
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return Goal(
      id: (json['id'] ?? '').toString(),
      ownerId:
          stringOrNull(json['owner_id']) ?? stringOrNull(json['owner']) ?? '',
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      goalType: GoalType.fromWire(stringOrNull(json['goal_type'])),
      status: GoalStatus.fromWire(stringOrNull(json['status'])),
      startDate: parseApiDateTime(json['start_date']),
      targetDate: parseApiDateTime(json['target_date']),
      completedAt: parseApiDateTime(json['completed_at']),
      parentGoalId: stringOrNull(json['parent_goal_id']) ??
          stringOrNull(json['parent_goal']),
      projectId:
          stringOrNull(json['project_id']) ?? stringOrNull(json['project']),
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      tagIds: stringIdList(json['tag_ids'] ?? json['tags']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
      progress: rawProgress is Map
          ? GoalProgress.fromJson(Map<String, dynamic>.from(rawProgress))
          : null,
      outcome: (json['outcome'] ?? '').toString(),
      health: stringOrNull(json['health']),
    );
  }
}

class KeyResult {
  const KeyResult({
    required this.id,
    this.ownerId = '',
    this.goalId = '',
    this.title = '',
    this.description = '',
    this.keyResultType = KeyResultType.number,
    this.initialValue = 0,
    this.currentValue = 0,
    this.targetValue = 0,
    this.unit = '',
    this.weight = 1,
    this.createdAt,
    this.updatedAt,
    this.sourceType,
    this.sourceId,
    this.sourceLabel,
  });

  final String id;
  final String ownerId;
  final String goalId;
  final String title;
  final String description;
  final KeyResultType keyResultType;
  final double initialValue;
  final double currentValue;
  final double targetValue;
  final String unit;
  final int weight;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Phase 2 auto-source (12): habit_adherence / envelope_balance /
  /// tasks_completed / project_completion / note_pages + entity id.
  final String? sourceType;
  final String? sourceId;
  final String? sourceLabel;

  factory KeyResult.fromJson(Map<String, dynamic> json) => KeyResult(
        id: (json['id'] ?? '').toString(),
        ownerId: stringOrNull(json['owner_id']) ?? '',
        goalId:
            stringOrNull(json['goal_id']) ?? stringOrNull(json['goal']) ?? '',
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        keyResultType:
            KeyResultType.fromWire(stringOrNull(json['key_result_type'])),
        initialValue: doubleOrNull(json['initial_value']) ?? 0,
        currentValue: doubleOrNull(json['current_value']) ?? 0,
        targetValue: doubleOrNull(json['target_value']) ?? 0,
        unit: (json['unit'] ?? '').toString(),
        weight: intOrNull(json['weight']) ?? 1,
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
        sourceType: stringOrNull(json['source_type']),
        sourceId: stringOrNull(json['source_id']),
        sourceLabel: stringOrNull(json['source_label']),
      );
}

class GoalMilestone {
  const GoalMilestone({
    required this.id,
    this.ownerId = '',
    this.goalId = '',
    this.title = '',
    this.description = '',
    this.status = MilestoneStatus.pending,
    this.dueDate,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String goalId;
  final String title;
  final String description;
  final MilestoneStatus status;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory GoalMilestone.fromJson(Map<String, dynamic> json) => GoalMilestone(
        id: (json['id'] ?? '').toString(),
        ownerId: stringOrNull(json['owner_id']) ?? '',
        goalId:
            stringOrNull(json['goal_id']) ?? stringOrNull(json['goal']) ?? '',
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        status: MilestoneStatus.fromWire(stringOrNull(json['status'])),
        dueDate: parseApiDateTime(json['due_date']),
        completedAt: parseApiDateTime(json['completed_at']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Server-computed progress from `GET /goals/{id}/summary/`.
class GoalProgress {
  const GoalProgress({
    this.completed = 0,
    this.total = 0,
    this.percentage = 0,
    this.isComplete = false,
  });

  final int completed;
  final int total;
  final double percentage;
  final bool isComplete;

  factory GoalProgress.fromJson(Map<String, dynamic> json) => GoalProgress(
        completed: intOrNull(json['completed']) ?? 0,
        total: intOrNull(json['total']) ?? 0,
        percentage: doubleOrNull(json['percentage']) ?? 0,
        isComplete: boolOr(json['is_complete']),
      );
}

/// `GET /goals/{id}/summary/` payload.
class GoalDetail {
  const GoalDetail({
    required this.goal,
    this.keyResults = const [],
    this.milestones = const [],
    this.progress,
  });

  final Goal goal;
  final List<KeyResult> keyResults;
  final List<GoalMilestone> milestones;
  final GoalProgress? progress;

  factory GoalDetail.fromJson(Map<String, dynamic> json) {
    final rawGoal = json['goal'];
    final rawProgress = json['progress'];
    return GoalDetail(
      goal: Goal.fromJson(
        rawGoal is Map ? Map<String, dynamic>.from(rawGoal) : json,
      ),
      keyResults: (json['key_results'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => KeyResult.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      milestones: (json['milestones'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => GoalMilestone.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      progress: rawProgress is Map
          ? GoalProgress.fromJson(Map<String, dynamic>.from(rawProgress))
          : null,
    );
  }
}

/// Writable fields for `CreateGoalSerializer` / `UpdateGoalSerializer`.
class GoalDraft {
  const GoalDraft({
    this.title = '',
    this.goalType = GoalType.longTerm,
    this.description = '',
    this.startDate,
    this.targetDate,
    this.parentGoalId,
    this.projectId,
    this.areaId,
    this.tagIds = const [],
    this.outcome = '',
  });

  final String title;
  final GoalType goalType;
  final String description;
  final DateTime? startDate;
  final DateTime? targetDate;
  final String? parentGoalId;
  final String? projectId;
  final String? areaId;
  final List<String> tagIds;
  final String outcome;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'goal_type': goalType.wire,
        'description': description.trim(),
        'start_date': startDate == null ? null : formatApiDate(startDate!),
        'target_date': targetDate == null ? null : formatApiDate(targetDate!),
        'parent_goal_id': parentGoalId,
        'project_id': projectId,
        'area_id': areaId,
        'tag_ids': tagIds,
        if (outcome.trim().isNotEmpty) 'outcome': outcome.trim(),
      };
}

/// Writable fields for `CreateKeyResultSerializer` / `UpdateKeyResultSerializer`.
class KeyResultDraft {
  const KeyResultDraft({
    required this.goalId,
    this.title = '',
    this.description = '',
    this.keyResultType = KeyResultType.number,
    this.initialValue = 0,
    this.targetValue = 0,
    this.unit = '',
    this.weight = 1,
    this.sourceType,
    this.sourceId,
  });

  final String goalId;
  final String title;
  final String description;
  final KeyResultType keyResultType;
  final double initialValue;
  final double targetValue;
  final String unit;
  final int weight;
  final String? sourceType;
  final String? sourceId;

  Map<String, dynamic> toJson() => {
        'goal_id': goalId,
        'title': title.trim(),
        'description': description.trim(),
        'key_result_type': keyResultType.wire,
        'initial_value': initialValue,
        'target_value': targetValue,
        'unit': unit.trim(),
        'weight': weight,
        if (sourceType != null) 'source_type': sourceType,
        if (sourceId != null) 'source_id': sourceId,
      };

  /// `UpdateKeyResultSerializer` does not accept type or initial value.
  Map<String, dynamic> toUpdateJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'target_value': targetValue,
        'unit': unit.trim(),
        'weight': weight,
        if (sourceType != null) 'source_type': sourceType,
        if (sourceId != null) 'source_id': sourceId,
      };
}

/// Writable fields for `CreateMilestoneSerializer` / `UpdateMilestoneSerializer`.
class MilestoneDraft {
  const MilestoneDraft({
    required this.goalId,
    this.title = '',
    this.description = '',
    this.dueDate,
  });

  final String goalId;
  final String title;
  final String description;
  final DateTime? dueDate;

  Map<String, dynamic> toJson() => {
        'goal_id': goalId,
        'title': title.trim(),
        'description': description.trim(),
        'due_date': dueDate == null ? null : formatApiDate(dueDate!),
      };

  Map<String, dynamic> toUpdateJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'due_date': dueDate == null ? null : formatApiDate(dueDate!),
      };
}
