import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/phase3/domain/phase3.dart';

void main() {
  group('18 gantt', () {
    final data = GanttData.fromData({
      'bars': [
        {
          'id': 'p1',
          'kind': 'project',
          'title': 'Germany move',
          'start_date': '2026-12-01',
          'target_date': '2027-04-20',
          'progress': 40,
        },
        {
          'id': 't1',
          'kind': 'task',
          'title': 'anabin check',
          'start_date': '2026-12-23',
          'due_date': '2026-12-30',
        },
        {
          'id': 't2',
          'kind': 'task',
          'title': 'Resume rewrite',
          'start_date': '2026-12-31',
          'due_date': '2027-01-15',
        },
        {
          'id': 't3',
          'kind': 'task',
          'title': 'Side quest',
          'start_date': '2026-12-24',
          'due_date': '2026-12-26',
        },
      ],
      'dependencies': [
        {'predecessor_id': 't1', 'successor_id': 't2'},
      ],
    });

    test('parses kinds, progress percent and Jalali axis', () {
      expect(data.bars, hasLength(4));
      expect(data.bars.first.kind, GanttKind.project);
      expect(data.bars.first.progress, 0.4);
      final (start, end) = data.axisRange;
      final segments = jalaliMonthSegments(start, end);
      // آذر 1405 … فروردین 1406 axis with Persian month names.
      expect(segments.first.labelFa, 'آذر');
      expect(segments.map((s) => s.labelFa), contains('دی'));
      expect(segments.last.year, 1406);
    });

    test('critical path is the longest dependency chain', () {
      expect(data.criticalPathIds, {'t1', 't2'});
      expect(data.bars.firstWhere((b) => b.id == 't2').critical, isTrue);
      expect(data.bars.firstWhere((b) => b.id == 't3').critical, isFalse);
    });

    test('dependents + shift proposal math', () {
      expect(data.dependentsOf('t1').map((b) => b.id), ['t2']);
      final only = data.shifted('t1', 3);
      expect(only.bars.firstWhere((b) => b.id == 't1').start.day, 26);
      expect(only.bars.firstWhere((b) => b.id == 't2').start.day, 31);
      final all = data.shifted('t1', 3, includeDependents: true);
      expect(
          all.bars.firstWhere((b) => b.id == 't2').start, DateTime(2027, 1, 3));
    });

    test('client fallback from existing dates', () {
      final fallback = GanttData.fromExisting(
        projects: [
          {
            'id': 'p1',
            'title': 'P',
            'start_date': '2026-12-01',
            'target_date': '2027-01-01'
          },
          {'id': 'p2', 'title': 'No dates'},
        ],
        tasks: [
          {'id': 't1', 'title': 'T', 'due_date': '2026-12-25'},
        ],
        dependencies: [
          {'predecessor_id': 'p1', 'successor_id': 't1'},
          {'predecessor_id': 'ghost', 'successor_id': 't1'},
        ],
      );
      expect(fallback.bars.map((b) => b.id), ['p1', 't1']);
      expect(fallback.dependencies, hasLength(1));
    });
  });

  group('19/32 capacity + workload', () {
    test('over capacity is red-flagged by fraction', () {
      final cap = DayCapacity.fromJson({
        'date': '2026-12-23',
        'capacity_minutes': 240,
        'planned_minutes': 360,
      });
      expect(cap.overCapacity, isTrue);
      expect(cap.freeMinutes, -120);
    });

    test('workload fallback from task estimates, Sat-Fri', () {
      // 2026-12-23 is a Wednesday; week starts Saturday 2026-12-19.
      final workload = WorkloadData.fromTaskEstimates(
        [
          (due: DateTime(2026, 12, 23), estimateMinutes: 600, done: false),
          (due: DateTime(2026, 12, 23), estimateMinutes: 60, done: true),
          (due: DateTime(2027, 1, 5), estimateMinutes: 60, done: false),
        ],
        anchor: DateTime(2026, 12, 23),
      );
      expect(workload.days, hasLength(7));
      expect(workload.days.first.date, DateTime(2026, 12, 19));
      expect(workload.overDays, hasLength(1));
      expect(workload.plannedTotal, 600);
    });
  });

  group('20/41/42 goal tree, KPI, confidence', () {
    test('nested tree with KR/project/habit + confidence trend', () {
      final tree = GoalTree.fromData({
        'roots': [
          {
            'id': 'g1',
            'title': 'Life in Germany',
            'kind': 'life',
            'progress': 0.3,
            'confidence_trend': [
              {'date': '2026-12-01', 'confidence': 50},
              {'date': '2026-12-20', 'confidence': 0.7},
            ],
            'children': [
              {'id': 'g2', 'title': 'Season goal', 'kind': 'season'},
            ],
            'key_results': [
              {'id': 'kr1', 'title': 'German A2'},
            ],
            'projects': [
              {'id': 'p1', 'title': 'Applications'},
            ],
            'habits': [
              {'id': 'h1', 'title': 'German daily'},
            ],
          },
        ],
      });
      final root = tree.roots.single;
      expect(root.confidence, 0.7);
      expect(confidenceLevel(root.confidence!), ConfidenceLevel.onTrack);
      expect(root.children.map((c) => c.kind),
          ['season', 'key_result', 'project', 'habit']);
    });

    test('flat goals nest by parent', () {
      final tree = GoalTree.fromFlatGoals([
        {'id': 'a', 'title': 'A'},
        {'id': 'b', 'title': 'B', 'parent_goal_id': 'a'},
        {'id': 'c', 'title': 'C', 'parent_goal_id': 'ghost'},
      ]);
      expect(tree.roots.map((r) => r.id), ['a', 'c']);
      expect(tree.roots.first.children.single.id, 'b');
    });

    test('standing KPI fraction + trend', () {
      final kpi = StandingKpi.fromJson({
        'id': 'k1',
        'name': 'Weight',
        'current_value': '80',
        'target_value': 75,
        'unit': 'kg',
        'trend': [84, 82, 80],
      });
      expect(kpi.fraction, greaterThan(1));
      expect(kpi.trend, [84, 82, 80]);
    });
  });

  group('23/49 graph', () {
    test('depth-2 nested graph + module colours', () {
      final graph = LocalGraph.fromData(
        {
          'center': {'type': 'project', 'id': 'p1', 'title': 'Move'},
          'neighbors': [
            {
              'type': 'goal',
              'id': 'g1',
              'title': 'Germany',
              'relation_type': 'serves',
              'neighbors': [
                {'type': 'habit', 'id': 'h1', 'title': 'German'},
              ],
            },
            {'type': 'contact', 'id': 'c1', 'title': 'Sara'},
          ],
        },
        centerType: 'project',
        centerId: 'p1',
      );
      expect(graph.atDepth(1), hasLength(2));
      expect(graph.atDepth(2).single.title, 'German');
      expect(graph.edges, hasLength(3));
      expect(moduleColorValue('goal'), isNot(moduleColorValue('contact')));
    });

    test('people network from shared groups', () {
      final graph = peopleNetworkGraph(
        [
          const ContactGroupInfo(
              id: 'gr1', name: 'Friends', memberIds: ['c1', 'c2']),
        ],
        {'c1': 'Sara', 'c2': 'Ali'},
      );
      expect(graph.nodes, hasLength(3));
      expect(graph.edges, hasLength(2));
    });
  });

  group('26/27 daily page + radar', () {
    test('daily page assembles sections', () {
      final daily = DailyPageData.fromData(
        {
          'blocks': [
            {
              'id': 'b1',
              'task_title': 'German',
              'start': '2026-12-23T19:00:00Z'
            },
          ],
          'habits': [
            {'id': 'h1', 'title': 'Gym', 'done': true},
          ],
          'spending': [
            {'id': 'x1', 'description': 'Books', 'amount': '500000'},
          ],
          'people_touched': [
            {'id': 'c1', 'name': 'Sara'},
          ],
          'journal': 'Good day',
          'spent_total': '500000',
        },
        date: DateTime(2026, 12, 23),
      );
      expect(daily.blocks.single.title, 'German');
      expect(daily.habits.single.done, isTrue);
      expect(daily.journal, 'Good day');
      expect(daily.people.single.title, 'Sara');
    });

    test('radar normalizes and flags neglected', () {
      final balance = areaBalanceFromData({
        'areas': [
          {'area_id': 'a1', 'name': 'Work', 'activity_count': 40},
          {'area_id': 'a2', 'name': 'Health', 'activity_count': 4},
          {'area_id': 'a3', 'name': 'Money', 'activity_count': 20},
        ],
      });
      expect(balance.first.score, 1);
      expect(balance[1].neglected, isTrue);
      expect(balance[2].score, 0.5);
    });
  });

  group('29/30/31 rolls, ritual, proposal', () {
    test('rollover count spellings', () {
      expect(rolloverCountOf({'rollover_count': 3}), 3);
      expect(rolloverCountOf({'rolled_count': '2'}), 2);
      expect(rolloverCountOf({}), 0);
    });

    test('ritual selected minutes vs capacity', () {
      final ritual = RitualData.fromData({
        'candidates': [
          {
            'task_id': 't1',
            'title': 'A',
            'estimate_minutes': 120,
            'selected': true,
            'rollover_count': 2
          },
          {'task_id': 't2', 'title': 'B', 'estimate_minutes': 60},
        ],
        'capacity': {'capacity_minutes': 90},
      });
      expect(ritual.selectedMinutes, 120);
      expect(ritual.overCapacity, isTrue);
      expect(ritual.candidates.first.rolloverCount, 2);
    });

    test('local packing respects work window + flags risk', () {
      // Wednesday 2026-12-23 is a workday: blocks start 18:00.
      final proposal = ScheduleProposal.packLocally(
        [
          (
            id: 't1',
            title: 'German',
            estimateMinutes: 60,
            due: DateTime(2026, 12, 23, 23)
          ),
          (
            id: 't2',
            title: 'OSS',
            estimateMinutes: 600,
            due: DateTime(2026, 12, 23, 23)
          ),
        ],
        day: DateTime(2026, 12, 23),
        capacityMinutes: 240,
      );
      expect(proposal.blocks.first.start.hour, 18);
      expect(proposal.isOvercommitted, isTrue);
      expect(proposal.atRiskTaskIds, contains('t2'));
      final decided =
          proposal.decide(proposal.blocks.first.id, ProposalDecision.accepted);
      expect(decided.blocks.first.decision, ProposalDecision.accepted);
    });

    test('deadline at risk math', () {
      expect(
        deadlineAtRisk(
          remainingMinutes: 2000,
          due: DateTime(2026, 12, 25),
          now: DateTime(2026, 12, 23),
          dailyFreeMinutes: 240,
        ),
        isTrue,
      );
      expect(
        deadlineAtRisk(
          remainingMinutes: 120,
          due: DateTime(2027, 1, 20),
          now: DateTime(2026, 12, 23),
        ),
        isFalse,
      );
    });
  });

  group('34/37 recurring + health', () {
    test('past pending occurrence reads missed; statuses parse', () {
      final rule = RecurringTaskRule.fromJson({
        'id': 'r1',
        'title': 'Weekly review',
        'recurrence_rule': 'FREQ=WEEKLY;BYDAY=FR',
        'occurrences': [
          {'id': 'o1', 'date': '2020-01-03', 'status': 'pending'},
          {'id': 'o2', 'date': '2999-01-01', 'status': 'skipped'},
          {'id': 'o3', 'date': '2999-01-08', 'status': 'done'},
        ],
      });
      expect(rule.occurrences[0].status, OccurrenceStatus.missed);
      expect(rule.occurrences[1].status, OccurrenceStatus.skipped);
      expect(rule.occurrences[2].status, OccurrenceStatus.done);
    });

    test('health spark values', () {
      expect(
          HealthCheckin.fromJson({'id': '1', 'level': 'good'}).sparkValue, 1);
      expect(HealthCheckin.fromJson({'id': '2', 'health': 'red'}).level,
          HealthLevel.bad);
    });
  });

  group('48 person events', () {
    test('birthday next occurrence rolls to next year', () {
      final event = PersonEvent.fromJson({
        'id': 'e1',
        'contact_id': 'c1',
        'title': 'Birthday',
        'event_type': 'birthday',
        'date': '1995-12-01',
      });
      expect(event.isBirthday, isTrue);
      expect(
          event.nextOccurrence(DateTime(2026, 12, 23)), DateTime(2027, 12, 1));
    });
  });

  group('50-53 envelopes', () {
    test('monthly share computed over Jalali months', () {
      final target = DateTime.now().add(const Duration(days: 180));
      final envelope = Envelope(
        id: 'e1',
        name: 'Nowruz trip',
        kind: EnvelopeKind.sinkingFund,
        balance: '6000000',
        targetAmount: '30000000',
        targetDate: target,
      );
      // ~6 Jalali months left → ~4,000,000 IRR/month.
      expect(envelope.computedMonthlyShareRial,
          inInclusiveRange(3000000, 5000000));
      expect(envelope.fundedFraction, 0.2);
    });

    test('server monthly share wins; overspend + cover trade-off', () {
      final food = Envelope.fromJson({
        'id': 'e1',
        'name': 'Food',
        'balance': '-500000',
        'monthly_share': '8000000',
      });
      expect(food.isOverspent, isTrue);
      expect(food.overspendRial, 500000);
      expect(food.computedMonthlyShareRial, 8000000);
      final fun = Envelope(id: 'e2', name: 'Fun', balance: '2000000');
      final result = coverOverspend(source: fun, target: food);
      expect(result.movedRial, 500000);
      expect(result.source.balance, '1500000');
      expect(result.target.balance, '0');
      expect(result.target.isOverspent, isFalse);
    });

    test('unassigned fallback is zero-based', () {
      final unassigned = UnassignedMoney.fromBalances(
        accountBalances: ['100000000', '50000000'],
        envelopes: const [
          Envelope(id: 'e1', name: 'Rent', balance: '40000000'),
          Envelope(id: 'e2', name: 'Food', balance: '10000000'),
        ],
      );
      expect(unassigned.amountRial, 100000000);
    });
  });

  group('58 note convert', () {
    test('parses mentions, Jalali date and Rial amount', () {
      final draft = parseNoteConvert(
        ConvertKind.expense,
        title: 'Translation fee',
        body: 'Pay [[Sara]] 12,500,000 ریال by 15 دی 1405',
      );
      expect(draft.mentions, ['Sara']);
      expect(draft.amountRial, 12500000);
      expect(draft.date, isNotNull);
      // 15 دی 1405 = 2027-01-05.
      expect(draft.date, DateTime(2027, 1, 5));
      expect(draft.toJson()['currency_code'], 'IRR');
    });

    test('Jalali ISO-like date converts', () {
      final draft = parseNoteConvert(ConvertKind.task,
          title: 'Apply', body: 'deadline 1405-10-15');
      expect(draft.date, DateTime(2027, 1, 5));
    });
  });

  group('63 capture + triage', () {
    test('rule suggestions', () {
      expect(suggestCaptureKind('خریدم 500000 ریال کتاب'), CaptureKind.expense);
      expect(suggestCaptureKind('جلسه با تیم فردا'), CaptureKind.event);
      expect(suggestCaptureKind('ایده: اپ عادت'), CaptureKind.note);
      expect(suggestCaptureKind('Send resume'), CaptureKind.task);
    });

    test('inbox parse keeps server suggestion', () {
      final items = inboxFromData({
        'items': [
          {'id': 'i1', 'text': 'Call Sara', 'suggested_kind': 'person'},
          {'id': 'i2', 'text': '500000 ریال تاکسی'},
        ],
      });
      expect(items.first.suggestedKind, CaptureKind.person);
      expect(items.last.suggestedKind, CaptureKind.expense);
    });
  });
}
