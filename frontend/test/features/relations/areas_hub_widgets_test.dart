import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/app/router/nav_destinations.dart';
import 'package:personal_os/core/design_system/components/buttons.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/attachments/data/attachments_repository.dart';
import 'package:personal_os/features/attachments/domain/attachment.dart';
import 'package:personal_os/features/projects/domain/project.dart';
import 'package:personal_os/features/projects/presentation/project_hub.dart';
import 'package:personal_os/features/relations/data/relations_repository.dart';
import 'package:personal_os/features/relations/domain/relations.dart';
import 'package:personal_os/features/relations/presentation/area_widgets.dart';
import 'package:personal_os/features/relations/presentation/areas_page.dart';
import 'package:personal_os/features/relations/presentation/entity_picker.dart';

class _FakeRelations extends RelationsRepository {
  _FakeRelations(this.areaRows) : super(null);

  final List<Area> areaRows;

  @override
  Future<ApiResult<List<Area>>> listAreas() async =>
      ApiSuccess(List.of(areaRows));

  @override
  Future<ApiResult<Area>> getArea(String id) async =>
      ApiSuccess(areaRows.firstWhere((a) => a.id == id));

  @override
  Future<ApiResult<List<EntityRef>>> areaEntities(String areaId) async =>
      const ApiSuccess([]);

  @override
  Future<ApiResult<ProjectOverview>> projectOverview(String projectId) async =>
      const ApiSuccess(
        ProjectOverview(
          tasks: [
            OverviewItem(
                type: 'task', id: 't1', title: 'Send CV', status: 'todo'),
          ],
          goals: [OverviewItem(type: 'goal', id: 'g1', title: 'Germany goal')],
          people: [
            OverviewItem(type: 'contact', id: 'c1', title: 'Referrer'),
          ],
          notes: [OverviewItem(type: 'note', id: 'n1', title: 'Plan notes')],
          transactions: [
            OverviewItem(
              type: 'transaction',
              id: 'tx1',
              title: 'Course fee',
              amount: '500000',
              currencyCode: 'IRR',
            ),
          ],
          moneySpent: '500000',
          moneyBudget: '1000000',
          moneyIncome: '2000000',
          moneyCurrency: 'IRR',
        ),
      );

  @override
  Future<ApiResult<List<AttachmentItem>>> listAttachments({
    required String type,
    required String id,
  }) async =>
      const ApiSuccess([]);

  @override
  Future<ApiResult<List<ActivityItem>>> activity({
    String? type,
    String? id,
  }) async =>
      const ApiSuccess([]);
}

class _FakeAttachments extends AttachmentsRepository {
  _FakeAttachments() : super(testApiClient(Dio(), MemoryTokenStore()));

  @override
  Future<ApiResult<List<Attachment>>> listFor({
    required String entityType,
    required String entityId,
  }) async =>
      const ApiSuccess([]);
}

Widget _app(Widget home, _FakeRelations fake,
        {Locale locale = const Locale('en')}) =>
    ProviderScope(
      overrides: [
        relationsRepositoryProvider.overrideWithValue(fake),
        attachmentsRepositoryProvider.overrideWithValue(_FakeAttachments()),
      ],
      child: MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          persian: locale.languageCode == 'fa',
        ),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: home),
        ),
      ),
    );

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('areas empty state invites creating own area, nothing seeded',
      (tester) async {
    _desktop(tester);
    final fake = _FakeRelations([]);
    await tester.pumpWidget(_app(const AreasPage(), fake));
    await tester.pumpAndSettle();

    expect(find.text('No areas yet'), findsOneWidget);
    expect(find.text('Create your first area'), findsOneWidget);
    // No prefilled/seeded area names anywhere on the page.
    expect(find.text('Work'), findsNothing);
    expect(find.text('Health'), findsNothing);
    expect(find.text('Migration'), findsNothing);

    // Example appears only as form hint text.
    await tester.tap(find.text('Create your first area'));
    await tester.pumpAndSettle();
    expect(find.text('e.g. Work, Health, Family…'), findsOneWidget);
    expect(find.text('Icon'), findsOneWidget);
    expect(find.text('Order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('areas empty state in Persian', (tester) async {
    _desktop(tester);
    final fake = _FakeRelations([]);
    await tester
        .pumpWidget(_app(const AreasPage(), fake, locale: const Locale('fa')));
    await tester.pumpAndSettle();
    expect(find.text('اولین حوزه‌ات را بساز'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('area picker selects an area and filter chips report taps',
      (tester) async {
    _desktop(tester);
    final fake = _FakeRelations(const [
      Area(id: 'a1', name: 'Family', color: '#2F6F62', icon: 'home'),
      Area(id: 'a2', name: 'Study', color: '#2A5C8A', icon: 'school'),
    ]);
    String? pickedId;
    String? filterId = 'unset';
    await tester.pumpWidget(
      _app(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AreaFilterChips(
              selectedAreaId: null,
              onChanged: (id) => filterId = id,
            ),
            const SizedBox(height: 24),
            StatefulBuilder(
              builder: (context, setState) => AreaSelectorField(
                areaId: pickedId,
                onChanged: (area) => setState(() => pickedId = area?.id),
              ),
            ),
          ],
        ),
        fake,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All areas'), findsOneWidget);
    await tester.tap(find.text('Study').first);
    await tester.pumpAndSettle();
    expect(filterId, 'a2');

    await tester.tap(find.text('No area'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Family').last);
    await tester.pumpAndSettle();
    expect(pickedId, 'a1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('project hub tabs and direct-add buttons are present',
      (tester) async {
    _desktop(tester);
    final fake = _FakeRelations(const [
      Area(id: 'a1', name: 'Family', color: '#2F6F62'),
    ]);
    const project = Project(
      id: 'p1',
      title: 'Migration project',
      areaId: 'a1',
      areaName: 'Family',
      budget: 1000000,
    );
    await tester.pumpWidget(
      _app(
        const ProjectHubTabs(
          project: project,
          progressPanel: null,
          treePanel: SizedBox(child: Text('nodes-panel')),
          milestonePanel: SizedBox(child: Text('milestones-panel')),
        ),
        fake,
      ),
    );
    await tester.pumpAndSettle();

    // All hub tabs.
    for (final label in [
      'Overview',
      'Tasks',
      'Milestones & nodes',
      'Finance',
      'Goals',
      'People',
      'Notes & files',
      'Timeline',
      'Related',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Overview direct-add + budget vs actual.
    expect(find.text('Add task'), findsOneWidget);
    expect(find.text('Budget vs actual'), findsOneWidget);

    await tester.tap(find.text('Tasks').first);
    await tester.pumpAndSettle();
    expect(find.text('Send CV'), findsOneWidget);
    expect(find.text('Board'), findsOneWidget);

    await tester.tap(find.text('Finance').first);
    await tester.pumpAndSettle();
    expect(find.text('Add income'), findsOneWidget);
    expect(find.text('Add expense'), findsWidgets);
    expect(find.text('Recent transactions'), findsOneWidget);
    expect(find.text('Course fee'), findsOneWidget);

    await tester.tap(find.text('Goals').first);
    await tester.pumpAndSettle();
    expect(find.text('Create goal'), findsOneWidget);
    expect(find.text('Link goal'), findsOneWidget);
    expect(find.text('Germany goal'), findsOneWidget);

    await tester.tap(find.text('People').first);
    await tester.pumpAndSettle();
    expect(find.text('Add person'), findsOneWidget);
    expect(find.text('Link person'), findsOneWidget);

    await tester.ensureVisible(find.text('Notes & files').first);
    await tester.tap(find.text('Notes & files').first);
    await tester.pumpAndSettle();
    expect(find.text('Create note'), findsOneWidget);
    expect(find.text('Plan notes'), findsOneWidget);
    expect(find.text('Add attachment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('area aggregate and hub payloads parse tolerantly', () {
    final agg = AreaAggregate.fromJson({
      'area': {'id': 'a1', 'name': 'Family'},
      'projects': [
        {'id': 'p1', 'title': 'P'},
      ],
      'people': [
        {'id': 'c1', 'name': 'Sara'},
      ],
      'finance': {
        'income_total': '10',
        'expense_total': '4',
        'currency': 'IRR'
      },
    });
    expect(agg.of(EntityTypes.project).single.title, 'P');
    expect(agg.of(EntityTypes.contact).single.title, 'Sara');
    expect(agg.income, '10');
    expect(agg.expense, '4');

    final hub = ProjectOverview.fromJson({
      'sections': {
        'tasks': [
          {'id': 't1', 'title': 'T'},
        ],
      },
      'recent_transactions': [
        {'id': 'tx1', 'description': 'Fee', 'amount': '5'},
      ],
      'money': {'spent': '5', 'budget': '9', 'income': '20'},
    });
    expect(hub.tasks.single.title, 'T');
    expect(hub.transactions.single.amount, '5');
    expect(hub.moneyIncome, '20');
  });

  test('exact backend area aggregate shape parses', () {
    final agg = AreaAggregate.fromJson({
      'area': {'id': 'a1', 'name': 'مهاجرت من', 'color': '#2F6F62'},
      'counts': {
        'projects': 1,
        'project': 1,
        'goals': 1,
        'goal': 1,
        'tasks': 2,
        'task': 2,
        'habits': 1,
        'notes': 1,
        'contacts': 1,
        'accounts': 1,
        'budgets': 1,
        'envelopes': 1,
      },
      'entities': {
        'project': [
          {'id': 'p1', 'title': 'پروژه'}
        ],
        'task': [
          {'id': 't1', 'title': 'کار'}
        ],
      },
      'recent': {
        'projects': [
          {'id': 'p1', 'title': 'پروژه', 'status': 'active'}
        ],
        'tasks': [
          {'id': 't1', 'title': 'کار', 'status': 'todo'}
        ],
        'contacts': [
          {'id': 'c1', 'title': 'سارا'}
        ],
      },
      'finance': {
        'currency_code': 'IRR',
        'income': '5000000.00',
        'expense': '2500000.00',
        'net': '2500000.00',
        'budget_total': '4000000.00',
        'envelope_target_total': '1000000.00',
        'envelope_balance_total': '250000.00',
        'recent_transactions': [
          {
            'id': 'tx1',
            'title': 'هزینه',
            'amount': '2500000.00',
            'currency_code': 'IRR',
            'transaction_type': 'expense'
          },
        ],
      },
      'rollup': {'tasks_total': 2, 'tasks_done': 1, 'progress_percent': 50},
    });
    expect(agg.area?.name, 'مهاجرت من');
    expect(agg.counts['project'], 1);
    expect(agg.counts['task'], 2);
    expect(agg.of(EntityTypes.project).single.title, 'پروژه');
    expect(agg.of(EntityTypes.contact).single.title, 'سارا');
    expect(agg.of(EntityTypes.transaction).single.amount, '2500000.00');
    expect(agg.income, '5000000.00');
    expect(agg.expense, '2500000.00');
    expect(agg.balance, '2500000.00');
    expect(agg.budget, '4000000.00');
    expect(agg.envelopeTarget, '1000000.00');
    expect(agg.envelopeBalance, '250000.00');
    expect(agg.currencyCode, 'IRR');
  });

  test('exact backend project hub shape parses', () {
    final hub = ProjectOverview.fromJson({
      'project': {'id': 'p1', 'title': 'پروژه', 'area_id': 'a1'},
      'tasks': [
        {'id': 't1', 'title': 'T', 'status': 'done'}
      ],
      'tasks_by_status': {'done': 1, 'in_progress': 1, 'todo': 1},
      'milestones': [
        {'id': 'm1', 'title': 'نقطه عطف', 'status': 'completed'},
        {'id': 'm2', 'title': 'بعدی', 'status': 'not_started'},
      ],
      'goals': [
        {'id': 'g1', 'title': 'G'}
      ],
      'people': [
        {'id': 'c1', 'title': 'Sara'}
      ],
      'contacts': [
        {'id': 'c1', 'title': 'Sara'}
      ],
      'notes': [
        {'id': 'n1', 'title': 'N'}
      ],
      'attachments': [
        {'id': 'at1', 'filename': 'doc.pdf'}
      ],
      'counts': {
        'tasks': 3,
        'goals': 1,
        'people': 1,
        'notes': 1,
        'attachments': 1,
        'milestones': 2,
        'milestones_done': 1
      },
      'money': {
        'budget': '10000000.00',
        'income': '5000000.00',
        'expense': '2500000.00',
        'spent': '2500000.00',
        'net': '2500000.00',
        'remaining': '7500000.00',
        'budget_utilization_percent': 25.0,
        'currency_code': 'IRR',
        'transactions': [
          {
            'id': 'tx1',
            'title': 'Fee',
            'amount': '2500000.00',
            'currency_code': 'IRR'
          },
        ],
      },
      'finance': {'budget': '10000000.00', 'currency_code': 'IRR'},
      'rollup': {'tasks_total': 3, 'tasks_done': 1},
    });
    expect(hub.moneyBudget, '10000000.00');
    expect(hub.moneyExpense, '2500000.00');
    expect(hub.moneyRemaining, '7500000.00');
    expect(hub.budgetUtilizationPercent, 25.0);
    expect(hub.transactions.single.title, 'Fee');
    expect(hub.milestones.map((m) => m.title), ['نقطه عطف', 'بعدی']);
    expect(hub.tasksByStatus['done'], 1);
    expect(hub.counts['milestone'], 2);
    expect(hub.attachments.single.name, 'doc.pdf');
  });

  testWidgets('nav is grouped, deduped, secondary stays reachable',
      (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(_app(
      Builder(builder: (context) {
        l10n = AppLocalizations.of(context);
        return const SizedBox.shrink();
      }),
      _FakeRelations([]),
    ));
    final items = buildNavItems(l10n);
    expect(items.every((i) => i.group != null), isTrue);
    expect(items.map((i) => i.group).toSet().length, greaterThanOrEqualTo(5));
    final paths = items.map((i) => i.path).toList();
    expect(paths.toSet().length, paths.length);
    expect(paths, isNot(contains('/notifications')));
    expect(secondaryNavItems(l10n).map((i) => i.path),
        containsAll(['/notifications', '/capture']));
    final planner = items.firstWhere((i) => i.path == '/planner/my-day');
    expect(planner.children.map((c) => c.path), isNot(contains('/capture')));
  });

  testWidgets('areas empty state fits narrow fa and en, targets >= 40',
      (tester) async {
    for (final locale in [const Locale('en'), const Locale('fa')]) {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
          _app(const AreasPage(), _FakeRelations([]), locale: locale));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale');
      final button = find.byType(AppButton).first;
      expect(tester.getSize(button).height, greaterThanOrEqualTo(40));
    }
  });
}
