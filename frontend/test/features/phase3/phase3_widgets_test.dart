import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/features/phase3/data/phase3_repository.dart';
import 'package:personal_os/features/phase3/domain/phase3.dart';
import 'package:personal_os/features/phase3/presentation/phase3_pages.dart';
import 'package:personal_os/features/phase3/presentation/phase3_sections.dart';
import 'package:personal_os/features/phase3/presentation/phase3_widgets.dart';

import '../../helpers/livefix_fakes.dart';

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _FakePhase3Repository extends Phase3Repository {
  _FakePhase3Repository() : super(null);

  GanttData ganttData = const GanttData();
  RitualData ritual = const RitualData();
  List<Envelope> envelopeList = const [];
  UnassignedMoney unassignedMoney = const UnassignedMoney(amount: '20000000');

  final List<(List<String>, int)> shifts = [];
  final List<List<RitualCandidate>> morningSubmits = [];
  final List<(String, String, int)> covers = [];
  final List<String> captures = [];

  @override
  Future<ApiResult<GanttData>> gantt() async => ApiSuccess(ganttData);

  @override
  Future<ApiResult<void>> shiftBars(List<GanttBar> bars, int days) async {
    shifts.add(([for (final b in bars) b.id], days));
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<RitualData>> morningRitual(DateTime date) async =>
      ApiSuccess(ritual);

  @override
  Future<ApiResult<void>> submitMorning(
      DateTime date, List<RitualCandidate> selected) async {
    morningSubmits.add(selected);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> createTimeBlock({
    String? taskId,
    String? title,
    required DateTime start,
    required DateTime end,
  }) async =>
      const ApiSuccess(null);

  @override
  Future<ApiResult<List<Envelope>>> envelopes({String? areaId}) async =>
      ApiSuccess(envelopeList);

  @override
  Future<ApiResult<UnassignedMoney>> unassigned() async =>
      ApiSuccess(unassignedMoney);

  @override
  Future<ApiResult<void>> coverEnvelope({
    required String targetEnvelopeId,
    required String sourceEnvelopeId,
    required int amountRial,
  }) async {
    covers.add((targetEnvelopeId, sourceEnvelopeId, amountRial));
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> capture(String text, {CaptureKind? kind}) async {
    captures.add(text);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<List<InboxItem>>> inbox() async => const ApiSuccess([
        InboxItem(
            id: 'i1', text: 'Call Sara', suggestedKind: CaptureKind.person),
      ]);
}

GanttData _sampleGantt() => GanttData.fromData({
      'bars': [
        {
          'id': 'p1',
          'kind': 'project',
          'title': 'Germany move',
          'start_date': '2026-12-01',
          'target_date': '2027-02-20',
          'progress': 0.4,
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
      ],
      'dependencies': [
        {'predecessor_id': 't1', 'successor_id': 't2'},
      ],
    });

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

void main() {
  testWidgets('gantt renders Jalali axis, bars, critical path at 1600x900',
      (tester) async {
    _desktop(tester);
    final shifts = <(String, int)>[];
    await tester.pumpWidget(livefixApp(
      SizedBox(
        height: 640,
        child: GanttView(
          data: _sampleGantt(),
          onShift: (bar, days) => shifts.add((bar.id, days)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Germany move'), findsWidgets);
    expect(find.text('Critical path'), findsOneWidget);
    expect(find.textContaining('دی'), findsWidgets); // Jalali month axis

    await _drag(tester, find.byKey(const ValueKey('gantt-bar-t1')),
        const Offset(90, 0));
    expect(shifts, hasLength(1));
    expect(shifts.single.$1, 't1');
    expect(shifts.single.$2, greaterThan(0));
  });

  testWidgets('gantt page drag asks about dependents, shifts all',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase3Repository()..ganttData = _sampleGantt();
    await tester.pumpWidget(livefixApp(
      const GanttPage(),
      overrides: [phase3RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('anabin check'), findsWidgets);

    await _drag(tester, find.byKey(const ValueKey('gantt-bar-t1')),
        const Offset(90, 0));
    expect(find.text('Shift dependents too?'), findsOneWidget);
    await tester.tap(find.text('Shift all'));
    await tester.pumpAndSettle();
    expect(fake.shifts, hasLength(1));
    expect(fake.shifts.single.$1, containsAll(['t1', 't2']));
    expect(fake.shifts.single.$2, greaterThan(0));
  });

  testWidgets('hourly grid drag time-blocks vertically and across days',
      (tester) async {
    _desktop(tester);
    final saturday = DateTime(2026, 12, 19);
    final days = [for (var i = 0; i < 7; i++) saturday.add(Duration(days: i))];
    final moves = <(DateTime, DateTime)>[];
    await tester.pumpWidget(livefixApp(
      SizedBox(
        height: 820,
        child: HourlyGrid(
          hourHeight: 36,
          days: days,
          blocks: [
            HourlyBlock(
              id: 'b1',
              title: 'German block',
              start: DateTime(2026, 12, 19, 19),
              end: DateTime(2026, 12, 19, 20),
            ),
          ],
          capacities: {
            '2026-12-19': DayCapacity(
                date: saturday, capacityMinutes: 240, plannedMinutes: 300),
          },
          onMoveBlock: (block, start, end) => moves.add((start, end)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('German block'), findsOneWidget);
    expect(find.text('Over capacity'), findsOneWidget);

    // Drag down one hour-height (36px) → +60 minutes.
    await _drag(tester, find.byKey(const ValueKey('hourly-block-b1')),
        const Offset(0, 36));
    expect(moves, hasLength(1));
    expect(moves.single.$1, DateTime(2026, 12, 19, 20));

    // Drag right roughly one column → +1 day.
    await _drag(tester, find.byKey(const ValueKey('hourly-block-b1')),
        const Offset(221, 0));
    expect(moves, hasLength(2));
    expect(moves.last.$1.day, 20);
  });

  testWidgets('goal tree renders strategy map + confidence trend',
      (tester) async {
    _desktop(tester);
    final tree = GoalTree.fromData({
      'roots': [
        {
          'id': 'g1',
          'title': 'Life in Germany',
          'kind': 'life',
          'progress': 0.3,
          'confidence_trend': [
            {'date': '2026-12-01', 'confidence': 0.4},
            {'date': '2026-12-20', 'confidence': 0.7},
          ],
          'children': [
            {'id': 'g2', 'title': 'Winter season', 'kind': 'season'},
          ],
          'key_results': [
            {'id': 'kr1', 'title': 'German A2'},
          ],
          'habits': [
            {'id': 'h1', 'title': 'German daily'},
          ],
        },
      ],
    });
    await tester.pumpWidget(livefixApp(
      SizedBox(height: 700, child: GoalTreeView(tree: tree)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Life in Germany'), findsOneWidget);
    expect(find.text('Winter season'), findsOneWidget);
    expect(find.text('German A2'), findsOneWidget);
    expect(find.textContaining('Confidence 70'), findsOneWidget);
    expect(find.textContaining('On track'), findsOneWidget);
  });

  testWidgets('local graph depth 2 renders module-coloured nodes',
      (tester) async {
    _desktop(tester);
    final graph = LocalGraph.fromData(
      {
        'center': {'type': 'project', 'id': 'p1', 'title': 'Move'},
        'neighbors': [
          {
            'type': 'goal',
            'id': 'g1',
            'title': 'Germany',
            'neighbors': [
              {'type': 'habit', 'id': 'h1', 'title': 'German daily'},
            ],
          },
          {'type': 'contact', 'id': 'c1', 'title': 'Sara'},
        ],
      },
      centerType: 'project',
      centerId: 'p1',
    );
    GraphNode? tapped;
    await tester.pumpWidget(livefixApp(
      SizedBox(
        width: 900,
        child: LocalGraphView(graph: graph, onTapNode: (n) => tapped = n),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('German daily'), findsOneWidget);
    expect(find.text('Sara'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('graph-node-goal:g1')));
    await tester.pumpAndSettle();
    expect(tapped?.id, 'g1');
  });

  testWidgets('daily page assembles sections and saves journal',
      (tester) async {
    _desktop(tester);
    String? saved;
    await tester.pumpWidget(livefixApp(
      SizedBox(
        height: 820,
        child: DailyPageView(
          data: DailyPageData(
            date: DateTime(2026, 12, 23),
            blocks: [
              DailyEntry(
                  id: 'b1',
                  title: 'German block',
                  time: DateTime(2026, 12, 23, 19)),
            ],
            habits: const [
              DailyEntry(id: 'h1', title: 'Gym', done: true),
            ],
            spending: const [
              DailyEntry(id: 'x1', title: 'Books', amount: '500000'),
            ],
            people: const [DailyEntry(id: 'c1', title: 'Sara')],
            journal: 'start',
          ),
          onSaveJournal: (text) => saved = text,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('German block'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.textContaining('500,000 IRR'), findsWidgets);
    expect(find.text('Sara'), findsOneWidget);
    expect(find.textContaining('دی'), findsWidgets); // Jalali full date

    await tester.enterText(find.byType(TextField), 'Good day');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 'Good day');
  });

  testWidgets('morning ritual flow: select, estimate, capacity, finish',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase3Repository()
      ..ritual = RitualData(
        candidates: const [
          RitualCandidate(
              taskId: 't1',
              title: 'German lesson',
              estimateMinutes: 60,
              rolloverCount: 2),
          RitualCandidate(taskId: 't2', title: 'OSS PR', estimateMinutes: 90),
        ],
        capacity: DayCapacity(date: DateTime.now(), capacityMinutes: 240),
      );
    await tester.pumpWidget(livefixApp(
      const RitualPage(),
      overrides: [phase3RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('German lesson'), findsOneWidget);
    expect(find.textContaining('Rolled ×2'), findsOneWidget);
    expect(find.text('1 · Select'), findsWidgets);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish ritual'));
    await tester.pumpAndSettle();
    expect(fake.morningSubmits, hasLength(1));
    expect(fake.morningSubmits.single.single.taskId, 't1');
    expect(find.text('Ritual saved'), findsOneWidget);
  });

  testWidgets('envelopes: unassigned Rial, monthly share, overspend cover',
      (tester) async {
    _desktop(tester);
    final fake = _FakePhase3Repository()
      ..envelopeList = [
        Envelope(
          id: 'e1',
          name: 'Food',
          balance: '-500000',
          targetAmount: '8000000',
          monthlyShare: '8000000',
        ),
        Envelope(
          id: 'e2',
          name: 'Fun',
          balance: '2000000',
          targetAmount: '3000000',
        ),
        Envelope(
          id: 'e3',
          name: 'Nowruz',
          kind: EnvelopeKind.sinkingFund,
          balance: '6000000',
          targetAmount: '30000000',
          targetDate: DateTime.now().add(const Duration(days: 180)),
        ),
      ];
    await tester.pumpWidget(livefixApp(
      const SizedBox(height: 840, child: EnvelopesPhase3Section()),
      overrides: [phase3RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Unassigned Rial'), findsOneWidget);
    expect(find.textContaining('20,000,000 IRR'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Sinking funds'), findsOneWidget);
    expect(find.text('Nowruz'), findsOneWidget);
    expect(find.textContaining('Monthly share'), findsWidgets);

    await tester.tap(find.text('Cover overspend'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No shame'), findsOneWidget);
    await tester.tap(find.text('Cover'));
    await tester.pumpAndSettle();
    expect(fake.covers, [('e1', 'e2', 500000)]);
  });

  testWidgets('area radar flags neglected area', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(livefixApp(
      const SizedBox(
        width: 1000,
        child: AreaRadarChart(balance: [
          AreaBalance(areaId: 'a1', name: 'Work', score: 1, activityCount: 40),
          AreaBalance(
              areaId: 'a2',
              name: 'Health',
              score: 0.1,
              activityCount: 4,
              neglected: true),
          AreaBalance(
              areaId: 'a3', name: 'Money', score: 0.5, activityCount: 20),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Health'), findsWidgets);
    expect(find.text('Neglected'), findsOneWidget);
  });

  testWidgets('capture bar + inbox triage suggestion', (tester) async {
    _desktop(tester);
    final fake = _FakePhase3Repository();
    await tester.pumpWidget(livefixApp(
      const CaptureInboxPage(),
      overrides: [phase3RepositoryProvider.overrideWithValue(fake)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Call Sara'), findsOneWidget);
    expect(find.textContaining('Suggested: Person'), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('global-capture-bar')), 'Buy tickets');
    await tester.tap(find.text('Capture'));
    await tester.pumpAndSettle();
    expect(fake.captures, ['Buy tickets']);
  });
}
