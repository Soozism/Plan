import '../../../core/utils/parsing.dart';
import '../../../core/utils/money.dart';
import '../../relations/domain/relations.dart';

enum ProjectStatus {
  idea('idea'),
  research('research'),
  planning('planning'),
  inProgress('in_progress'),
  testing('testing'),
  completed('completed'),
  onHold('on_hold'),
  cancelled('cancelled');

  const ProjectStatus(this.wire);
  final String wire;

  static ProjectStatus fromWire(String? value) => ProjectStatus.values
      .firstWhere((e) => e.wire == value, orElse: () => ProjectStatus.idea);

  bool get isClosed =>
      this == ProjectStatus.completed || this == ProjectStatus.cancelled;
}

enum ProjectPriority {
  low('low'),
  medium('medium'),
  high('high'),
  urgent('urgent');

  const ProjectPriority(this.wire);
  final String wire;

  static ProjectPriority fromWire(String? value) => ProjectPriority.values
      .firstWhere((e) => e.wire == value, orElse: () => ProjectPriority.medium);
}

enum MilestoneStatus {
  notStarted('not_started'),
  inProgress('in_progress'),
  completed('completed'),
  overdue('overdue'),
  cancelled('cancelled');

  const MilestoneStatus(this.wire);
  final String wire;

  static MilestoneStatus fromWire(String? value) =>
      MilestoneStatus.values.firstWhere((e) => e.wire == value,
          orElse: () => MilestoneStatus.notStarted);

  bool get isClosed =>
      this == MilestoneStatus.completed || this == MilestoneStatus.cancelled;
}

enum WorkflowStage {
  backlog('backlog'),
  todo('todo'),
  inProgress('in_progress'),
  review('review'),
  done('done');

  const WorkflowStage(this.wire);
  final String wire;

  static WorkflowStage fromWire(String? value) => WorkflowStage.values
      .firstWhere((e) => e.wire == value, orElse: () => WorkflowStage.backlog);
}

List<String> _stringList(dynamic value) {
  if (value is! List) return const [];
  return value.map((e) => e.toString()).toList(growable: false);
}

/// Project. Mirrors `ProjectDTO` / `ProjectSerializer`; accepts `name` as an
/// alias for `title` because the model field is `name`.
class Project {
  const Project({
    required this.id,
    required this.title,
    this.description = '',
    this.status = ProjectStatus.idea,
    this.priority = ProjectPriority.medium,
    this.startDate,
    this.targetDate,
    this.completedAt,
    this.budget,
    this.budgetCurrency = defaultCurrencyCode,
    this.color = '',
    this.icon = '',
    this.workflowStages = const [],
    this.nodeCount = 0,
    this.milestoneCount = 0,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.tagIds = const [],
    this.rollup,
    this.createdAt,
    this.updatedAt,
    this.outcome = '',
    this.health,
    this.currentStage,
    this.hasNextAction,
  });

  final String id;
  final String title;
  final String description;
  final ProjectStatus status;
  final ProjectPriority priority;
  final DateTime? startDate;
  final DateTime? targetDate;
  final DateTime? completedAt;
  final double? budget;
  final String budgetCurrency;
  final String color;
  final String icon;
  final List<String> workflowStages;
  final int nodeCount;
  final int milestoneCount;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final List<String> tagIds;

  /// Phase-1 cross-module rollup; absent on older payloads.
  final Rollup? rollup;

  /// Phase 2: outcome sentence (36), health, workflow stage (16),
  /// next-action presence (9/14). Money rides on [rollup].
  final String outcome;
  final String? health;
  final String? currentStage;
  final bool? hasNextAction;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isClosed => status.isClosed;

  factory Project.fromJson(Map<String, dynamic> json) {
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return Project(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: ProjectStatus.fromWire(json['status'] as String?),
      priority: ProjectPriority.fromWire(json['priority'] as String?),
      startDate: parseApiDateTime(json['start_date']),
      targetDate: parseApiDateTime(json['target_date']),
      completedAt: parseApiDateTime(json['completed_at']),
      budget: doubleOrNull(json['budget']),
      budgetCurrency:
          (json['budget_currency'] ?? defaultCurrencyCode).toString(),
      color: (json['color'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
      workflowStages: _stringList(json['workflow_stages']),
      nodeCount: intOrNull(json['node_count']) ?? 0,
      milestoneCount: intOrNull(json['milestone_count']) ?? 0,
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      tagIds: stringIdList(json['tag_ids'] ?? json['tags']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
      outcome: (json['outcome'] ?? '').toString(),
      health: stringOrNull(json['health']),
      currentStage: stringOrNull(
          json['current_stage'] ?? json['workflow_stage'] ?? json['stage']),
      hasNextAction: json['has_next_action'] == null
          ? null
          : boolOr(json['has_next_action']),
    );
  }
}

/// Node in the project hierarchy. List responses use `project_id`/`parent_id`;
/// serializer responses use `project`/`parent`; both are accepted.
class ProjectNode {
  const ProjectNode({
    required this.id,
    required this.projectId,
    this.parentId,
    this.name = '',
    this.description = '',
    this.color = '',
    this.icon = '',
    this.isActive = true,
    this.sortOrder = 0,
    this.workflowStage = WorkflowStage.backlog,
    this.children = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String projectId;
  final String? parentId;
  final String name;
  final String description;
  final String color;
  final String icon;
  final bool isActive;
  final int sortOrder;
  final WorkflowStage workflowStage;
  final List<ProjectNode> children;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ProjectNode.fromJson(Map<String, dynamic> json) => ProjectNode(
        id: (json['id'] ?? '').toString(),
        projectId: stringOrNull(json['project']) ??
            stringOrNull(json['project_id']) ??
            '',
        parentId:
            stringOrNull(json['parent']) ?? stringOrNull(json['parent_id']),
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        color: (json['color'] ?? '').toString(),
        icon: (json['icon'] ?? '').toString(),
        isActive: boolOr(json['is_active'], fallback: true),
        sortOrder: intOrNull(json['sort_order']) ?? 0,
        workflowStage:
            WorkflowStage.fromWire(json['workflow_stage'] as String?),
        children: (json['children'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => ProjectNode.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );

  /// Copy that pins the parent link, for nested tree payloads that omit it.
  ProjectNode withParent(String value) => ProjectNode(
        id: id,
        projectId: projectId,
        parentId: value,
        name: name,
        description: description,
        color: color,
        icon: icon,
        isActive: isActive,
        sortOrder: sortOrder,
        workflowStage: workflowStage,
        children: children,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class Milestone {
  const Milestone({
    required this.id,
    required this.projectId,
    this.projectNodeId,
    this.title = '',
    this.description = '',
    this.status = MilestoneStatus.notStarted,
    this.dueDate,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String projectId;
  final String? projectNodeId;
  final String title;
  final String description;
  final MilestoneStatus status;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isOverdue =>
      status != MilestoneStatus.completed &&
      status != MilestoneStatus.cancelled &&
      dueDate != null &&
      dueDate!.isBefore(DateTime.now());

  factory Milestone.fromJson(Map<String, dynamic> json) => Milestone(
        id: (json['id'] ?? '').toString(),
        projectId: stringOrNull(json['project']) ??
            stringOrNull(json['project_id']) ??
            '',
        projectNodeId: stringOrNull(json['project_node']) ??
            stringOrNull(json['project_node_id']),
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        status: MilestoneStatus.fromWire(json['status'] as String?),
        dueDate: parseApiDateTime(json['due_date']),
        completedAt: parseApiDateTime(json['completed_at']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Server-computed progress. Values come from `GET {id}/progress/`; the UI
/// never derives them from local counts.
class ProjectProgress {
  const ProjectProgress({
    required this.projectId,
    this.totalNodes = 0,
    this.completedNodes = 0,
    this.inProgressNodes = 0,
    this.totalMilestones = 0,
    this.completedMilestones = 0,
    this.overallProgress = 0,
  });

  final String projectId;
  final int totalNodes;
  final int completedNodes;
  final int inProgressNodes;
  final int totalMilestones;
  final int completedMilestones;

  /// Percentage, 0–100.
  final double overallProgress;

  factory ProjectProgress.fromJson(Map<String, dynamic> json) =>
      ProjectProgress(
        projectId: (json['project_id'] ?? '').toString(),
        totalNodes: intOrNull(json['total_nodes']) ?? 0,
        completedNodes: intOrNull(json['completed_nodes']) ?? 0,
        inProgressNodes: intOrNull(json['in_progress_nodes']) ?? 0,
        totalMilestones: intOrNull(json['total_milestones']) ?? 0,
        completedMilestones: intOrNull(json['completed_milestones']) ?? 0,
        overallProgress: doubleOrNull(json['overall_progress']) ?? 0,
      );
}

/// `GET {id}/tree/` payload: the project plus its root nodes.
class ProjectTree {
  const ProjectTree({required this.project, this.rootNodes = const []});

  final Project project;
  final List<ProjectNode> rootNodes;

  factory ProjectTree.fromJson(Map<String, dynamic> json) => ProjectTree(
        project: Project.fromJson(
          Map<String, dynamic>.from(json['project'] as Map? ?? const {}),
        ),
        rootNodes: (json['root_nodes'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => ProjectNode.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
      );
}

/// Depth-first flattening so the tree UI can work from one node list.
List<ProjectNode> flattenNodes(List<ProjectNode> roots) {
  final out = <ProjectNode>[];
  void walk(ProjectNode node, String? parentId) {
    final normalized = parentId != null && node.parentId == null
        ? node.withParent(parentId)
        : node;
    out.add(normalized);
    for (final child in normalized.children) {
      walk(child, normalized.id);
    }
  }

  for (final root in roots) {
    walk(root, null);
  }
  return out;
}

/// Writable project fields (`ProjectCreateSerializer` / `ProjectUpdateSerializer`).
class ProjectDraft {
  const ProjectDraft({
    this.title = '',
    this.description = '',
    this.status = ProjectStatus.idea,
    this.priority = ProjectPriority.medium,
    this.startDate,
    this.targetDate,
    this.budget,
    this.budgetCurrency = defaultCurrencyCode,
    this.color = '',
    this.icon = '',
    this.workflowStages = const [],
    this.areaId,
    this.tagIds = const [],
    this.outcome = '',
  });

  final String title;
  final String description;
  final ProjectStatus status;
  final ProjectPriority priority;
  final DateTime? startDate;
  final DateTime? targetDate;
  final double? budget;
  final String budgetCurrency;
  final String color;
  final String icon;
  final List<String> workflowStages;
  final String? areaId;
  final List<String> tagIds;
  final String outcome;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'status': status.wire,
        'priority': priority.wire,
        'start_date': formatApiDateTime(startDate),
        'target_date': formatApiDateTime(targetDate),
        if (budget != null) 'budget': budget,
        if (budgetCurrency.isNotEmpty) 'budget_currency': budgetCurrency,
        if (color.isNotEmpty) 'color': color,
        if (icon.isNotEmpty) 'icon': icon,
        if (workflowStages.isNotEmpty) 'workflow_stages': workflowStages,
        'area_id': areaId,
        'tag_ids': tagIds,
        if (outcome.trim().isNotEmpty) 'outcome': outcome.trim(),
      };
}

/// Writable node fields (`ProjectNodeCreateSerializer` / `ProjectNodeUpdateSerializer`).
class NodeDraft {
  const NodeDraft({
    required this.projectId,
    this.parentId,
    this.name = '',
    this.description = '',
    this.color = '',
    this.icon = '',
    this.isActive = true,
    this.sortOrder = 0,
    this.workflowStage = WorkflowStage.backlog,
  });

  final String projectId;
  final String? parentId;
  final String name;
  final String description;
  final String color;
  final String icon;
  final bool isActive;
  final int sortOrder;
  final WorkflowStage workflowStage;

  Map<String, dynamic> toJson() => {
        'project': projectId,
        'parent': parentId,
        'name': name.trim(),
        'description': description.trim(),
        'is_active': isActive,
        'sort_order': sortOrder,
        'workflow_stage': workflowStage.wire,
        if (color.isNotEmpty) 'color': color,
        if (icon.isNotEmpty) 'icon': icon,
      };
}

/// Writable milestone fields (`MilestoneCreateSerializer` / `MilestoneUpdateSerializer`).
class MilestoneDraft {
  const MilestoneDraft({
    required this.projectId,
    this.projectNodeId,
    this.title = '',
    this.description = '',
    this.dueDate,
  });

  final String projectId;
  final String? projectNodeId;
  final String title;
  final String description;
  final DateTime? dueDate;

  Map<String, dynamic> toJson() => {
        'project': projectId,
        'project_node': projectNodeId,
        'title': title.trim(),
        'description': description.trim(),
        'due_date': formatApiDateTime(dueDate),
      };
}
