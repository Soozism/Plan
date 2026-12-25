import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/project.dart';

final projectsRepositoryProvider = Provider<ProjectsRepository>(
  (ref) => ProjectsRepository(ref.watch(apiClientProvider)),
);

/// Query for `GET /projects/projects/`.
class ProjectQuery {
  const ProjectQuery({
    this.search,
    this.statuses = const [],
    this.ordering,
    this.areaId,
    this.page = 1,
    this.pageSize = 50,
  });

  final String? search;
  final List<ProjectStatus> statuses;
  final String? ordering;
  final String? areaId;
  final int page;
  final int pageSize;

  ProjectQuery copyWith({int? page, String? areaId, bool clearArea = false}) =>
      ProjectQuery(
        search: search,
        statuses: statuses,
        ordering: ordering,
        areaId: clearArea ? null : (areaId ?? this.areaId),
        page: page ?? this.page,
        pageSize: pageSize,
      );

  Map<String, dynamic> toQuery() => {
        if (search != null && search!.trim().isNotEmpty)
          'search': search!.trim(),
        if (statuses.isNotEmpty) 'status': statuses.map((e) => e.wire).toList(),
        if (ordering != null && ordering!.isNotEmpty) 'ordering': ordering,
        if (areaId != null) 'area': areaId,
        'page': page,
        'page_size': clampPageSize(pageSize),
      };
}

Project _project(dynamic d) =>
    Project.fromJson(Map<String, dynamic>.from(d as Map));
ProjectNode _node(dynamic d) =>
    ProjectNode.fromJson(Map<String, dynamic>.from(d as Map));
Milestone _milestone(dynamic d) =>
    Milestone.fromJson(Map<String, dynamic>.from(d as Map));

class ProjectsRepository {
  ProjectsRepository(this._api);
  final ApiClient _api;

  // Projects -----------------------------------------------------------------

  Future<ApiResult<Paged<Project>>> listProjects(ProjectQuery query,
      {CancelToken? cancelToken}) {
    return _api.get<Paged<Project>>(
      ApiPaths.projects,
      query: query.toQuery(),
      cancelToken: cancelToken,
      decode: (data) => Paged.fromJson<Project>(
          Map<String, dynamic>.from(data as Map), Project.fromJson),
    );
  }

  Future<ApiResult<Project>> getProject(String id) =>
      _api.get<Project>('${ApiPaths.projects}$id/', decode: _project);

  Future<ApiResult<Project>> createProject(ProjectDraft draft) => _api
      .post<Project>(ApiPaths.projects, body: draft.toJson(), decode: _project);

  Future<ApiResult<Project>> updateProject(
          String id, Map<String, dynamic> patch) =>
      _api.patch<Project>('${ApiPaths.projects}$id/',
          body: patch, decode: _project);

  Future<ApiResult<void>> deleteProject(String id) =>
      _api.delete<void>('${ApiPaths.projects}$id/', decode: (_) {});

  /// `complete` or `cancel`.
  Future<ApiResult<Project>> runProjectAction(String id, String action) =>
      _api.post<Project>('${ApiPaths.projects}$id/$action/', decode: _project);

  Future<ApiResult<ProjectTree>> projectTree(String id) =>
      _api.get<ProjectTree>(
        '${ApiPaths.projects}$id/tree/',
        decode: (d) =>
            ProjectTree.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  Future<ApiResult<ProjectProgress>> projectProgress(String id) =>
      _api.get<ProjectProgress>(
        '${ApiPaths.projects}$id/progress/',
        decode: (d) =>
            ProjectProgress.fromJson(Map<String, dynamic>.from(d as Map)),
      );

  // Nodes --------------------------------------------------------------------

  /// Full node list for a project: fetches every page (backend caps
  /// page_size at [maxPageSize]) starting at [page], so projects with
  /// more than 100 nodes are not silently truncated.
  Future<ApiResult<Paged<ProjectNode>>> listNodes({
    required String projectId,
    String? parentId,
    bool? isActive,
    String? search,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<ProjectNode>(
      (p) => _api.get<Paged<ProjectNode>>(
        ApiPaths.projectNodes,
        query: {
          'project_id': projectId,
          'parent_id': parentId,
          'is_active': isActive == null ? null : (isActive ? 'true' : 'false'),
          'search': search,
          'page': p,
          'page_size': clampPageSize(pageSize),
        },
        cancelToken: cancelToken,
        decode: (data) => Paged.fromJson<ProjectNode>(
          Map<String, dynamic>.from(data as Map),
          ProjectNode.fromJson,
        ),
      ),
      startPage: page,
    );
  }

  Future<ApiResult<ProjectNode>> createNode(NodeDraft draft) =>
      _api.post<ProjectNode>(ApiPaths.projectNodes,
          body: draft.toJson(), decode: _node);

  Future<ApiResult<ProjectNode>> updateNode(
          String id, Map<String, dynamic> patch) =>
      _api.patch<ProjectNode>('${ApiPaths.projectNodes}$id/',
          body: patch, decode: _node);

  Future<ApiResult<void>> deleteNode(String id) =>
      _api.delete<void>('${ApiPaths.projectNodes}$id/', decode: (_) {});

  // Milestones ---------------------------------------------------------------

  /// Full milestone list for a project; see [listNodes] for pagination.
  Future<ApiResult<Paged<Milestone>>> listMilestones({
    required String projectId,
    String? projectNodeId,
    List<MilestoneStatus> statuses = const [],
    bool overdueOnly = false,
    String? ordering,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<Milestone>(
      (p) => _api.get<Paged<Milestone>>(
        ApiPaths.projectMilestones,
        query: {
          'project_id': projectId,
          'project_node_id': projectNodeId,
          if (statuses.isNotEmpty)
            'status': statuses.map((e) => e.wire).toList(),
          if (overdueOnly) 'overdue_only': 'true',
          'ordering': ordering,
          'page': p,
          'page_size': clampPageSize(pageSize),
        },
        cancelToken: cancelToken,
        decode: (data) => Paged.fromJson<Milestone>(
          Map<String, dynamic>.from(data as Map),
          Milestone.fromJson,
        ),
      ),
      startPage: page,
    );
  }

  Future<ApiResult<Milestone>> createMilestone(MilestoneDraft draft) =>
      _api.post<Milestone>(ApiPaths.projectMilestones,
          body: draft.toJson(), decode: _milestone);

  Future<ApiResult<Milestone>> updateMilestone(
          String id, Map<String, dynamic> patch) =>
      _api.patch<Milestone>('${ApiPaths.projectMilestones}$id/',
          body: patch, decode: _milestone);

  Future<ApiResult<void>> deleteMilestone(String id) =>
      _api.delete<void>('${ApiPaths.projectMilestones}$id/', decode: (_) {});

  /// `complete` or `cancel`.
  Future<ApiResult<Milestone>> runMilestoneAction(String id, String action) =>
      _api.post<Milestone>('${ApiPaths.projectMilestones}$id/$action/',
          decode: _milestone);
}
