import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/boards/domain/boards.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/goals/domain/goal.dart';
import 'package:personal_os/features/habits/domain/habit.dart';
import 'package:personal_os/features/notes/domain/note.dart';
import 'package:personal_os/features/people/domain/contact.dart';
import 'package:personal_os/features/planner/domain/planner_task.dart';
import 'package:personal_os/features/projects/domain/project.dart';
import 'package:personal_os/features/search/domain/search_result.dart';

void main() {
  group('SavedView (15)', () {
    test('parses contract shape and round-trips', () {
      final view = SavedView.fromJson({
        'id': 'v1',
        'name': 'Board',
        'module': 'tasks',
        'layout': 'board',
        'group_by': 'status',
        'sort': '-created_at',
        'filter_json': {'blocked': true},
        'is_default': true,
      });
      expect(view.layout, ViewLayout.board);
      expect(view.groupBy, 'status');
      expect(view.filter['blocked'], true);
      expect(view.toJson()['filter_json'], {'blocked': true});
    });

    test('tolerates aliases', () {
      final view = SavedView.fromJson({
        'title': 'X',
        'entity_type': 'goals',
        'view_type': 'heatmap',
        'filters': {'a': 1},
      });
      expect(view.name, 'X');
      expect(view.module, 'goals');
      expect(view.layout, ViewLayout.heatmap);
    });
  });

  group('WeekBoard (17)', () {
    test('fills a Saturday-Friday week and moves cards', () {
      // 2026-12-23 is a Wednesday; week starts Saturday 2026-12-19.
      final board = WeekBoard.fromData(
        {
          'days': [
            {
              'date': '2026-12-23',
              'jalali_label': '2 Dey',
              'tasks': [
                {'id': 't1', 'title': 'Send resume', 'status': 'todo'},
              ],
              'habits': [
                {'id': 'h1', 'title': 'German'},
              ],
              'promises': [
                {'id': 'c1', 'title': 'Call Sara', 'context': 'referral'},
              ],
              'alerts': [
                {'id': 'b1', 'title': 'Envelope low'},
              ],
            },
          ],
        },
        anchor: DateTime(2026, 12, 23),
      );
      expect(board.days.length, 7);
      expect(board.days.first.date, DateTime(2026, 12, 19));
      expect(board.days.last.date, DateTime(2026, 12, 25));
      final wednesday = board.days[4];
      expect(wednesday.cards.length, 4);
      expect(wednesday.cards.first.kind, WeekCardKind.task);
      expect(wednesday.cards.first.draggable, isTrue);
      expect(wednesday.cards[1].draggable, isFalse);

      final moved = board.moveCard(wednesday.cards.first, board.days[5].date);
      expect(moved.days[4].cards.any((c) => c.id == 't1'), isFalse);
      expect(moved.days[5].cards.any((c) => c.id == 't1'), isTrue);
      // Original untouched (rollback source).
      expect(board.days[4].cards.any((c) => c.id == 't1'), isTrue);
    });
  });

  group('DashboardHome (25)', () {
    test('parses kpis, caps at 9, reads linked views', () {
      final home = DashboardHome.fromData({
        'kpis': [
          for (var i = 0; i < 12; i++)
            {
              'key': 'k$i',
              'label': 'KPI $i',
              'value': '$i',
              'delta': 1.5,
              'sparkline': [1, 2, 3],
            },
        ],
        'linked_views': {
          'today': [
            {'id': 't1', 'title': 'Today task'},
          ],
          'goals_at_risk': [
            {'id': 'g1', 'title': 'Germany'},
          ],
          'overdue_people': [
            {'id': 'c1', 'title': 'Sara'},
          ],
          'budget_alerts': [
            {'id': 'b1', 'title': 'Food envelope'},
          ],
          'projects_no_next_action': [
            {'id': 'p1', 'title': 'Personal OS'},
          ],
        },
      });
      expect(home.kpis.length, 9);
      expect(home.kpis.first.sparkline, [1, 2, 3]);
      expect(home.today.single.title, 'Today task');
      expect(home.goalsAtRisk.single.title, 'Germany');
      expect(home.overduePeople.single.title, 'Sara');
      expect(home.budgetAlerts.single.title, 'Food envelope');
      expect(home.projectsNoNextAction.single.title, 'Personal OS');
    });

    test('derives KPIs from legacy sections when kpis absent', () {
      final home = DashboardHome.fromData({
        'tasks': {'due_today_count': 3, 'overdue_count': 1},
        'habits': {'active_count': 5},
      });
      expect(home.kpis.map((k) => k.key),
          containsAll(['tasks_due_today', 'habits_active']));
    });
  });

  group('HabitHeatmap (21)', () {
    test('parses days/strength/streak', () {
      final heatmap = HabitHeatmap.fromData({
        'days': [
          {'date': '2026-12-21', 'count': 1},
          {'date': '2026-12-22', 'count': 0},
          {'date': '2026-12-23', 'count': 2},
        ],
        'strength': 0.72,
        'streak': 4,
      });
      expect(heatmap.days.length, 3);
      expect(heatmap.strength, 0.72);
      expect(heatmap.streak, 4);
      expect(heatmap.countByDate['2026-12-23'], 2);
    });

    test('strength decays instead of zeroing after a miss', () {
      final days = [
        for (var i = 0; i < 30; i++)
          HeatmapDay(date: DateTime(2026, 11, 1 + i), count: 1),
        HeatmapDay(date: DateTime(2026, 12, 1), count: 0),
      ];
      final strength = habitStrength(days);
      expect(strength, greaterThan(0.7));
      expect(strength, lessThanOrEqualTo(1));
    });
  });

  group('Orphans (14) and series (22)', () {
    test('orphan groups keep known order', () {
      final report = OrphanReport.fromData({
        'habits_without_goal': [
          {'id': 'h1', 'title': 'German'},
        ],
        'projects_without_next_action': [
          {'id': 'p1', 'title': 'Migration'},
        ],
      });
      expect(report.groups.first.key, 'projects_without_next_action');
      expect(report.total, 2);
      expect(report.isClean, isFalse);
    });

    test('series parses cashflow and category shapes', () {
      final cashflow = seriesFromData({
        'series': [
          {'date': '2026-12-01', 'income': '100', 'expenses': '40'},
        ],
      });
      expect(cashflow.single.net, 60);
      final spend = seriesFromData({
        'by_category': [
          {'category_name': 'Food', 'total': '5000'},
        ],
      });
      expect(spend.single.label, 'Food');
      expect(spend.single.value, 5000);
    });
  });

  group('Derivations (16/28/43/46)', () {
    test('horizon derive', () {
      final now = DateTime(2026, 12, 23);
      expect(
        Horizon.derive(status: 'inbox', now: now),
        Horizon.inbox,
      );
      expect(
        Horizon.derive(status: 'done', now: now),
        Horizon.logbook,
      );
      expect(
        Horizon.derive(
            status: 'todo', dueDate: DateTime(2026, 12, 23), now: now),
        Horizon.today,
      );
      expect(
        Horizon.derive(
            status: 'todo', startDate: DateTime(2027, 1, 5), now: now),
        Horizon.upcoming,
      );
      expect(Horizon.fromWire('this_evening'), Horizon.evening);
    });

    test('cadence derive', () {
      final now = DateTime(2026, 12, 23);
      expect(
        deriveCadence(
          cadenceDays: 30,
          lastTouch: DateTime(2026, 11, 1),
          now: now,
        ),
        CadenceStatus.overdue,
      );
      expect(
        deriveCadence(nextDue: DateTime(2026, 12, 27), now: now),
        CadenceStatus.thisWeek,
      );
      expect(
        deriveCadence(nextDue: DateTime(2027, 2, 1), now: now),
        CadenceStatus.good,
      );
      expect(deriveCadence(now: now), CadenceStatus.dormant);
    });

    test('goal health and funding', () {
      expect(
        deriveGoalHealth(
          status: 'in_progress',
          progress: 10,
          startDate: DateTime(2026, 1, 1),
          targetDate: DateTime(2026, 12, 31),
          now: DateTime(2026, 12, 23),
        ),
        GoalHealth.offTrack,
      );
      expect(
        deriveFunding(spent: 120, budget: 100),
        FundingStatus.overspent,
      );
      expect(deriveFunding(funded: 100, budget: 100), FundingStatus.funded);
      expect(deriveFunding(funded: 40, budget: 100), FundingStatus.partial);
      expect(deriveFunding(), FundingStatus.unfunded);
    });

    test('habit cap and strict goal', () {
      expect(habitCapReached(7), isTrue);
      expect(habitCapReached(6), isFalse);
      expect(
        strictGoalErrors(outcome: '', targetDate: null),
        containsAll(['outcome', 'target_date']),
      );
      expect(
        strictGoalErrors(
          outcome: 'Offer signed in Berlin',
          targetDate: DateTime(2027, 6, 1),
          keyResultCount: 3,
        ),
        isEmpty,
      );
      expect(
        strictGoalErrors(
          outcome: 'Offer signed in Berlin',
          targetDate: DateTime(2027, 6, 1),
          keyResultCount: 6,
        ),
        contains('key_results'),
      );
    });
  });

  group('Notes templates/PARA (56/57) and search ranking (65)', () {
    test('templates carry structure', () {
      expect(noteTemplateBody(NoteTemplate.meeting),
          contains('## Action items'));
      expect(noteTemplateBody(NoteTemplate.weeklyReview),
          contains('## Orphans'));
      expect(ParaBucket.fromWire('resources'), ParaBucket.resources);
      expect(ParaBucket.fromWire(null), ParaBucket.inbox);
    });

    test('ranked search prefers score then title match', () {
      final results = SearchResults.fromData({
        'groups': [
          {
            'type': 'finance',
            'total': 1,
            'items': [
              {'id': 'f1', 'title': 'Rent payment', 'score': 9},
            ],
          },
          {
            'type': 'task',
            'total': 2,
            'items': [
              {'id': 't1', 'title': 'Pay rent'},
              {'id': 't2', 'title': 'Rent'},
            ],
          },
        ],
      });
      final ranked = results.ranked('rent');
      expect(ranked.first.id, 'f1');
      expect(ranked[1].id, 't2');
      expect(ranked.first.route, '/finance');
    });
  });

  group('Phase-2 fields on existing models', () {
    test('task horizon/rollover/blocked', () {
      final task = PlannerTask.fromJson({
        'id': 't1',
        'title': 'X',
        'status': 'todo',
        'horizon': 'evening',
        'start_date': '2026-12-23T08:00:00Z',
        'rollover_count': 3,
        'is_blocked': true,
        'blocked_by': ['t0'],
        'is_next_action': false,
      });
      expect(task.horizon, 'evening');
      expect(task.rolloverCount, 3);
      expect(task.isBlocked, isTrue);
      expect(task.blockedByIds, ['t0']);
    });

    test('project outcome/stage, goal outcome, KR source', () {
      final project = Project.fromJson({
        'id': 'p1',
        'title': 'Migration',
        'outcome': 'Offer signed',
        'current_stage': 'review',
        'has_next_action': false,
      });
      expect(project.outcome, 'Offer signed');
      expect(project.currentStage, 'review');
      expect(project.hasNextAction, isFalse);

      final goal = Goal.fromJson({
        'id': 'g1',
        'title': 'Germany',
        'outcome': 'Working in Berlin',
        'health': 'at_risk',
      });
      expect(goal.health, 'at_risk');

      final kr = KeyResult.fromJson({
        'id': 'k1',
        'title': 'German B1',
        'current_value': 42,
        'source_type': 'habit_adherence',
        'source_id': 'h1',
      });
      expect(kr.sourceType, 'habit_adherence');
      expect(kr.currentValue, 42);
    });

    test('contact cadence, habit kind/cue/waitlist, note PARA, budget funding',
        () {
      final contact = Contact.fromJson({
        'id': 'c1',
        'first_name': 'Sara',
        'cadence_days': 30,
        'last_touch': '2026-11-20T10:00:00Z',
        'next_due': '2026-12-20T10:00:00Z',
        'cadence_status': 'overdue',
        'open_promise': 'Send CV',
      });
      expect(contact.cadenceDays, 30);
      expect(contact.cadenceStatus, 'overdue');
      expect(contact.openPromise, 'Send CV');

      final habit = Habit.fromJson({
        'id': 'h1',
        'title': 'German',
        'kind': 'build',
        'cue': 'After breakfast',
        'stack_period': 'morning',
        'is_waitlisted': true,
        'strength': 0.6,
      });
      expect(habit.cue, 'After breakfast');
      expect(habit.isWaitlisted, isTrue);

      final note = Note.fromJson({
        'id': 'n1',
        'title': 'Meeting',
        'para_bucket': 'projects',
        'template_type': 'meeting',
      });
      expect(note.paraBucket, 'projects');

      final budget = FinanceBudget.fromJson({
        'id': 'b1',
        'name': 'Food',
        'funding_status': 'partial',
        'funded_amount': '4000000',
        'target_amount': '10000000',
      });
      expect(budget.fundingStatus, 'partial');
      expect(budget.fundedAmount, '4000000');
    });

    test('finance gap models parse', () {
      final recurring = RecurringTransaction.fromJson({
        'id': 'r1',
        'name': 'Rent',
        'amount': '50000000',
        'frequency': 'monthly',
        'missed_periods': 2,
      });
      expect(recurring.missedPeriods, 2);
      final journal = JournalEntry.fromJson({
        'id': 'j1',
        'description': 'Salary',
        'total_debit': '100',
        'total_credit': '100',
        'lines': [
          {'account_name': 'Bank', 'debit': '100'},
        ],
      });
      expect(journal.isBalanced, isTrue);
      final rec = Reconciliation.fromJson({
        'id': 'x1',
        'statement_balance': '1000',
        'difference': '0',
        'status': 'completed',
      });
      expect(rec.status, 'completed');
    });
  });
}
