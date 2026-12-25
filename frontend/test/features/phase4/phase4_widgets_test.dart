import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/features/phase4/data/phase4_repository.dart';
import 'package:personal_os/features/phase4/domain/phase4.dart';
import 'package:personal_os/features/phase4/presentation/phase4_pages.dart';
import 'package:personal_os/features/phase4/presentation/phase4_widgets.dart';

import '../../helpers/livefix_fakes.dart';

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _FakePhase4Repository extends Phase4Repository {
  _FakePhase4Repository() : super(null);

  List<AutomationRule> ruleList = AutomationRule.defaults;
  NotificationDigest digest = const NotificationDigest();
  QuietWindow window = const QuietWindow();
  List<HabitSuggestion> suggestions = const [];
  EstimateBias bias = const EstimateBias();
  List<CorrelationPair> correlationList = const [];
  List<HeatmapDay> heatmapDays = const [];
  List<AdherenceWeek> adherenceWeeks = const [];

  final List<(String, bool)> toggles = [];
  final List<QuietWindow> savedWindows = [];
  final List<String> accepted = [];
  final List<String> markedRead = [];

  @override
  Future<ApiResult<List<AutomationRule>>> rules() async => ApiSuccess(ruleList);

  @override
  Future<ApiResult<void>> toggleRule(AutomationRule rule, bool enabled) async {
    toggles.add((rule.id, enabled));
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<List<RuleRun>>> ruleRunLog(String ruleId) async =>
      const ApiSuccess([
        RuleRun(id: 'r1', status: 'ok', detail: '2 items', affectedCount: 2),
      ]);

  @override
  Future<ApiResult<NotificationDigest>> notificationDigest() async =>
      ApiSuccess(digest);

  @override
  Future<ApiResult<QuietWindow>> quietWindow() async => ApiSuccess(window);

  @override
  Future<ApiResult<void>> saveQuietWindow(QuietWindow w) async {
    savedWindows.add(w);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> markNotificationRead(String id) async {
    markedRead.add(id);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<List<HabitSuggestion>>> habitSuggestions() async =>
      ApiSuccess(suggestions);

  @override
  Future<ApiResult<void>> acceptHabitSuggestion(
      HabitSuggestion suggestion) async {
    accepted.add(suggestion.id);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> dismissHabitSuggestion(
          HabitSuggestion suggestion) async =>
      const ApiSuccess(null);

  @override
  Future<ApiResult<EstimateBias>> estimateBias() async => ApiSuccess(bias);

  @override
  Future<ApiResult<List<CorrelationPair>>> correlations() async =>
      ApiSuccess(correlationList);

  @override
  Future<ApiResult<List<HeatmapDay>>> yearHeatmap() async =>
      ApiSuccess(heatmapDays);

  @override
  Future<ApiResult<List<AdherenceWeek>>> adherence() async =>
      ApiSuccess(adherenceWeeks);
}

Future<void> _drag(WidgetTester tester, Finder finder, Offset offset) async {
  final gesture = await tester.startGesture(tester.getCenter(finder));
  await tester.pump(const Duration(milliseconds: 60));
  await gesture.moveBy(offset / 2);
  await tester.pump(const Duration(milliseconds: 60));
  await gesture.moveBy(offset / 2);
  await tester.pump(const Duration(milliseconds: 60));
  await gesture.up();
  await tester.pumpAndSettle();
}

CanvasBoard _sampleBoard() => CanvasBoard(
      id: 'b1',
      title: 'Germany migration strategy map',
      kind: BoardKind.strategy,
      cards: const [
        BoardCard(
          id: 'c1',
          entityType: 'task',
          entityId: 't1',
          title: 'anabin degree check',
          status: 'todo',
          x: 40,
          y: 120,
        ),
        BoardCard(
          id: 'c2',
          entityType: 'task',
          entityId: 't2',
          title: 'Resume rewrite',
          status: 'todo',
          x: 400,
          y: 120,
          progress: 0.4,
        ),
      ],
      edges: const [
        BoardEdge(id: 'e1', fromCardId: 'c1', toCardId: 'c2', label: 'blocks'),
      ],
    );

void main() {
  testWidgets('canvas renders live cards + labeled edge, drag moves card',
      (tester) async {
    _desktop(tester);
    final moves = <(String, double, double)>[];
    await tester.pumpWidget(livefixApp(
      SizedBox(
        height: 640,
        child: CanvasBoardView(
          board: _sampleBoard(),
          onCardMoved: (card, x, y) => moves.add((card.id, x, y)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('anabin degree check'), findsOneWidget);
    expect(find.text('Resume rewrite'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    await _drag(tester, find.byKey(const ValueKey('canvas-card-c1')),
        const Offset(120, 60));
    expect(moves, hasLength(1));
    expect(moves.single.$1, 'c1');
    expect(moves.single.$2, greaterThan(40));
    expect(moves.single.$3, greaterThan(120));
  });

  testWidgets('canvas pan + zoom controls work at 1600x900', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(livefixApp(
      SizedBox(height: 640, child: CanvasBoardView(board: _sampleBoard())),
    ));
    await tester.pumpAndSettle();
    final before =
        tester.getTopLeft(find.byKey(const ValueKey('canvas-card-c1')));
    // Pan by dragging empty board space.
    final gesture = await tester.startGesture(const Offset(900, 500));
    await tester.pump(const Duration(milliseconds: 60));
    await gesture.moveBy(const Offset(80, 40));
    await tester.pump(const Duration(milliseconds: 60));
    await gesture.up();
    await tester.pumpAndSettle();
    final afterPan =
        tester.getTopLeft(find.byKey(const ValueKey('canvas-card-c1')));
    expect(afterPan.dx, greaterThan(before.dx));
    expect(afterPan.dy, greaterThan(before.dy));

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('118%'), findsOneWidget);
  });

  testWidgets('sankey and treemap render labels with rial amounts',
      (tester) async {
    _desktop(tester);
    final sankey = SankeyData.fromTransactions([
      {
        'amount': '100000000',
        'transaction_type': 'income',
        'payee_name': 'Salary',
        'envelope_name': 'Living',
      },
      {
        'amount': '40000000',
        'transaction_type': 'expense',
        'category_name': 'Rent',
        'envelope_name': 'Living',
      },
    ], unassignedLabel: 'Unassigned');
    await tester.pumpWidget(livefixApp(
      SingleChildScrollView(
        child: Column(
          children: [
            SankeyChart(data: sankey),
            const TreemapChart(items: [
              TreemapItem(label: 'Home', amountRial: 40000000),
              TreemapItem(label: 'Germany move', amountRial: 10000000),
            ]),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Salary'), findsWidgets);
    expect(find.textContaining('Living'), findsWidgets);
    expect(find.textContaining('Rent'), findsWidgets);
    expect(find.textContaining('IRR'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);
  });

  testWidgets('automation rules list toggles and shows run log',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase4Repository();
    await tester.pumpWidget(livefixApp(
      const AutomationRulesPage(),
      overrides: [phase4RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Task done'), findsOneWidget);
    expect(find.textContaining('Habit missed'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rule-toggle-task-done-kr')));
    await tester.pumpAndSettle();
    expect(fake.toggles, [('task-done-kr', false)]);

    await tester.tap(find.text('Run log').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 items'), findsOneWidget);
  });

  testWidgets('notification center groups digest, quiet toggle, actions',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase4Repository()
      ..digest = NotificationDigest.fromItems([
        DigestItem(
          id: 'n1',
          title: 'Deadline near: anabin',
          kind: 'deadline',
          url: '/planner/tasks/t1',
          createdAt: DateTime(2026, 12, 23, 8),
        ),
        DigestItem(
          id: 'n2',
          title: 'Envelope Living is low',
          kind: 'budget',
          createdAt: DateTime(2026, 12, 23, 8),
        ),
      ]);
    await tester.pumpWidget(livefixApp(
      const NotificationCenterPage(),
      overrides: [phase4RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('deadline'), findsOneWidget);
    expect(find.text('budget'), findsOneWidget);
    expect(find.text('Deadline near: anabin'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('quiet-window-toggle')));
    await tester.pumpAndSettle();
    expect(fake.savedWindows.single.enabled, isFalse);

    await tester.tap(find.text('Mark read').first);
    await tester.pumpAndSettle();
    expect(fake.markedRead, hasLength(1));
  });

  testWidgets('habit shrink card accept + estimate pad banner', (tester) async {
    _desktop(tester);
    final fake = _FakePhase4Repository()
      ..suggestions = const [
        HabitSuggestion(
          id: 's1',
          habitId: 'h1',
          habitTitle: 'German',
          missedStreak: 3,
          currentTarget: 30,
          suggestedTarget: 15,
          unit: 'min',
        ),
      ]
      ..bias = EstimateBias.fromTasks([
        {'estimated_duration': 60, 'actual_duration': 90},
        {'estimated_duration': 60, 'actual_duration': 90},
      ]);
    await tester.pumpWidget(livefixApp(
      const SingleChildScrollView(
        child: Column(
          children: [HabitSuggestionsSection(), EstimatePadBanner()],
        ),
      ),
      overrides: [phase4RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('German'), findsWidgets);
    expect(find.textContaining('Estimate pad'), findsOneWidget);

    await tester.tap(find.text('Accept smaller target'));
    await tester.pumpAndSettle();
    expect(fake.accepted, ['s1']);
  });

  testWidgets('insights section: correlation, heatmap, adherence toggle',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase4Repository()
      ..correlationList = const [
        CorrelationPair(
          leftLabel: 'German adherence',
          rightLabel: 'Evening block kept',
          coefficient: 0.72,
          samples: 30,
        ),
      ]
      ..heatmapDays = [
        for (var i = 0; i < 60; i++)
          HeatmapDay(
            date: DateTime(2026, 10, 24).add(Duration(days: i)),
            intensity: (i % 7) / 7,
          ),
      ]
      ..adherenceWeeks = [
        AdherenceWeek(
            weekStart: DateTime(2026, 12, 5), plannedBlocks: 10, keptBlocks: 7),
        AdherenceWeek(
            weekStart: DateTime(2026, 12, 12),
            plannedBlocks: 10,
            keptBlocks: 8),
        AdherenceWeek(
            weekStart: DateTime(2026, 12, 19),
            plannedBlocks: 10,
            keptBlocks: 9),
      ];
    await tester.pumpWidget(livefixApp(
      const SingleChildScrollView(child: InsightsPhase4Section()),
      overrides: [phase4RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('German adherence'), findsOneWidget);
    expect(find.textContaining('strong'), findsOneWidget);
    expect(find.byType(YearHeatmapView), findsOneWidget);
    expect(find.textContaining('90%'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('adherence-toggle')));
    await tester.pumpAndSettle();
    expect(find.textContaining('hidden'), findsOneWidget);
  });

  testWidgets('estimate bias view shows per-project pad', (tester) async {
    _desktop(tester);
    final bias = EstimateBias.fromTasks(
      [
        {
          'estimated_duration': 60,
          'actual_duration': 90,
          'project_id': 'p1',
          'tags': ['deep'],
        },
      ],
      projectNames: {'p1': 'Germany move'},
      tagNames: {'deep': 'deep-work'},
    );
    await tester.pumpWidget(livefixApp(
      SingleChildScrollView(child: EstimateBiasView(bias: bias)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('+50%'), findsWidgets);
    expect(find.text('Germany move'), findsOneWidget);
    expect(find.text('deep-work'), findsOneWidget);
  });
}
