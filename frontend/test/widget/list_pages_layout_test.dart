import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/core/design_system/components/surfaces.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/errors/app_error.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/finance/presentation/accounts_section.dart';
import 'package:personal_os/features/finance/presentation/finance_controller.dart';
import 'package:personal_os/features/goals/data/goals_repository.dart';
import 'package:personal_os/features/goals/domain/goal.dart';
import 'package:personal_os/features/goals/presentation/goals_page.dart';
import 'package:personal_os/features/people/data/people_repository.dart';
import 'package:personal_os/features/people/domain/contact.dart';
import 'package:personal_os/features/people/presentation/people_page.dart';
import 'package:personal_os/features/planner/data/planner_repository.dart';
import 'package:personal_os/features/planner/domain/planner_task.dart';
import 'package:personal_os/features/planner/presentation/inbox_page.dart';
import 'package:personal_os/features/planner/presentation/tasks_controller.dart';
import 'package:personal_os/features/planner/presentation/tasks_page.dart';
import 'package:personal_os/features/projects/data/projects_repository.dart';
import 'package:personal_os/features/projects/domain/project.dart';
import 'package:personal_os/features/projects/presentation/projects_page.dart';

ApiClient _dummyApi() => testApiClient(Dio(), MemoryTokenStore());

Paged<T> _page<T>(List<T> items) => Paged<T>(
      items: items,
      total: items.length,
      page: 1,
      pageSize: 50,
      totalPages: items.isEmpty ? 0 : 1,
      hasNext: false,
      hasPrevious: false,
    );

class _FakeProjectsRepository extends ProjectsRepository {
  _FakeProjectsRepository() : super(_dummyApi());
  final List<Project> items = [];

  @override
  Future<ApiResult<Paged<Project>>> listProjects(ProjectQuery query, {CancelToken? cancelToken}) async =>
      ApiSuccess(_page(List.of(items)));

  @override
  Future<ApiResult<Project>> createProject(ProjectDraft draft) async {
    final project = Project(id: 'p-${items.length + 1}', title: draft.title.trim());
    items.insert(0, project);
    return ApiSuccess(project, statusCode: 201);
  }
}

class _FakePeopleRepository extends PeopleRepository {
  _FakePeopleRepository() : super(_dummyApi());
  final List<Contact> items = [];

  @override
  Future<ApiResult<Paged<Contact>>> listContacts(ContactQuery query, {CancelToken? cancelToken}) async =>
      ApiSuccess(_page(List.of(items)));

  @override
  Future<ApiResult<Contact>> createContact(ContactDraft draft) async {
    final contact = Contact(
      id: 'c-${items.length + 1}',
      firstName: draft.firstName.trim(),
      lastName: draft.lastName.trim(),
    );
    items.insert(0, contact);
    return ApiSuccess(contact, statusCode: 201);
  }
}

class _FakeGoalsRepository extends GoalsRepository {
  _FakeGoalsRepository(this.result) : super(_dummyApi());
  final ApiResult<Paged<Goal>> result;

  @override
  Future<ApiResult<Paged<Goal>>> listGoals(GoalsQuery query,
          {int page = 1, int pageSize = 100, CancelToken? cancelToken}) async =>
      result;
}

class _FakePlannerRepository extends PlannerRepository {
  _FakePlannerRepository(this.items) : super(_dummyApi());
  final List<PlannerTask> items;

  @override
  Future<ApiResult<Paged<PlannerTask>>> listTasks(TaskQuery query, {CancelToken? cancelToken}) async =>
      ApiSuccess(_page(List.of(items)));
}

Widget _harness(Widget page, {List<Override> overrides = const []}) => ProviderScope(
      // Fresh scope per pump: re-pumping with different overrides in
      // one test must not reuse the previous test's provider state.
      key: UniqueKey(),
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.light, persian: false),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: Padding(padding: const EdgeInsets.all(24), child: page)),
      ),
    );

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  // Regression: AppPanel shrink-wrapped its Column, so a ListView body
  // inside an Expanded panel got unbounded height, threw rendering
  // assertions ("hit test a render box with no size") and the list
  // rendered empty — most visibly right after creating a project.
  testWidgets('AppPanel gives a ListView body bounded height when allocated exact height', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_harness(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('header'),
          Expanded(
            child: AppPanel(
              flush: true,
              child: ListView(children: const [Text('row one'), Text('row two')]),
            ),
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('row one'), findsOneWidget);
    expect(find.text('row two'), findsOneWidget);
  });

  testWidgets('AppPanel gives a Column-with-Expanded body bounded height (tasks pattern)', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_harness(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AppPanel(
              flush: true,
              child: Column(
                children: [
                  Expanded(child: ListView(children: const [Text('task row')])),
                  const Text('load more'),
                ],
              ),
            ),
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('task row'), findsOneWidget);
    expect(find.text('load more'), findsOneWidget);
  });

  testWidgets('AppPanel still shrink-wraps inside a scroll view', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_harness(
      ListView(
        children: const [
          AppPanel(title: 'Panel', child: Text('panel body')),
          SizedBox(height: 16),
          Text('after panel'),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('panel body'), findsOneWidget);
    // Shrink-wrapped: the following content sits near the top, not
    // pushed to the bottom of the 900px viewport.
    expect(tester.getTopLeft(find.text('after panel')).dy, lessThan(300));
  });

  testWidgets('creating a project shows it in the projects list (desktop)', (tester) async {
    _desktop(tester);
    final repo = _FakeProjectsRepository();
    await tester.pumpWidget(_harness(
      const ProjectsPage(),
      overrides: [projectsRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('New project').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)).first,
      'Apollo',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Apollo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // flush snackbar timer
  });

  testWidgets('creating a contact shows it in the people list (desktop)', (tester) async {
    _desktop(tester);
    final repo = _FakePeopleRepository();
    await tester.pumpWidget(_harness(
      const PeoplePage(),
      overrides: [peopleRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('New contact').first);
    await tester.pumpAndSettle();
    final dialogFields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    await tester.enterText(dialogFields.first, 'Ada Lovelace');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('goals list renders items and a scrollable error state', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_harness(
      const GoalsPage(),
      overrides: [
        goalsRepositoryProvider.overrideWithValue(
          _FakeGoalsRepository(ApiSuccess(_page(const [Goal(id: 'g1', title: 'Ship it')]))),
        ),
      ],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ship it'), findsOneWidget);

    await tester.pumpWidget(_harness(
      const GoalsPage(),
      overrides: [
        goalsRepositoryProvider.overrideWithValue(
          _FakeGoalsRepository(const ApiFailure<Paged<Goal>>(NetworkError())),
        ),
      ],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('finance accounts, tasks and inbox lists render at desktop size', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_harness(
      const FinanceAccountsSection(),
      overrides: [
        financeAccountsProvider.overrideWith(
          (ref) async => const [FinanceAccount(id: 'a1', name: 'Main account', currentBalance: '1000')],
        ),
      ],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Main account'), findsOneWidget);

    final planner = _FakePlannerRepository(const [
      PlannerTask(id: 't1', title: 'Write tests', status: TaskStatus.inbox),
    ]);
    await tester.pumpWidget(_harness(
      const TasksPage(),
      overrides: [plannerRepositoryProvider.overrideWithValue(planner)],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Write tests'), findsOneWidget);

    await tester.pumpWidget(_harness(
      const InboxPage(),
      overrides: [plannerRepositoryProvider.overrideWithValue(planner)],
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Write tests'), findsOneWidget);
  });
}
