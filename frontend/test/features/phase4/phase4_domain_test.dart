import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/phase4/domain/phase4.dart';

void main() {
  group('24 canvas board parsing + migration template', () {
    test('parses cards/edges with aliases and live fields', () {
      final board = CanvasBoard.fromJson({
        'id': 'b1',
        'title': 'Germany',
        'kind': 'strategy',
        'cards': [
          {
            'id': 'c1',
            'entity_type': 'goal',
            'entity_id': 'g1',
            'title': 'Move to Germany',
            'status': 'on_track',
            'x': 40,
            'y': 80,
            'progress': 35,
          },
          {
            'id': 'c2',
            'entity': {'type': 'task', 'id': 't1', 'title': 'anabin'},
            'pos_x': '330',
            'pos_y': 80,
          },
        ],
        'edges': [
          {
            'id': 'e1',
            'source_card_id': 'c2',
            'target_card_id': 'c1',
            'relation_type': 'serves',
            'link_id': 'l9',
          },
        ],
      });
      expect(board.kind, BoardKind.strategy);
      expect(board.cards.first.progress, 0.35);
      expect(board.cards.last.title, 'anabin');
      expect(board.cards.last.x, 330);
      expect(board.edges.single.label, 'serves');
      expect(board.edges.single.converted, isTrue);
      expect(board.cardById('c1')!.route, '/goals/g1');
    });

    test('migration template is a usable anabin→interview chain', () {
      final template = migrationStrategyTemplate();
      expect(template.cards.map((c) => c.title), [
        contains('anabin'),
        contains('Resume'),
        contains('Apply'),
        contains('Interview'),
      ]);
      expect(template.edges, hasLength(3));
      expect(template.edges.every((e) => e.label == 'blocks'), isTrue);
      // Cards march left→right so the path reads in order.
      final xs = template.cards.map((c) => c.x).toList();
      expect(xs, orderedEquals([...xs]..sort()));
    });
  });

  group('33 estimate bias', () {
    test('fromTasks groups by project/tag and pads', () {
      final bias = EstimateBias.fromTasks(
        [
          {
            'estimated_duration': 60,
            'actual_duration': 90,
            'project_id': 'p1',
            'tags': ['deep'],
          },
          {
            'estimated_duration': '01:00:00',
            'actual_duration': '01:30:00',
            'project_id': 'p1',
            'tag_ids': ['deep'],
          },
          {
            'estimated_duration': 30,
            'actual_duration': 30,
            'project_id': 'p2',
          },
          {'estimated_duration': 45}, // no actual: ignored
        ],
        projectNames: {'p1': 'Germany move'},
        tagNames: {'deep': 'deep-work'},
      );
      expect(bias.overall!.samples, 3);
      expect(bias.overall!.ratio, closeTo(210 / 150, 0.001));
      final project = bias.byProject.firstWhere((s) => s.key == 'p1');
      expect(project.label, 'Germany move');
      expect(project.biasPercent, closeTo(50, 0.1));
      expect(bias.byTag.single.label, 'deep-work');
      // Project slice needs ≥3 samples; falls back to overall pad.
      expect(bias.padFactorFor(projectId: 'p1'), closeTo(1.4, 0.001));
      expect(bias.overall!.padded(60), 84);
    });

    test('parses server shape with ratio-only slices', () {
      final bias = EstimateBias.fromData({
        'overall': {'samples': 12, 'estimate_minutes': 600, 'ratio': 1.25},
        'by_project': [
          {
            'project_id': 'p1',
            'project_name': 'X',
            'samples': 5,
            'estimate_minutes': 300,
            'actual_minutes': 450
          },
        ],
      });
      expect(bias.overall!.actualMinutes, 750);
      expect(bias.padFactorFor(projectId: 'p1'), 1.5);
    });
  });

  group('45 habit shrink', () {
    test('shrink target halves to friendly steps', () {
      expect(HabitSuggestion.shrinkTarget(30), 15);
      expect(HabitSuggestion.shrinkTarget(25), 15);
      expect(HabitSuggestion.shrinkTarget(10), 5);
      expect(HabitSuggestion.shrinkTarget(1), 1);
    });

    test('fallback finds 3-miss habits only', () {
      final suggestions = HabitSuggestion.fromHabits([
        {
          'id': 'h1',
          'title': 'German',
          'status': 'active',
          'missed_streak': 4,
          'goal': {'target_value': 30, 'unit': 'min'},
        },
        {
          'id': 'h2',
          'title': 'Gym',
          'status': 'active',
          'missed_streak': 1,
          'goal': {'target_value': 3},
        },
      ]);
      expect(suggestions, hasLength(1));
      expect(suggestions.single.habitTitle, 'German');
      expect(suggestions.single.suggestedTarget, 15);
    });
  });

  group('54 money flow derivations', () {
    final txns = <Map<String, dynamic>>[
      {
        'date': '2026-11-01',
        'amount': '100000000',
        'transaction_type': 'income',
        'payee_name': 'Salary',
        'envelope_name': 'Living',
      },
      {
        'date': '2026-12-01',
        'amount': '40000000',
        'transaction_type': 'expense',
        'category_name': 'Rent',
        'envelope_name': 'Living',
        'project_name': 'Home',
        'area_name': 'Life',
      },
      {
        'date': '2026-12-11',
        'amount': '10000000',
        'transaction_type': 'expense',
        'category_name': 'Courses',
        'project_name': 'Germany move',
        'area_name': 'Migration',
      },
    ];

    test('age of money is FIFO-weighted', () {
      final age = AgeOfMoney.fromTransactions(txns);
      // 40M at 30 days + 10M at 40 days → 32 days weighted.
      expect(age.days, closeTo(32, 0.5));
      expect(age.trend, isNotEmpty);
    });

    test('sankey flows income → envelope → spend', () {
      final sankey =
          SankeyData.fromTransactions(txns, unassignedLabel: 'Unassigned');
      final columns = {for (final n in sankey.nodes) n.label: n.column};
      expect(columns['Salary'], 0);
      expect(columns['Living'], 1);
      expect(columns['Rent'], 2);
      expect(
        sankey.links
            .any((l) => l.sourceId == 'in:Salary' && l.amountRial == 100000000),
        isTrue,
      );
    });

    test('treemap groups spend and layout preserves area share', () {
      final treemap = TreemapData.fromTransactions(txns, otherLabel: 'Other');
      expect(treemap.byProject.first.label, 'Home');
      expect(treemap.byArea.map((e) => e.label),
          containsAll(['Life', 'Migration']));
      final tiles = treemapLayout(treemap.byProject, 800, 400);
      final totalArea = tiles.fold(0.0, (a, t) => a + t.w * t.h);
      expect(totalArea, closeTo(800 * 400, 1));
      final home = tiles.firstWhere((t) => t.item.label == 'Home');
      expect(home.w * home.h / totalArea, closeTo(0.8, 0.02));
    });
  });

  group('59/61 rules + digest + quiet window', () {
    test('default rules cover the spec loops', () {
      expect(AutomationRule.defaults.length, inInclusiveRange(6, 8));
      expect(AutomationRule.defaults.map((r) => r.id),
          contains('habit-missed-shrink'));
    });

    test('digest groups by kind and dedupes unread repeats', () {
      final digest = NotificationDigest.fromItems([
        DigestItem(
            id: '1',
            title: 'Deadline near',
            kind: 'deadline',
            createdAt: DateTime(2026, 12, 23, 8)),
        DigestItem(
            id: '2',
            title: 'Deadline near',
            kind: 'deadline',
            createdAt: DateTime(2026, 12, 23, 9)),
        DigestItem(id: '3', title: 'Envelope low', kind: 'budget'),
      ]);
      expect(digest.groups, hasLength(2));
      expect(digest.totalCount, 2);
      expect(digest.unreadCount, 2);
    });

    test('quiet window wraps midnight', () {
      const window = QuietWindow(fromHour: 23, toHour: 8);
      expect(window.contains(DateTime(2026, 12, 23, 23, 30)), isTrue);
      expect(window.contains(DateTime(2026, 12, 24, 7, 0)), isTrue);
      expect(window.contains(DateTime(2026, 12, 23, 12, 0)), isFalse);
      expect(
        QuietWindow.fromData({
          'quiet_enabled': true,
          'quiet_from': '22:30',
          'quiet_to': '07:00',
          'digest_at': '08:15',
        }).digestMinute,
        15,
      );
    });
  });

  group('66/67 correlation, heatmap, adherence', () {
    test('pearson finds the planted relationship', () {
      final r =
          CorrelationPair.pearson([1, 2, 3, 4, 5, 6], [2, 4, 6, 8, 10, 12]);
      expect(r, closeTo(1, 0.001));
      final pairs = CorrelationPair.fromDailySummaries([
        for (var i = 0; i < 10; i++)
          {
            'tasks_done': i,
            'focus_minutes': i * 30,
            'habit_score': i / 10,
            'energy': 5 - i % 3,
          },
      ]);
      expect(pairs.first.strength, greaterThan(0.9));
    });

    test('heatmap intensity rolls up daily summaries', () {
      final days = HeatmapDay.fromDailySummaries([
        {
          'date': '2026-12-20',
          'tasks_done': 5,
          'focus_minutes': 240,
          'habit_score': 1
        },
        {
          'date': '2026-12-21',
          'tasks_done': 0,
          'focus_minutes': 0,
          'habit_score': 0
        },
      ]);
      expect(days.first.intensity, closeTo(1, 0.01));
      expect(days.last.intensity, 0);
      // 2026-12-20 is in Dey 1405.
      expect(days.first.jalali.year, 1405);
      expect(days.first.jalali.month, 9);
    });

    test('adherence weeks start on Saturday', () {
      // 2026-12-23 is a Wednesday; its Jalali week starts Sat 2026-12-19.
      expect(AdherenceWeek.saturdayOf(DateTime(2026, 12, 23)),
          DateTime(2026, 12, 19));
      final weeks = AdherenceWeek.fromTimeBlocks(
        [
          {'start': '2026-12-20T19:00:00', 'status': 'done'},
          {'start': '2026-12-21T19:00:00', 'status': 'planned'},
          {'start': '2026-12-22T19:00:00', 'status': 'completed'},
        ],
        now: DateTime(2026, 12, 23),
      );
      expect(weeks.single.plannedBlocks, 3);
      expect(weeks.single.score, closeTo(2 / 3, 0.001));
    });
  });
}
