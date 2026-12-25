import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/goals/data/goals_repository.dart';
import 'package:personal_os/features/goals/domain/goal.dart';

void main() {
  group('Goal', () {
    test('fromJson parses GoalSerializer payload with progress and nulls', () {
      final goal = Goal.fromJson({
        'id': 'g-1',
        'owner_id': 'u-1',
        'title': 'Launch MVP',
        'description': 'Ship the first version',
        'goal_type': 'short_term',
        'status': 'in_progress',
        'start_date': '2026-12-01T00:00:00Z',
        'target_date': '2027-03-31T00:00:00Z',
        'completed_at': null,
        'parent_goal_id': null,
        'project_id': 'p-1',
        'created_at': '2026-12-01T09:00:00Z',
        'updated_at': '2026-12-10T09:00:00Z',
        'progress': {
          'completed': 2,
          'total': 4,
          'percentage': '50.0',
          'is_complete': false,
        },
      });

      expect(goal.id, 'g-1');
      expect(goal.ownerId, 'u-1');
      expect(goal.title, 'Launch MVP');
      expect(goal.description, 'Ship the first version');
      expect(goal.goalType, GoalType.shortTerm);
      expect(goal.status, GoalStatus.inProgress);
      expect(goal.startDate!.toUtc(), DateTime.utc(2026, 12, 1));
      expect(goal.targetDate!.toUtc(), DateTime.utc(2027, 3, 31));
      expect(goal.completedAt, isNull);
      expect(goal.parentGoalId, isNull);
      expect(goal.projectId, 'p-1');
      expect(goal.createdAt, isNotNull);
      expect(goal.progress, isNotNull);
      expect(goal.progress!.completed, 2);
      expect(goal.progress!.total, 4);
      expect(goal.progress!.percentage, 50.0);
      expect(goal.progress!.isComplete, isFalse);
      expect(goal.isClosed, isFalse);
    });

    test('fromJson falls back to defaults for missing or unknown values', () {
      final goal = Goal.fromJson({
        'id': 'g-2',
        'title': 'Bare goal',
        'goal_type': 'unknown_type',
        'status': 'unknown_status',
        'parent_goal': 'g-parent',
        'progress': null,
      });

      expect(goal.goalType, GoalType.longTerm);
      expect(goal.status, GoalStatus.notStarted);
      expect(goal.parentGoalId, 'g-parent');
      expect(goal.projectId, isNull);
      expect(goal.progress, isNull);
      expect(goal.isClosed, isFalse);
      expect(Goal(id: 'x', status: GoalStatus.completed).isClosed, isTrue);
      expect(Goal(id: 'x', status: GoalStatus.cancelled).isClosed, isTrue);
    });
  });

  group('KeyResult', () {
    test('fromJson parses decimal strings and embedded goal reference', () {
      final kr = KeyResult.fromJson({
        'id': 'kr-1',
        'owner_id': 'u-1',
        'goal': 'g-1',
        'title': 'Signups',
        'description': 'New users',
        'key_result_type': 'number',
        'initial_value': '0.00',
        'current_value': '125.50',
        'target_value': '500.00',
        'unit': 'signups',
        'weight': 2,
        'created_at': '2026-12-02T09:00:00Z',
        'updated_at': '2026-12-12T09:00:00Z',
      });

      expect(kr.id, 'kr-1');
      expect(kr.goalId, 'g-1');
      expect(kr.keyResultType, KeyResultType.number);
      expect(kr.initialValue, 0);
      expect(kr.currentValue, 125.5);
      expect(kr.targetValue, 500);
      expect(kr.unit, 'signups');
      expect(kr.weight, 2);
      expect(kr.createdAt, isNotNull);
    });

    test('fromJson falls back when numbers and type are missing', () {
      final kr = KeyResult.fromJson({'id': 'kr-2', 'title': 'Empty', 'key_result_type': 'weird'});

      expect(kr.keyResultType, KeyResultType.number);
      expect(kr.initialValue, 0);
      expect(kr.currentValue, 0);
      expect(kr.targetValue, 0);
      expect(kr.weight, 1);
      expect(kr.goalId, '');
      expect(kr.updatedAt, isNull);
    });
  });

  group('GoalMilestone', () {
    test('fromJson parses status, due date and completion', () {
      final milestone = GoalMilestone.fromJson({
        'id': 'm-1',
        'owner_id': 'u-1',
        'goal_id': 'g-1',
        'title': 'Beta',
        'description': 'Public beta release',
        'status': 'overdue',
        'due_date': '2026-12-15T00:00:00Z',
        'completed_at': null,
        'created_at': '2026-12-01T09:00:00Z',
        'updated_at': '2026-12-01T09:00:00Z',
      });

      expect(milestone.id, 'm-1');
      expect(milestone.goalId, 'g-1');
      expect(milestone.status, MilestoneStatus.overdue);
      expect(milestone.dueDate!.toUtc(), DateTime.utc(2026, 12, 15));
      expect(milestone.completedAt, isNull);
    });

    test('fromJson uses pending for unknown status and empty for missing fields', () {
      final milestone = GoalMilestone.fromJson({'id': 'm-2', 'status': 'bogus'});

      expect(milestone.status, MilestoneStatus.pending);
      expect(milestone.title, '');
      expect(milestone.dueDate, isNull);
    });
  });

  group('GoalDetail', () {
    test('fromJson parses summary shape with embedded goal, lists and progress', () {
      final detail = GoalDetail.fromJson({
        'goal': {
          'id': 'g-1',
          'title': 'Launch MVP',
          'goal_type': 'objective',
          'status': 'in_progress',
        },
        'key_results': [
          {'id': 'kr-1', 'goal_id': 'g-1', 'title': 'Signups', 'target_value': '100'},
          {'id': 'kr-2', 'goal_id': 'g-1', 'title': 'Retention', 'key_result_type': 'percentage'},
        ],
        'milestones': [
          {'id': 'm-1', 'goal_id': 'g-1', 'title': 'Beta', 'status': 'completed'},
        ],
        'progress': {'completed': 1, 'total': 3, 'percentage': '33.33', 'is_complete': false},
      });

      expect(detail.goal.id, 'g-1');
      expect(detail.goal.goalType, GoalType.objective);
      expect(detail.keyResults, hasLength(2));
      expect(detail.keyResults.first.title, 'Signups');
      expect(detail.milestones, hasLength(1));
      expect(detail.milestones.first.status, MilestoneStatus.completed);
      expect(detail.progress!.completed, 1);
      expect(detail.progress!.total, 3);
      expect(detail.progress!.percentage, 33.33);
    });

    test('progress is null when absent and lists default to empty', () {
      final detail = GoalDetail.fromJson({
        'goal': {'id': 'g-2', 'title': 'Flat'},
        'key_results': null,
        'milestones': null,
        'progress': null,
      });

      expect(detail.goal.id, 'g-2');
      expect(detail.keyResults, isEmpty);
      expect(detail.milestones, isEmpty);
      expect(detail.progress, isNull);
    });
  });

  group('GoalProgress', () {
    test('fromJson uses defaults for missing fields', () {
      final progress = GoalProgress.fromJson({'completed': '3', 'total': 5});

      expect(progress.completed, 3);
      expect(progress.total, 5);
      expect(progress.percentage, 0);
      expect(progress.isComplete, isFalse);
    });
  });

  group('Drafts', () {
    test('GoalDraft.toJson trims and formats dates', () {
      final draft = GoalDraft(
        title: '  Launch  ',
        goalType: GoalType.shortTerm,
        description: ' Make it real ',
        startDate: DateTime(2026, 12, 1),
        targetDate: DateTime(2027, 3, 31),
        parentGoalId: 'g-parent',
        projectId: 'p-1',
      );

      expect(draft.toJson(), {
        'title': 'Launch',
        'goal_type': 'short_term',
        'description': 'Make it real',
        'start_date': '2026-12-01',
        'target_date': '2027-03-31',
        'parent_goal_id': 'g-parent',
        'project_id': 'p-1',
        'area_id': null,
        'tag_ids': <String>[],
      });
    });

    test('GoalDraft.toJson sends nulls for optional blank fields', () {
      final json = const GoalDraft(title: 'Minimal').toJson();

      expect(json['goal_type'], 'long_term');
      expect(json['description'], '');
      expect(json['start_date'], isNull);
      expect(json['target_date'], isNull);
      expect(json['parent_goal_id'], isNull);
      expect(json['project_id'], isNull);
    });

    test('KeyResultDraft toJson and toUpdateJson differ by type and initial value', () {
      final draft = KeyResultDraft(
        goalId: 'g-1',
        title: ' Signups ',
        description: ' New users ',
        keyResultType: KeyResultType.currency,
        initialValue: 10,
        targetValue: 500.5,
        unit: ' USD ',
        weight: 3,
      );

      expect(draft.toJson(), {
        'goal_id': 'g-1',
        'title': 'Signups',
        'description': 'New users',
        'key_result_type': 'currency',
        'initial_value': 10.0,
        'target_value': 500.5,
        'unit': 'USD',
        'weight': 3,
      });
      expect(draft.toUpdateJson(), {
        'title': 'Signups',
        'description': 'New users',
        'target_value': 500.5,
        'unit': 'USD',
        'weight': 3,
      });
      expect(draft.toUpdateJson().containsKey('goal_id'), isFalse);
      expect(draft.toUpdateJson().containsKey('key_result_type'), isFalse);
      expect(draft.toUpdateJson().containsKey('initial_value'), isFalse);
    });

    test('MilestoneDraft formats due date and update omits goal id', () {
      final draft = MilestoneDraft(
        goalId: 'g-1',
        title: ' Beta ',
        description: ' Release ',
        dueDate: DateTime(2026, 12, 15),
      );

      expect(draft.toJson(), {
        'goal_id': 'g-1',
        'title': 'Beta',
        'description': 'Release',
        'due_date': '2026-12-15',
      });
      expect(draft.toUpdateJson(), {
        'title': 'Beta',
        'description': 'Release',
        'due_date': '2026-12-15',
      });
      expect(const MilestoneDraft(goalId: 'g-1').toUpdateJson()['due_date'], isNull);
    });
  });

  group('GoalsQuery and enums', () {
    test('toQuery includes only set filters', () {
      expect(const GoalsQuery().toQuery(), isEmpty);
      expect(
        const GoalsQuery(status: GoalStatus.onHold, goalType: GoalType.objective).toQuery(),
        {'status': 'on_hold', 'goal_type': 'objective'},
      );
      expect(const GoalsQuery(status: GoalStatus.completed).toQuery(), {'status': 'completed'});
    });

    test('fromWire maps unknown values to defaults', () {
      expect(GoalType.fromWire('objective'), GoalType.objective);
      expect(GoalType.fromWire('nope'), GoalType.longTerm);
      expect(GoalStatus.fromWire('completed'), GoalStatus.completed);
      expect(GoalStatus.fromWire(null), GoalStatus.notStarted);
      expect(KeyResultType.fromWire('percentage'), KeyResultType.percentage);
      expect(KeyResultType.fromWire(''), KeyResultType.number);
      expect(MilestoneStatus.fromWire('in_progress'), MilestoneStatus.inProgress);
      expect(MilestoneStatus.fromWire('future'), MilestoneStatus.pending);
    });
  });
}
