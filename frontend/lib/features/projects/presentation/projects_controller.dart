import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/projects_repository.dart';
import '../domain/project.dart';

class ProjectListState {
  const ProjectListState({
    required this.items,
    required this.total,
    required this.page,
    required this.hasNext,
    required this.query,
  });

  final List<Project> items;
  final int total;
  final int page;
  final bool hasNext;
  final ProjectQuery query;

  ProjectListState copyWith(
          {List<Project>? items, int? total, int? page, bool? hasNext}) =>
      ProjectListState(
        items: items ?? this.items,
        total: total ?? this.total,
        page: page ?? this.page,
        hasNext: hasNext ?? this.hasNext,
        query: query,
      );
}

/// Server state for the Projects list: one fetch path, explicit refresh after
/// mutations.
class ProjectsController extends AsyncNotifier<ProjectListState> {
  ProjectQuery _query = const ProjectQuery(ordering: '-created_at');

  @override
  Future<ProjectListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_query);
  }

  ProjectsRepository get _repo => ref.read(projectsRepositoryProvider);

  Future<ProjectListState> _fetch(ProjectQuery q) async {
    final res = await _repo.listProjects(q);
    switch (res) {
      case ApiSuccess(:final data):
        return ProjectListState(
          items: data.items,
          total: data.total,
          page: data.page,
          hasNext: data.hasNext,
          query: q,
        );
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> applyFilter(ProjectQuery query) async {
    _query = query;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  String? get areaId => _query.areaId;

  Future<void> setAreaFilter(String? areaId) =>
      applyFilter(_query.copyWith(areaId: areaId, clearArea: areaId == null));
}

final projectsControllerProvider =
    AsyncNotifierProvider<ProjectsController, ProjectListState>(
        ProjectsController.new);

/// Everything the detail page renders: project, flat node list (hierarchy via
/// `parentId`), server progress and milestones.
class ProjectDetailData {
  const ProjectDetailData({
    required this.project,
    required this.nodes,
    required this.milestones,
    this.progress,
  });

  final Project project;
  final List<ProjectNode> nodes;
  final List<Milestone> milestones;
  final ProjectProgress? progress;
}

final projectDetailProvider = FutureProvider.autoDispose
    .family<ProjectDetailData, String>((ref, projectId) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.read(projectsRepositoryProvider);

  Project? project;
  var nodes = const <ProjectNode>[];

  final treeRes = await repo.projectTree(projectId);
  if (treeRes case ApiSuccess<ProjectTree>(:final data)) {
    project = data.project;
    nodes = flattenNodes(data.rootNodes);
  } else {
    // tree/ may be unavailable while the base resources work; fall back to the
    // project resource plus the flat node list and rebuild the hierarchy.
    final projectRes = await repo.getProject(projectId);
    switch (projectRes) {
      case ApiSuccess(:final data):
        project = data;
      case ApiFailure(:final error):
        throw error;
    }
    final listRes = await repo.listNodes(projectId: projectId);
    if (listRes case ApiSuccess(:final data)) {
      nodes = flattenNodes(data.items);
    }
  }

  final progressRes = await repo.projectProgress(projectId);
  final milestonesRes = await repo.listMilestones(projectId: projectId);
  final List<Milestone> milestones;
  switch (milestonesRes) {
    case ApiSuccess(:final data):
      milestones = data.items;
    case ApiFailure(:final error):
      throw error;
  }

  return ProjectDetailData(
    project: project,
    nodes: nodes,
    milestones: milestones,
    progress: progressRes.dataOrNull,
  );
});

// Project mutations -----------------------------------------------------------

Future<AppError?> saveProject(WidgetRef ref,
    {Project? existing, required ProjectDraft draft}) async {
  final repo = ref.read(projectsRepositoryProvider);
  final res = existing == null
      ? await repo.createProject(draft)
      : await repo.updateProject(existing.id, draft.toJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(projectsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> deleteProject(WidgetRef ref, String id) async {
  final res = await ref.read(projectsRepositoryProvider).deleteProject(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(projectsControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> runProjectAction(
  WidgetRef ref,
  String id, {
  required bool complete,
}) async {
  final res = await ref
      .read(projectsRepositoryProvider)
      .runProjectAction(id, complete ? 'complete' : 'cancel');
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(id));
  await ref.read(projectsControllerProvider.notifier).refresh();
  return null;
}

// Node mutations --------------------------------------------------------------

Future<AppError?> saveNode(
  WidgetRef ref, {
  required String projectId,
  ProjectNode? existing,
  required NodeDraft draft,
}) async {
  final repo = ref.read(projectsRepositoryProvider);
  final res = existing == null
      ? await repo.createNode(draft)
      : await repo.updateNode(existing.id, draft.toJson());
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}

Future<AppError?> setNodeActive(
  WidgetRef ref, {
  required String projectId,
  required ProjectNode node,
  required bool active,
}) async {
  final res = await ref
      .read(projectsRepositoryProvider)
      .updateNode(node.id, {'is_active': active});
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}

Future<AppError?> deleteNode(
  WidgetRef ref, {
  required String projectId,
  required String nodeId,
}) async {
  final res = await ref.read(projectsRepositoryProvider).deleteNode(nodeId);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}

// Milestone mutations ---------------------------------------------------------

Future<AppError?> saveMilestone(
  WidgetRef ref, {
  required String projectId,
  Milestone? existing,
  required MilestoneDraft draft,
  MilestoneStatus? status,
}) async {
  final repo = ref.read(projectsRepositoryProvider);
  final res = existing == null
      ? await repo.createMilestone(draft)
      : await repo.updateMilestone(existing.id, {
          ...draft.toJson(),
          if (status != null) 'status': status.wire,
        });
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}

Future<AppError?> runMilestoneAction(
  WidgetRef ref, {
  required String projectId,
  required String milestoneId,
  required String action,
}) async {
  final res = await ref
      .read(projectsRepositoryProvider)
      .runMilestoneAction(milestoneId, action);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}

Future<AppError?> deleteMilestone(
  WidgetRef ref, {
  required String projectId,
  required String milestoneId,
}) async {
  final res =
      await ref.read(projectsRepositoryProvider).deleteMilestone(milestoneId);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(projectDetailProvider(projectId));
  return null;
}
