import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/projects/data/projects_repository.dart';
import 'package:personal_os/features/projects/domain/project.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  group('Project', () {
    test('fromJson parses ProjectSerializer payload with nulls', () {
      final project = Project.fromJson({
        'id': 'p-1',
        'owner': 'u-1',
        'title': 'Personal OS',
        'description': 'Workspace',
        'status': 'in_progress',
        'priority': 'urgent',
        'start_date': null,
        'target_date': '2027-01-15T10:00:00Z',
        'completed_at': null,
        'budget': '1200.50',
        'budget_currency': 'USD',
        'color': '#6366f1',
        'icon': '',
        'workflow_stages': ['backlog', 'done'],
        'node_count': 4,
        'milestone_count': 2,
        'created_at': '2026-12-18T09:00:00Z',
        'updated_at': '2026-12-18T09:00:00Z',
      });

      expect(project.id, 'p-1');
      expect(project.title, 'Personal OS');
      expect(project.status, ProjectStatus.inProgress);
      expect(project.priority, ProjectPriority.urgent);
      expect(project.startDate, isNull);
      expect(project.targetDate?.toUtc(), DateTime.utc(2027, 1, 15, 10));
      expect(project.budget, 1200.5);
      expect(project.workflowStages, ['backlog', 'done']);
      expect(project.nodeCount, 4);
      expect(project.milestoneCount, 2);
      expect(project.isClosed, isFalse);
    });

    test('fromJson tolerates missing id, unknown enums and name alias', () {
      final project = Project.fromJson({'name': 'Renamed', 'status': 'weird', 'priority': 'weird'});

      expect(project.id, '');
      expect(project.title, 'Renamed');
      expect(project.status, ProjectStatus.idea);
      expect(project.priority, ProjectPriority.medium);
      expect(project.nodeCount, 0);
      expect(project.milestoneCount, 0);
      expect(project.workflowStages, isEmpty);
    });

    test('complete and cancelled projects are closed', () {
      expect(Project.fromJson({'status': 'completed'}).isClosed, isTrue);
      expect(Project.fromJson({'status': 'cancelled'}).isClosed, isTrue);
    });
  });

  group('ProjectNode', () {
    test('fromJson parses list-shape keys (project_id / parent_id)', () {
      final node = ProjectNode.fromJson({
        'id': 'n-1',
        'project_id': 'p-1',
        'parent_id': 'n-0',
        'name': 'Backend',
        'description': 'API',
        'is_active': false,
        'sort_order': 3,
        'workflow_stage': 'in_progress',
      });

      expect(node.id, 'n-1');
      expect(node.projectId, 'p-1');
      expect(node.parentId, 'n-0');
      expect(node.name, 'Backend');
      expect(node.isActive, isFalse);
      expect(node.sortOrder, 3);
      expect(node.workflowStage, WorkflowStage.inProgress);
      expect(node.children, isEmpty);
    });

    test('fromJson parses serializer-shape keys (project / parent) with missing id', () {
      final node = ProjectNode.fromJson({'project': 'p-2', 'parent': null, 'name': 'Root'});

      expect(node.id, '');
      expect(node.projectId, 'p-2');
      expect(node.parentId, isNull);
      expect(node.isActive, isTrue);
      expect(node.workflowStage, WorkflowStage.backlog);
    });

    test('tree payload children parse recursively and flatten pins parent ids', () {
      final tree = ProjectTree.fromJson({
        'project': {'id': 'p-1', 'title': 'Project'},
        'root_nodes': [
          {
            'id': 'n-1',
            'project': 'p-1',
            'parent': null,
            'name': 'Root',
            'children': [
              {
                'id': 'n-2',
                'project': 'p-1',
                'name': 'Child without parent key',
                'children': [
                  {'id': 'n-3', 'project': 'p-1', 'parent': 'n-2', 'name': 'Grandchild'},
                ],
              },
            ],
          },
        ],
      });

      expect(tree.project.title, 'Project');
      expect(tree.rootNodes, hasLength(1));
      expect(tree.rootNodes.first.children, hasLength(1));
      expect(tree.rootNodes.first.children.first.children, hasLength(1));

      final flat = flattenNodes(tree.rootNodes);
      expect(flat.map((n) => n.id), ['n-1', 'n-2', 'n-3']);
      expect(flat[1].parentId, 'n-1');
      expect(flat[2].parentId, 'n-2');
    });
  });

  group('Milestone', () {
    test('fromJson parses list-shape keys and computes overdue', () {
      final milestone = Milestone.fromJson({
        'id': 'm-1',
        'project_id': 'p-1',
        'project_node_id': 'n-1',
        'title': 'Beta',
        'description': '',
        'status': 'in_progress',
        'due_date': '2020-01-01T00:00:00Z',
        'completed_at': null,
      });

      expect(milestone.id, 'm-1');
      expect(milestone.projectId, 'p-1');
      expect(milestone.projectNodeId, 'n-1');
      expect(milestone.status, MilestoneStatus.inProgress);
      expect(milestone.isOverdue, isTrue);
      expect(milestone.status.isClosed, isFalse);
    });

    test('completed or cancelled milestones are never overdue', () {
      final due = DateTime.now().subtract(const Duration(days: 3)).toUtc().toIso8601String();
      expect(Milestone.fromJson({'id': 'm', 'status': 'completed', 'due_date': due}).isOverdue, isFalse);
      expect(Milestone.fromJson({'id': 'm', 'status': 'cancelled', 'due_date': due}).isOverdue, isFalse);
      expect(Milestone.fromJson({'id': 'm', 'status': 'not_started'}).isOverdue, isFalse);
    });
  });

  group('Progress', () {
    test('fromJson reads server-computed values', () {
      final progress = ProjectProgress.fromJson({
        'project_id': 'p-1',
        'total_nodes': 4,
        'completed_nodes': 1,
        'in_progress_nodes': 2,
        'total_milestones': 3,
        'completed_milestones': 1,
        'overall_progress': 25.0,
      });

      expect(progress.projectId, 'p-1');
      expect(progress.totalNodes, 4);
      expect(progress.completedNodes, 1);
      expect(progress.inProgressNodes, 2);
      expect(progress.totalMilestones, 3);
      expect(progress.completedMilestones, 1);
      expect(progress.overallProgress, 25.0);
    });
  });

  group('Drafts', () {
    test('ProjectDraft.toJson trims text, emits wire dates and omits empty optionals', () {
      final json = ProjectDraft(
        title: '  Launch  ',
        description: '  Notes ',
        status: ProjectStatus.planning,
        priority: ProjectPriority.high,
        startDate: DateTime.utc(2026, 12, 20, 8, 30),
        budgetCurrency: 'USD',
      ).toJson();

      expect(json['title'], 'Launch');
      expect(json['description'], 'Notes');
      expect(json['status'], 'planning');
      expect(json['priority'], 'high');
      expect(json['start_date'], '2026-12-20T08:30:00Z');
      expect(json['target_date'], isNull);
      expect(json.containsKey('budget'), isFalse);
      expect(json.containsKey('color'), isFalse);
      expect(json.containsKey('icon'), isFalse);
      expect(json.containsKey('workflow_stages'), isFalse);
    });

    test('NodeDraft.toJson uses create serializer keys', () {
      final json = NodeDraft(
        projectId: 'p-1',
        parentId: 'n-1',
        name: '  Design ',
        description: ' UI ',
        workflowStage: WorkflowStage.review,
        sortOrder: 2,
      ).toJson();

      expect(json['project'], 'p-1');
      expect(json['parent'], 'n-1');
      expect(json['name'], 'Design');
      expect(json['description'], 'UI');
      expect(json['workflow_stage'], 'review');
      expect(json['sort_order'], 2);
      expect(json['is_active'], isTrue);
      expect(json.containsKey('color'), isFalse);
    });

    test('MilestoneDraft.toJson uses create serializer keys', () {
      final due = DateTime.utc(2026, 12, 24, 12);
      final json = MilestoneDraft(
        projectId: 'p-1',
        projectNodeId: 'n-1',
        title: '  Ship ',
        description: ' Release ',
        dueDate: due,
      ).toJson();

      expect(json['project'], 'p-1');
      expect(json['project_node'], 'n-1');
      expect(json['title'], 'Ship');
      expect(json['description'], 'Release');
      expect(json['due_date'], '2026-12-24T12:00:00Z');
    });
  });

  group('ProjectsRepository pagination', () {
    test('listNodes fetches every page at the backend page-size cap', () async {
      final requested = <Map<String, dynamic>>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        requested.add(Map<String, dynamic>.from(options.queryParameters));
        final page = options.queryParameters['page'] as int;
        Map<String, dynamic> node(String id) => {'id': id, 'project_id': 'p-1', 'name': id};
        return _json({
          'items': page == 1 ? [node('n-1'), node('n-2')] : [node('n-3')],
          'total': 3,
          'page': page,
          'page_size': 100,
          'total_pages': 2,
          'has_next': page == 1,
          'has_previous': page > 1,
        });
      });
      final api = ApiClient.create(
        tokens: MemoryTokenStore(),
        onSessionExpired: () async {},
        dio: dio,
        baseUrl: 'http://test/api/v1',
      );
      final repo = ProjectsRepository(api);

      // Even a caller asking for 200 must be clamped to the cap of 100,
      // and the second page must be fetched instead of truncating.
      final result = await repo.listNodes(projectId: 'p-1', pageSize: 200);

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull?.items.map((n) => n.id), ['n-1', 'n-2', 'n-3']);
      expect(result.dataOrNull?.total, 3);
      expect(requested.map((q) => q['page']), [1, 2]);
      expect(requested.every((q) => q['page_size'] == 100), isTrue);
    });
  });
}
