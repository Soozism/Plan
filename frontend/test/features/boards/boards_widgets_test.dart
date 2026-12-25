import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/features/boards/data/boards_repository.dart';
import 'package:personal_os/features/boards/domain/boards.dart';
import 'package:personal_os/features/boards/presentation/board_pages.dart';
import 'package:personal_os/features/boards/presentation/board_widgets.dart';

import '../../helpers/livefix_fakes.dart';

class _FakeBoardsRepository extends BoardsRepository {
  _FakeBoardsRepository() : super(null);

  final List<SavedView> views = [
    const SavedView(
      id: 'v1',
      name: 'My board',
      module: 'tasks',
      layout: ViewLayout.board,
      groupBy: 'status',
    ),
  ];

  @override
  Future<ApiResult<List<SavedView>>> listSavedViews({String? module}) async =>
      ApiSuccess(List.of(views));

  @override
  Future<ApiResult<SavedView>> createSavedView(SavedView view) async {
    final saved = view.copyWith(id: 'v${views.length + 1}');
    views.add(saved);
    return ApiSuccess(saved, statusCode: 201);
  }
}

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _dragCard(
  WidgetTester tester,
  Finder card,
  Offset offset,
) async {
  final gesture = await tester.startGesture(tester.getCenter(card));
  await tester.pump(const Duration(milliseconds: 250));
  await gesture.moveBy(offset / 2);
  await tester.pump(const Duration(milliseconds: 100));
  await gesture.moveBy(offset / 2);
  await tester.pump(const Duration(milliseconds: 100));
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kanban drag moves a card between columns at 1600x900',
      (tester) async {
    _desktop(tester);
    final moves = <(String, String, String)>[];
    await tester.pumpWidget(
      livefixApp(
        SizedBox(
          height: 700,
          child: KanbanBoard<String>(
            columns: const [
              BoardColumn(key: 'todo', title: 'To do', items: ['Card A']),
              BoardColumn(key: 'doing', title: 'Doing', items: []),
              BoardColumn(key: 'done', title: 'Done', items: ['Card B']),
            ],
            onMove: (item, from, to) => moves.add((item, from, to)),
            cardBuilder: (context, item) => BoardCard(title: item),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('To do'), findsOneWidget);
    expect(find.text('Card A'), findsOneWidget);

    await _dragCard(tester, find.text('Card A'), const Offset(300, 0));
    expect(moves, [('Card A', 'todo', 'doing')]);
  });

  testWidgets('week board renders Jalali Sat-Fri and drags between days',
      (tester) async {
    _desktop(tester);
    final board = WeekBoard.fromData(
      {
        'days': [
          {
            'date': '2026-12-23',
            'tasks': [
              {'id': 't1', 'title': 'Send resume', 'status': 'todo'},
            ],
            'habits': [
              {'id': 'h1', 'title': 'German'},
            ],
            'alerts': [
              {'id': 'b1', 'title': 'Envelope low'},
            ],
          },
        ],
      },
      anchor: DateTime(2026, 12, 23),
    );
    final moves = <(String, DateTime)>[];
    await tester.pumpWidget(
      livefixApp(
        SizedBox(
          height: 760,
          child: WeekBoardView(
            board: board,
            onMoveCard: (card, day) => moves.add((card.id, day)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Saturday-first Jalali weekday headers.
    expect(find.text('شنبه'), findsOneWidget);
    expect(find.text('جمعه'), findsOneWidget);
    expect(find.text('Send resume'), findsOneWidget);
    expect(find.text('German'), findsOneWidget);
    expect(find.text('Envelope low'), findsOneWidget);

    await _dragCard(tester, find.text('Send resume'), const Offset(240, 0));
    expect(moves.length, 1);
    expect(moves.single.$1, 't1');
    expect(moves.single.$2, DateTime(2026, 12, 24));
  });

  testWidgets('habit heatmap shows Jalali year, streak and strength',
      (tester) async {
    _desktop(tester);
    final heatmap = HabitHeatmap(
      days: [
        for (var i = 0; i < 20; i++)
          HeatmapDay(date: DateTime(2026, 12, 1 + i), count: 1),
      ],
      strength: 0.72,
      streak: 12,
    );
    await tester.pumpWidget(
      livefixApp(
        SingleChildScrollView(
          child: HabitHeatmapPanel(title: 'German', heatmap: heatmap),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('German'), findsOneWidget);
    expect(find.textContaining('Streak: 12'), findsOneWidget);
    expect(find.textContaining('Strength: 72%'), findsOneWidget);
    expect(find.text('فروردین'), findsOneWidget);
    expect(find.text('اسفند'), findsOneWidget);
  });

  testWidgets('dashboard caps KPIs at 9 with sparkline/delta + linked views',
      (tester) async {
    _desktop(tester);
    final data = DashboardHome(
      kpis: [
        for (var i = 0; i < 12; i++)
          Kpi(
            key: 'k$i',
            label: 'KPI $i',
            value: '${i * 10}',
            delta: 2.5,
            sparkline: const [1, 3, 2, 5],
          ),
      ],
      today: const [LinkedViewItem(id: 't1', title: 'Today task')],
      goalsAtRisk: const [LinkedViewItem(id: 'g1', title: 'Germany goal')],
      overduePeople: const [LinkedViewItem(id: 'c1', title: 'Sara')],
      budgetAlerts: const [LinkedViewItem(id: 'b1', title: 'Food envelope')],
      projectsNoNextAction: const [
        LinkedViewItem(id: 'p1', title: 'Personal OS'),
      ],
    );
    await tester.pumpWidget(
      livefixApp(
        SingleChildScrollView(child: DashboardHomeView(data: data)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KpiCard), findsNWidgets(9));
    expect(find.byType(SparklineChart), findsNWidgets(9));
    expect(find.textContaining('2.5%'), findsWidgets);
    expect(find.text('Today task'), findsOneWidget);
    expect(find.text('Germany goal'), findsOneWidget);
    expect(find.text('Sara'), findsOneWidget);
    expect(find.text('Food envelope'), findsOneWidget);
    expect(find.text('Personal OS'), findsOneWidget);
  });

  testWidgets('view switcher toggles layout and lists saved views',
      (tester) async {
    _desktop(tester);
    final fake = _FakeBoardsRepository();
    var layout = ViewLayout.list;
    await tester.pumpWidget(
      livefixApp(
        StatefulBuilder(
          builder: (context, setState) => ViewSwitcherBar(
            module: 'tasks',
            layout: layout,
            groupBy: 'status',
            onLayoutChanged: (v) => setState(() => layout = v),
          ),
        ),
        overrides: [
          boardsRepositoryProvider.overrideWithValue(fake),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Board'), findsOneWidget);

    await tester.tap(find.text('Board'));
    await tester.pumpAndSettle();
    expect(layout, ViewLayout.board);

    await tester.tap(find.text('Saved views'));
    await tester.pumpAndSettle();
    expect(find.text('My board'), findsOneWidget);
    await tester.tap(find.text('My board'));
    await tester.pumpAndSettle();
    expect(layout, ViewLayout.board);
  });

  testWidgets('charts render series and category bars', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(
      livefixApp(
        const SingleChildScrollView(
          child: Column(
            children: [
              SeriesLineChart(
                showIncomeExpenses: true,
                points: [
                  SeriesPoint(income: 100, expenses: 40, net: 60, value: 60),
                  SeriesPoint(income: 120, expenses: 50, net: 70, value: 70),
                ],
              ),
              CategoryBarChart(
                points: [
                  SeriesPoint(label: 'Food', value: 5000000),
                  SeriesPoint(label: 'Rent', value: 20000000),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('orphan report lists groups with routes', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(
      livefixApp(
        const SingleChildScrollView(
          child: OrphanReportView(
            data: OrphanReport(
              groups: [
                OrphanGroup(
                  key: 'projects_without_next_action',
                  items: [LinkedViewItem(id: 'p1', title: 'Migration')],
                ),
                OrphanGroup(
                  key: 'habits_without_goal',
                  items: [LinkedViewItem(id: 'h1', title: 'German')],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Projects without a next action'),
        findsOneWidget);
    expect(find.text('Migration'), findsOneWidget);
    expect(find.text('German'), findsOneWidget);
  });
}
