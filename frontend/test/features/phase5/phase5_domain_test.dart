import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/config/env.dart';
import 'package:personal_os/features/ai_assistant/domain/ai_conversation.dart';
import 'package:personal_os/features/phase5/domain/phase5.dart';
import 'package:personal_os/features/voice/domain/voice.dart';

void main() {
  group('citations', () {
    test('parses alias keys, nested refs and flat linked ids, deduped', () {
      final refs = citationsFrom({
        'citations': [
          {'entity_type': 'project', 'entity_id': 'p1', 'title': 'Migration'},
          {
            'entity': {'type': 'goal', 'id': 'g1', 'title': 'Germany'}
          },
          {'type': 'project', 'id': 'p1', 'title': 'Migration'},
        ],
        'linked_note_id': 'n1',
        'linked_title': 'Meeting notes',
      });
      expect(refs.map((r) => r.key), ['project:p1', 'goal:g1', 'note:n1']);
      expect(routeForCitation(refs.first), '/projects/p1');
    });
  });

  group('day plan', () {
    test('parses proposal with mode, capacity and block citations', () {
      final plan = DayPlanProposal.fromData({
        'mode': 'local_rule_based',
        'capacity': {'capacity_minutes': 300},
        'blocks': [
          {
            'id': 'b1',
            'task_id': 't1',
            'title': 'German',
            'start': '2026-12-23T18:00:00',
            'end': '2026-12-23T19:00:00',
            'reason': 'due today',
            'citations': [
              {'type': 'goal', 'id': 'g1', 'title': 'Germany goal'}
            ],
          },
        ],
      }, date: DateTime(2026, 12, 23));
      expect(plan.isLocal, isTrue);
      expect(plan.capacityMinutes, 300);
      expect(plan.keptMinutes, 60);
      expect(plan.blocks.single.citations.single.title, 'Germany goal');
      final tweaked = plan.blocks.single
          .tweaked(start: DateTime(2026, 12, 23, 20), minutes: 30);
      expect(tweaked.minutes, 30);
      expect(tweaked.start.hour, 20);
    });

    test('pending provider is honest', () {
      final plan = DayPlanProposal.fromData({
        'mode': 'pending_provider',
        'pending_reason': 'no LLM key configured',
        'blocks': [],
      }, date: DateTime(2026, 12, 23));
      expect(plan.isPending, isTrue);
      expect(plan.pendingReason, contains('no LLM key'));
    });
  });

  group('weekly narrative', () {
    test('sections, rials and citations', () {
      final n = WeeklyNarrative.fromData({
        'week_start': '2026-12-19',
        'week_end': '2026-12-25',
        'spent_irr': '2500000',
        'tasks_done': 4,
        'sections': [
          {
            'title': 'Money',
            'body': 'Spent on translation.',
            'refs': [
              {'type': 'transaction', 'id': 'x1', 'title': 'Translation fee'}
            ],
          },
        ],
      });
      expect(n.spentRial, '2500000');
      expect(n.tasksDone, 4);
      expect(n.sections.single.citations.single.type, 'transaction');
    });
  });

  group('approvals + chat citations + voice link', () {
    test('approval execution result parses', () {
      final a = AiApproval.fromJson({
        'id': 'a1',
        'status': 'approved',
        'action_type': 'create_task',
        'result': {'summary': 'Task created'},
        'entity': {'type': 'task', 'id': 't9', 'title': 'Send resume'},
      });
      expect(a.isExecuted, isTrue);
      expect(a.resultSummary, 'Task created');
      expect(a.resultEntity?.id, 't9');
    });

    test('message citations parse', () {
      final m = AiMessage.fromJson({
        'id': 'm1',
        'role': 'assistant',
        'content': 'Your migration project is on track.',
        'citations': [
          {'type': 'project', 'id': 'p1', 'title': 'Migration'}
        ],
      });
      expect(m.citations.single.title, 'Migration');
    });

    test('transcription linked entity + pending status', () {
      final t = Transcription.fromJson({
        'id': 'v1',
        'status': 'pending',
        'status_reason': 'STT provider not configured',
        'linked_entity': {'type': 'note', 'id': 'n1', 'title': 'Idea'},
      });
      expect(t.isTerminal, isFalse);
      expect(t.linkedEntity?.key, 'note:n1');
    });
  });

  group('integration reconcile: canonical backend paths', () {
    test('phase 2-4 paths match backend README/urls', () {
      expect(ApiPaths.financeCashflowSeries, '/analytics/charts/cashflow/');
      expect(ApiPaths.financeSpendByCategory,
          '/analytics/charts/spend-by-category/');
      expect(ApiPaths.financeSpendByProject,
          '/analytics/charts/spend-by-project/');
      expect(ApiPaths.financeNetWorthSeries, '/analytics/charts/net-worth/');
      expect(ApiPaths.plannerCapacity, '/planner/workload/');
      expect(ApiPaths.plannerDailyPage, '/core/daily-page/');
      expect(ApiPaths.ritualMorning, '/planner/rituals/morning/');
      expect(ApiPaths.ritualEvening, '/planner/rituals/evening/');
      expect(ApiPaths.scheduleProposal, '/planner/auto-schedule/propose/');
      expect(ApiPaths.financeUnassigned, '/finance/zero-based/');
      expect(ApiPaths.coreInbox, '/core/capture/inbox/');
      expect(ApiPaths.coreInboxItem('x'), '/core/capture/x/triage/');
      expect(ApiPaths.standingKpis, '/goals/kpis/');
      expect(ApiPaths.keyResultCheckins('k'), '/goals/key-results/k/checkins/');
      expect(ApiPaths.relationsBoards, '/relations/canvas/boards/');
      expect(ApiPaths.relationsBoardCards('b'),
          '/relations/canvas/boards/b/cards/');
      expect(ApiPaths.habitSuggestions, '/habits/shrink-suggestions/');
      expect(ApiPaths.habitSuggestionAccept('h'),
          '/habits/habits/h/shrink-suggestion/apply/');
      expect(ApiPaths.habitSuggestionDismiss('h'),
          '/habits/habits/h/shrink-suggestion/dismiss/');
      expect(ApiPaths.coreRules, '/relations/rules/');
      expect(ApiPaths.coreRuleToggle('r'), '/relations/rules/r/toggle/');
      expect(ApiPaths.coreRuleRun('r'), '/relations/rules/r/run/');
      expect(ApiPaths.coreRuleRuns, '/relations/rules/runs/');
      expect(ApiPaths.analyticsYearHeatmap, '/analytics/heatmap/');
      expect(ApiPaths.analyticsAdherence, '/analytics/plan-adherence/');
    });
  });
}
