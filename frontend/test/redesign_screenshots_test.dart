// Daftar-e Shab visual QA harness: pumps the real AppShell + real
// pages with fake data, captures PNGs to
// ~/workspace/personal-os-orbit-screenshots/ for human review.
// Also asserts the shell / today hero / palette / areas / hub render.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/app/router/shell.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/analytics/domain/analytics.dart';
import 'package:personal_os/features/analytics/presentation/analytics_controller.dart';
import 'package:personal_os/features/attachments/data/attachments_repository.dart';
import 'package:personal_os/features/attachments/domain/attachment.dart';
import 'package:personal_os/features/boards/data/boards_repository.dart';
import 'package:personal_os/features/boards/domain/boards.dart';
import 'package:personal_os/features/boards/presentation/board_pages.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/finance/presentation/finance_controller.dart';
import 'package:personal_os/features/finance/presentation/finance_page.dart';
import 'package:personal_os/features/notifications/presentation/notifications_controller.dart';
import 'package:personal_os/features/overview/presentation/overview_page.dart';
import 'package:personal_os/features/people/data/people_repository.dart';
import 'package:personal_os/features/people/domain/contact.dart';
import 'package:personal_os/features/planner/domain/planner_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:personal_os/features/planner/presentation/tasks_controller.dart';
import 'package:personal_os/features/projects/data/projects_repository.dart';
import 'package:personal_os/features/projects/domain/project.dart';
import 'package:personal_os/features/projects/presentation/project_detail_page.dart';
import 'package:personal_os/features/projects/presentation/projects_controller.dart';
import 'package:personal_os/features/projects/presentation/projects_page.dart';
import 'package:personal_os/features/relations/data/relations_repository.dart';
import 'package:personal_os/features/relations/domain/relations.dart';
import 'package:personal_os/features/relations/presentation/areas_page.dart';
import 'package:personal_os/features/relations/presentation/relations_providers.dart';
import 'package:personal_os/features/search/data/search_repository.dart';
import 'package:personal_os/features/search/domain/search_result.dart';

ApiClient _api() => testApiClient(Dio(), MemoryTokenStore());

final _areas = [
  const Area(
    id: 'a1', name: 'کار و مهاجرت', color: '#0C5F56', icon: 'work',
    description: 'آلمان، رزومه، اپن‌سورس و رشد حرفه‌ای',
    counts: {'project': 4, 'task': 18, 'goal': 3, 'habit': 2},
    rollup: Rollup(progressPercent: 62, tasksTotal: 18, tasksDone: 11),
  ),
  const Area(
    id: 'a2', name: 'سلامتی', color: '#A63A50', icon: 'heart',
    description: 'باشگاه، خواب و انرژی روزانه',
    counts: {'habit': 5, 'task': 6, 'goal': 2},
    rollup: Rollup(progressPercent: 45, habitAdherencePercent: 71),
  ),
  const Area(
    id: 'a3', name: 'یادگیری', color: '#2456A6', icon: 'book',
    description: 'آلمانی، دانشگاه و کتاب',
    counts: {'project': 2, 'note': 24, 'goal': 4},
    rollup: Rollup(progressPercent: 38),
  ),
  const Area(
    id: 'a4', name: 'مالی', color: '#B45309', icon: 'coin',
    description: 'بودجه ماهانه و پس‌انداز مهاجرت',
    counts: {'transaction': 42, 'budget': 6},
    rollup: Rollup(spentAmount: '18450000', budgetAmount: '30000000'),
  ),
];

final _projects = [
  Project(
    id: 'p1', title: 'Veytron — هستهٔ Rust', status: ProjectStatus.inProgress,
    priority: ProjectPriority.high, areaId: 'a1', areaName: 'کار و مهاجرت',
    areaColor: '#0C5F56', nodeCount: 14, milestoneCount: 4,
    description: 'ران‌تایم دستیار شخصی لوکال‌فرست',
    targetDate: DateTime.now().add(const Duration(days: 21)),
    rollup: const Rollup(
        progressPercent: 58, tasksTotal: 24, tasksDone: 14,
        spentAmount: '2500000', budgetAmount: '10000000'),
  ),
  Project(
    id: 'p2', title: 'Personal OS', status: ProjectStatus.inProgress,
    priority: ProjectPriority.high, areaId: 'a1', areaName: 'کار و مهاجرت',
    areaColor: '#2456A6', nodeCount: 22, milestoneCount: 6,
    description: 'سیستم‌عامل زندگی: روابط، بردها و دفتر شب',
    targetDate: DateTime.now().add(const Duration(days: 9)),
    rollup: const Rollup(progressPercent: 76, tasksTotal: 40, tasksDone: 30),
  ),
  Project(
    id: 'p3', title: 'آلمانی A2', status: ProjectStatus.inProgress,
    priority: ProjectPriority.medium, areaId: 'a3', areaName: 'یادگیری',
    areaColor: '#6D4A7A', nodeCount: 8, milestoneCount: 3,
    description: 'دوره ویدیویی + تمرین روزانه',
    rollup: const Rollup(progressPercent: 34, habitAdherencePercent: 82),
  ),
];

List<PlannerTask> _tasks() {
  final now = DateTime.now();
  return [
    PlannerTask(id: 't1', title: 'مرور ایشوهای OpenCode و انتخاب یکی', status: TaskStatus.done, dueDate: now),
    PlannerTask(id: 't2', title: 'بازطراحی دفتر شب — پوسته و هیروی امروز', status: TaskStatus.inProgress, priority: TaskPriority.high, dueDate: now),
    PlannerTask(id: 't3', title: 'تمرین آلمانی: درس ۱۲ + فلش‌کارت', dueDate: now),
    PlannerTask(id: 't4', title: 'باشگاه — تمرین پا و هوازی', dueDate: now),
    PlannerTask(id: 't5', title: 'ثبت هزینه‌های هفته در مالی', dueDate: now),
  ];
}

class _FakeRelations extends RelationsRepository {
  _FakeRelations() : super(null);
  @override
  Future<ApiResult<List<Area>>> listAreas() async => ApiSuccess(_areas);
  @override
  Future<ApiResult<Area>> getArea(String id) async =>
      ApiSuccess(id == 'a-empty' ? const Area(id: 'a-empty', name: 'حوزه تازه', color: '#2456A6') : _areas.firstWhere((a) => a.id == id));
  @override
  Future<ApiResult<List<EntityRef>>> areaEntities(String areaId) async =>
      const ApiSuccess([]);

  @override
  Future<ApiResult<AreaAggregate>> areaAggregate(String areaId) async {
    final now = DateTime.now();
    String d(int daysAgo) =>
        now.subtract(Duration(days: daysAgo)).toIso8601String();
    if (areaId == 'a-empty') {
      return ApiSuccess(AreaAggregate.fromJson({
        'area': {'id': 'a-empty', 'name': 'حوزه تازه', 'color': '#2456A6'},
        'counts': <String, int>{},
        'finance': {'currency_code': 'IRR', 'income': '0.00', 'expense': '0.00', 'net': '0.00'},
        'dashboard': {
          'pulse': {'score': null, 'label': null, 'components': []},
          'attention': [],
          'kpis': {'month_income': '0.00', 'month_expense': '0.00', 'month_net': '0.00'},
          'charts': {
            'weekly': [for (var i = 0; i < 12; i++) {'week_start': d(7 * (11 - i)), 'activity': 0, 'tasks_completed': 0}],
            'finance_months': [for (var i = 0; i < 6; i++) {'jalali_year': 1405, 'jalali_month': i + 4, 'income': '0.00', 'expense': '0.00'}],
            'habit_heatmap': [for (var i = 0; i < 84; i++) {'date': d(83 - i), 'count': 0}],
            'distribution': <String, int>{},
          },
          'sections': {'projects': [], 'goals': [], 'tasks_open': [], 'habits': [], 'people': [], 'events': [], 'envelopes': []},
          'timeline': [],
        },
      }));
    }
    return ApiSuccess(AreaAggregate.fromJson({
      'area': {'id': 'a1', 'name': 'کار و مهاجرت', 'color': '#0C5F56', 'description': 'آلمان، رزومه، اپن‌سورس و رشد حرفه‌ای', 'created_at': d(90)},
      'counts': {'projects': 2, 'goals': 2, 'tasks': 18, 'habits': 2, 'contacts': 3, 'notes': 9},
      'recent': {
        'transactions': [
          {'id': 'tx1', 'title': 'هزینه دوره آلمانی', 'amount': '8500000', 'currency_code': 'IRR', 'status': 'expense', 'date': d(2)},
          {'id': 'tx2', 'title': 'حقوق', 'amount': '92000000', 'currency_code': 'IRR', 'status': 'income', 'date': d(5)},
        ],
        'notes': [
          {'id': 'n1', 'title': 'نقشه راه مهاجرت'},
          {'id': 'n2', 'title': 'چک‌لیست مدارک'},
        ],
      },
      'finance': {'currency_code': 'IRR', 'income': '92000000.00', 'expense': '47500000.00', 'net': '44500000.00', 'budget_total': '60000000.00', 'envelope_target_total': '300000000.00', 'envelope_balance_total': '126000000.00'},
      'dashboard': {
        'pulse': {'score': 68, 'label': 'steady', 'components': [
          {'code': 'tasks', 'score': 55, 'value': 2},
          {'code': 'projects', 'score': 100, 'value': 0},
          {'code': 'goals', 'score': 62, 'value': 62},
          {'code': 'habits', 'score': 76, 'value': 76},
          {'code': 'budget', 'score': 79, 'value': 79},
        ]},
        'share_percent': 42,
        'next_action': {'kind': 'overdue_task', 'severity': 'high', 'entity_type': 'task', 'entity_id': 't9', 'title': 'ارسال رزومه به شرکت آلمانی', 'date': d(2), 'value': 2},
        'attention': [
          {'kind': 'overdue_task', 'severity': 'high', 'entity_type': 'task', 'entity_id': 't9', 'title': 'ارسال رزومه به شرکت آلمانی', 'date': d(2), 'value': 2},
          {'kind': 'deadline_soon', 'severity': 'medium', 'entity_type': 'task', 'entity_id': 't10', 'title': 'تحویل تمرین دانشگاه', 'date': d(-3), 'value': 3},
          {'kind': 'stale_contact', 'severity': 'low', 'entity_type': 'contact', 'entity_id': 'c1', 'title': 'معرف کاری', 'value': 41},
        ],
        'kpis': {'active_projects': 2, 'open_tasks': 7, 'overdue_tasks': 2, 'due_today_tasks': 3, 'goals_progress_percent': 62, 'habits_done_today': 1, 'habits_total': 2, 'month_income': '92000000.00', 'month_expense': '47500000.00', 'month_net': '44500000.00', 'budget_total': '60000000.00', 'budget_pressure_percent': 79.2, 'people_total': 3, 'notes_total': 9, 'upcoming_events': 2},
        'charts': {
          'weekly': [for (var i = 0; i < 12; i++) {'week_start': d(7 * (11 - i)), 'activity': 2 + (i * 7) % 11, 'tasks_completed': i % 5}],
          'finance_months': [for (var i = 0; i < 6; i++) {'jalali_year': 1405, 'jalali_month': i + 4, 'income': '${70000000 + i * 4000000}.00', 'expense': '${38000000 + i * 1500000}.00'}],
          'habit_heatmap': [for (var i = 0; i < 84; i++) {'date': d(83 - i), 'count': (i * 3) % 4 == 0 ? 0 : 1 + i % 2}],
          'distribution': {'project': 2, 'goal': 2, 'task': 18, 'habit': 2, 'contact': 3, 'note': 9},
        },
        'sections': {
          'projects': [
            {'id': 'p1', 'title': 'Veytron — هستهٔ Rust', 'status': 'in_progress', 'progress_percent': 58, 'tasks_done': 14, 'tasks_total': 24, 'spent': '2500000.00', 'budget': '10000000.00', 'currency_code': 'IRR', 'health': 'on_track'},
            {'id': 'p2', 'title': 'Personal OS', 'status': 'in_progress', 'progress_percent': 76, 'tasks_done': 30, 'tasks_total': 40, 'health': 'on_track'},
          ],
          'goals': [
            {'id': 'g1', 'title': 'مهاجرت به آلمان', 'status': 'in_progress', 'progress_percent': 62, 'kr_done': 3, 'kr_total': 5},
            {'id': 'g2', 'title': 'آلمانی B1', 'status': 'in_progress', 'progress_percent': 45, 'kr_done': 1, 'kr_total': 3},
          ],
          'tasks_open': [
            {'id': 't9', 'title': 'ارسال رزومه به شرکت آلمانی', 'status': 'todo', 'overdue': true, 'due_date': d(2)},
            {'id': 't10', 'title': 'تحویل تمرین دانشگاه', 'status': 'in_progress', 'overdue': false, 'due_date': d(-3)},
          ],
          'habits': [
            {'id': 'h1', 'title': 'آلمانی روزانه', 'adherence_percent': 82, 'current_streak': 12, 'done_today': true},
            {'id': 'h2', 'title': 'اپن‌سورس هفتگی', 'adherence_percent': 64, 'current_streak': 3, 'done_today': false},
          ],
          'people': [
            {'id': 'c1', 'title': 'معرف کاری', 'stale': true, 'open_promises': 1, 'last_contact_at': d(41)},
            {'id': 'c2', 'title': 'هم‌تیمی', 'stale': false, 'open_promises': 0, 'last_contact_at': d(2)},
          ],
          'events': [
            {'id': 'e1', 'title': 'مصاحبه فنی', 'start': d(-2), 'end': d(-2), 'location': 'آنلاین'},
          ],
          'envelopes': [
            {'id': 'env1', 'title': 'پس‌انداز مهاجرت', 'balance': '126000000.00', 'target': '300000000.00', 'progress_percent': 42},
          ],
        },
        'timeline': [
          {'id': 'act1', 'verb': 'task_completed', 'entity_type': 'task', 'entity_id': 't1', 'title': 'مرور ایشوهای OpenCode', 'created_at': d(0)},
          {'id': 'act2', 'verb': 'note_created', 'entity_type': 'note', 'entity_id': 'n1', 'title': 'نقشه راه مهاجرت', 'created_at': d(1)},
        ],
      },
    }));
  }
  @override
  Future<ApiResult<ProjectOverview>> projectOverview(String projectId) async =>
      const ApiSuccess(ProjectOverview(
        tasks: [OverviewItem(type: 'task', id: 't2', title: 'بازطراحی دفتر شب', status: 'in_progress')],
        goals: [OverviewItem(type: 'goal', id: 'g1', title: 'مهاجرت به آلمان')],
        people: [OverviewItem(type: 'contact', id: 'c1', title: 'معرف کاری')],
        notes: [OverviewItem(type: 'note', id: 'n1', title: 'یادداشت معماری')],
        moneySpent: '2500000', moneyBudget: '10000000', moneyCurrency: 'IRR',
      ));
  @override
  Future<ApiResult<List<AttachmentItem>>> listAttachments(
          {required String type, required String id}) async =>
      const ApiSuccess([]);
  @override
  Future<ApiResult<List<ActivityItem>>> activity({String? type, String? id}) async =>
      const ApiSuccess([]);
}

class _FakeProjects extends ProjectsRepository {
  _FakeProjects() : super(_api());
  @override
  Future<ApiResult<Paged<Project>>> listProjects(ProjectQuery query,
          {CancelToken? cancelToken}) async =>
      ApiSuccess(Paged(
          items: _projects, total: _projects.length, page: 1,
          pageSize: 50, totalPages: 1, hasNext: false, hasPrevious: false));
}

class _FakeAttachments extends AttachmentsRepository {
  _FakeAttachments() : super(_api());
  @override
  Future<ApiResult<List<Attachment>>> listFor(
          {required String entityType, required String entityId}) async =>
      const ApiSuccess([]);
}

class _FakeSearch extends SearchRepository {
  _FakeSearch() : super(_api());
  @override
  Future<ApiResult<SearchResults>> search(String query,
          {int page = 1, int pageSize = 20, List<String> types = const []}) async =>
      const ApiSuccess(SearchResults(groups: []));
}

class _FakePeople extends PeopleRepository {
  _FakePeople() : super(_api());
  @override
  Future<ApiResult<Paged<Contact>>> listContacts(ContactQuery query,
          {CancelToken? cancelToken}) async =>
      const ApiSuccess(Paged(items: [], total: 0, page: 1, pageSize: 50,
          totalPages: 0, hasNext: false, hasPrevious: false));
}

List<Override> _overrides({bool emptyAreas = false}) {
  final saturday = DateTime.now().subtract(
      Duration(days: (DateTime.now().weekday + 1) % 7));
  return [
    relationsRepositoryProvider.overrideWithValue(_FakeRelations()),
    projectsRepositoryProvider.overrideWithValue(_FakeProjects()),
    attachmentsRepositoryProvider.overrideWithValue(_FakeAttachments()),
    searchRepositoryProvider.overrideWithValue(_FakeSearch()),
    peopleRepositoryProvider.overrideWithValue(_FakePeople()),
    todayTasksProvider.overrideWith((ref) async => _tasks()),
    overdueTasksProvider.overrideWith((ref) async => const <PlannerTask>[]),
    dashboardProvider.overrideWith((ref) async => const DashboardData()),
    unreadNotificationCountProvider.overrideWith((ref) async => 2),
    areasProvider.overrideWith((ref) async => emptyAreas ? const <Area>[] : _areas),
    weekBoardProvider.overrideWith((ref, anchor) async => WeekBoard(days: [
          for (var i = 0; i < 7; i++)
            WeekDay(
              date: DateTime(saturday.year, saturday.month, saturday.day + i),
              cards: i == 4
                  ? const [
                      WeekCard(id: 'w1', kind: WeekCardKind.task, title: 'بازطراحی دفتر شب', subtitle: 'Personal OS'),
                      WeekCard(id: 'w2', kind: WeekCardKind.habit, title: 'آلمانی روزانه', done: true),
                      WeekCard(id: 'w3', kind: WeekCardKind.event, title: 'جلسه تیم', subtitle: '۱۰:۰۰'),
                    ]
                  : i == 5
                      ? const [WeekCard(id: 'w4', kind: WeekCardKind.task, title: 'باشگاه')]
                      : const [],
            ),
        ])),
    projectDetailProvider.overrideWith((ref, id) async => ProjectDetailData(
          project: _projects.first,
          nodes: const [],
          milestones: const [],
          progress: const ProjectProgress(
              projectId: 'p1', totalNodes: 14, completedNodes: 8, inProgressNodes: 3,
              totalMilestones: 4, completedMilestones: 2,
              overallProgress: 58),
        )),
    financeNetWorthProvider.overrideWith((ref) async => const NetWorthReport(
        totalAssets: '485000000', totalLiabilities: '32000000',
        netWorth: '453000000', functionalCurrency: 'IRR')),
    financeCashFlowProvider.overrideWith((ref) async => const CashFlowReport(
        totalIncome: '92000000', totalExpenses: '47500000',
        netCashFlow: '44500000', currencyCode: 'IRR')),
    financeSpendingProvider.overrideWith((ref) async =>
        const SpendingByCategoryReport(items: [])),
  ];
}

final _shotKey = GlobalKey();

Widget _app(String route,
    {Locale locale = const Locale('fa'),
    Brightness brightness = Brightness.light,
    bool emptyAreas = false}) {
  final router = GoRouter(
    initialLocation: route,
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/overview', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/areas', builder: (_, __) => const AreasPage()),
          GoRoute(path: '/areas/:id', builder: (_, state) => AreaDetailPage(areaId: state.pathParameters['id']!)),
          GoRoute(path: '/projects', builder: (_, __) => const ProjectsPage()),
          GoRoute(
              path: '/projects/:id',
              builder: (_, state) =>
                  ProjectDetailPage(projectId: state.pathParameters['id']!)),
          GoRoute(path: '/finance', builder: (_, __) => const FinancePage()),
          GoRoute(path: '/planner/week', builder: (_, __) => const WeekBoardPage()),
          GoRoute(path: '/planner/my-day', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/planner/tasks', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/planner/calendar', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/goals', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/habits', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/people', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/notes', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/ai', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/settings', builder: (_, __) => const OverviewPage()),
        ],
      ),
    ],
  );
  return ProviderScope(
    key: UniqueKey(),
    overrides: _overrides(emptyAreas: emptyAreas),
    child: RepaintBoundary(
      key: _shotKey,
      child: MaterialApp.router(
        theme: AppTheme.build(
            brightness: brightness, persian: locale.languageCode == 'fa'),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
}

Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Vazirmatn', ['Vazirmatn-Regular', 'Vazirmatn-Medium', 'Vazirmatn-SemiBold']),
    ('Inter', ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold']),
    ('JetBrainsMono', ['JetBrainsMono-Regular']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.pump(const Duration(milliseconds: 350));
  final boundary =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('/home/hatch/workspace/personal-os-orbit-screenshots');
    await dir.create(recursive: true);
    await File('${dir.path}/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void _size(WidgetTester tester, double w, double h) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async { SharedPreferences.setMockInitialValues({}); await _loadFonts(); });

  testWidgets('today hero fa light wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('۱۴۰۵'), findsWidgets);
    await _capture(tester, '01-today-fa-light-1600');
  });

  testWidgets('today en dark wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview',
        locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '02-today-en-dark-1600');
  });

  testWidgets('today fa dark narrow', (tester) async {
    _size(tester, 390, 844);
    await tester.pumpWidget(_app('/overview', brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '03-today-fa-dark-390');
  });

  testWidgets('areas fa light wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/areas'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('کار و مهاجرت'), findsWidgets);
    await _capture(tester, '04-areas-fa-light-1600');
  });

  testWidgets('projects en light wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/projects', locale: const Locale('en')));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '05-projects-en-light-1600');
  });

  testWidgets('project hub fa light wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/projects/p1'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '06-project-hub-fa-light-1600');
  });

  testWidgets('week board en dark wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/planner/week',
        locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '07-week-en-dark-1600');
  });

  testWidgets('finance fa light wide', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/finance'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '08-finance-fa-light-1600');
  });

  testWidgets('command palette fa light', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.search_rounded).first);
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('اقدام‌ها'), findsWidgets);
    await _capture(tester, '09-palette-fa-light-1600');
  });

  testWidgets('orbit composer fa light', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('هر چیزی را بساز…').first);
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('هر چیزی را همین‌جا بساز'), findsWidgets);
    await _capture(tester, '11-composer-fa-light-1600');
  });

  testWidgets('area create dialog fa light', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/areas'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('حوزه جدید').first);
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '10-area-dialog-fa-light-1600');
  });

  testWidgets('vertical dock arc hover fa light', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byIcon(Icons.account_balance_wallet_outlined).first));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('هزینه'), findsWidgets);
    await _capture(tester, '12-dock-arc-fa-light-1600');
    await mouse.removePointer();
  });

  testWidgets('vertical dock arc hover en dark', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview', locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byIcon(Icons.dashboard_customize_outlined).first));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('All rooms'), findsWidgets);
    await _capture(tester, '13-dock-arc-en-dark-1600');
    await mouse.removePointer();
  });

  testWidgets('mobile dock arc tap fa', (tester) async {
    _size(tester, 390, 844);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined).first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('هزینه'), findsWidgets);
    await _capture(tester, '14-dock-arc-mobile-fa-390');
  });

  testWidgets('dock customize panel fa', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.longPress(find.text('هفته').first);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('شخصی‌سازی داک'), findsWidgets);
    await _capture(tester, '15-dock-customize-fa-1600');
  });

  Future<void> hoverIcon(WidgetTester tester, IconData icon) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byIcon(icon).first));
    await tester.pump(const Duration(milliseconds: 700));
  }

  Future<void> hoverDockLabel(WidgetTester tester, String label) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel(label).first));
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets('dock arc orb 8 items en dark', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview',
        locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await hoverDockLabel(tester, 'Create');
    expect(find.text('More…'), findsWidgets);
    expect(find.text('Expense'), findsWidgets);
    await _capture(tester, '16-dock-arc-orb-en-dark-1600');
  });

  testWidgets('dock arc rooms 2 items en dark', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview',
        locale: const Locale('en'),
        brightness: Brightness.dark,
        emptyAreas: true));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await hoverDockLabel(tester, 'Rooms\nRooms');
    expect(find.text('All rooms'), findsWidgets);
    expect(find.text('New area'), findsWidgets);
    await _capture(tester, '17-dock-arc-rooms2-en-dark-1600');
  });

  testWidgets('dock arc today top fa light', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await hoverDockLabel(tester, 'امروز\nامروز');
    expect(find.text('قدم بعدی'), findsWidgets);
    await _capture(tester, '18-dock-arc-today-fa-light-1600');
  });

  testWidgets('dock arc all bottom en dark', (tester) async {
    _size(tester, 1600, 1000);
    await tester.pumpWidget(_app('/overview',
        locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await hoverIcon(tester, Icons.grid_view_rounded);
    expect(find.text('Customize dock'), findsWidgets);
    await _capture(tester, '19-dock-arc-all-en-dark-1600');
  });

  testWidgets('dock arc orb mobile fa', (tester) async {
    _size(tester, 390, 844);
    await tester.pumpWidget(_app('/overview', brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.bySemanticsLabel('ساخت').first);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('بیشتر…'), findsWidgets);
    await _capture(tester, '20-dock-arc-orb-mobile-fa-390');
  });

  testWidgets('area room populated fa light wide', (tester) async {
    _size(tester, 1600, 1100);
    await tester.pumpWidget(_app('/areas/a1'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('نبض حوزه'), findsWidgets);
    await _capture(tester, '21-area-room-fa-light-1600');
  });

  testWidgets('area room work lens en dark wide', (tester) async {
    _size(tester, 1600, 1100);
    await tester.pumpWidget(_app('/areas/a1', locale: const Locale('en'), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Work'));
    await tester.pump(const Duration(milliseconds: 500));
    await _capture(tester, '22-area-room-work-en-dark-1600');
  });

  testWidgets('area room populated fa narrow', (tester) async {
    _size(tester, 390, 900);
    await tester.pumpWidget(_app('/areas/a1'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, '23-area-room-fa-390');
  });

  testWidgets('area room empty fa light wide', (tester) async {
    _size(tester, 1600, 1100);
    await tester.pumpWidget(_app('/areas/a-empty'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('هنوز سیگنالی نیست'), findsWidgets);
    await _capture(tester, '24-area-room-empty-fa-1600');
  });
}
