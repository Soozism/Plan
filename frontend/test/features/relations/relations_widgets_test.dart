import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/core/design_system/components/buttons.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/features/relations/data/relations_repository.dart';
import 'package:personal_os/features/relations/domain/relations.dart';
import 'package:personal_os/features/relations/presentation/areas_page.dart';
import 'package:personal_os/features/relations/presentation/entity_picker.dart';
import 'package:personal_os/features/relations/presentation/project_overview_sections.dart';
import 'package:personal_os/features/relations/presentation/related_panel.dart';

class FakeRelationsRepository extends RelationsRepository {
  FakeRelationsRepository() : super(null);

  final List<EntityLink> linkRows = [
    const EntityLink(
      id: 'l1',
      relationType: RelationType.involves,
      sourceType: 'project',
      sourceId: 'p1',
      sourceTitle: 'Migration',
      targetType: 'contact',
      targetId: 'c1',
      targetTitle: 'Referrer',
    ),
    const EntityLink(
      id: 'l2',
      relationType: RelationType.mentions,
      sourceType: 'note',
      sourceId: 'n1',
      sourceTitle: 'Meeting notes',
      targetType: 'project',
      targetId: 'p1',
      targetTitle: 'Migration',
    ),
  ];

  final List<EntityRef> searchRows = const [
    EntityRef(type: 'task', id: 't1', title: 'Send CV'),
    EntityRef(type: 'goal', id: 'g1', title: 'Germany goal'),
    EntityRef(type: 'goal', id: 'g2', title: 'German B1'),
    EntityRef(type: 'contact', id: 'c1', title: 'Referrer'),
  ];

  final List<Area> areaRows = [
    const Area(
      id: 'a1',
      name: 'Migration',
      color: '#2F6F62',
      counts: {'project': 1, 'goal': 2, 'task': 5},
    ),
    const Area(
      id: 'a2',
      name: 'Health',
      color: '#B3261E',
      counts: {'habit': 2},
    ),
  ];

  EntityLink? createdLink;
  String? deletedLinkId;

  @override
  Future<ApiResult<LinksBundle>> links({
    required String type,
    required String id,
  }) async => ApiSuccess(
    LinksBundle(
      outgoing: linkRows.where((l) => l.isOutgoingFrom(type, id)).toList(),
      incoming: linkRows.where((l) => !l.isOutgoingFrom(type, id)).toList(),
    ),
  );

  @override
  Future<ApiResult<EntityLink>> createLink({
    required String sourceType,
    required String sourceId,
    required String targetType,
    required String targetId,
    required RelationType relationType,
  }) async {
    final link = EntityLink(
      id: 'l-new',
      relationType: relationType,
      sourceType: sourceType,
      sourceId: sourceId,
      sourceTitle: 'Migration',
      targetType: targetType,
      targetId: targetId,
      targetTitle: searchRows.firstWhere((e) => e.id == targetId).title,
    );
    createdLink = link;
    linkRows.add(link);
    return ApiSuccess(link);
  }

  @override
  Future<ApiResult<void>> deleteLink(String linkId) async {
    deletedLinkId = linkId;
    linkRows.removeWhere((l) => l.id == linkId);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<List<EntityRef>>> searchEntities({
    String query = '',
    List<String> types = EntityTypes.pickerTypes,
  }) async => ApiSuccess(
    searchRows
        .where((e) => types.contains(e.type))
        .where(
          (e) =>
              query.isEmpty ||
              e.title.toLowerCase().contains(query.toLowerCase()),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<Backlink>>> backlinks({
    required String type,
    required String id,
  }) async => const ApiSuccess([
    Backlink(
      sourceType: 'note',
      sourceId: 'n1',
      sourceTitle: 'Meeting notes',
      snippet: 'about [[Migration]] plan',
    ),
  ]);

  @override
  Future<ApiResult<List<ActivityItem>>> activity({
    String? type,
    String? id,
  }) async => ApiSuccess([
    ActivityItem(
      id: 'act1',
      verb: 'task_completed',
      entityType: 'task',
      entityId: 't1',
      title: 'Send CV',
      createdAt: DateTime(2026, 12, 23, 10),
    ),
  ]);

  @override
  Future<ApiResult<List<AttachmentItem>>> listAttachments({
    required String type,
    required String id,
  }) async => const ApiSuccess([
    AttachmentItem(id: 'f1', name: 'cv.pdf', sizeBytes: 2048),
  ]);

  @override
  Future<ApiResult<List<Area>>> listAreas() async =>
      ApiSuccess(List.of(areaRows));

  @override
  Future<ApiResult<Area>> getArea(String id) async =>
      ApiSuccess(areaRows.firstWhere((a) => a.id == id));

  @override
  Future<ApiResult<Area>> createArea(Area draft) async {
    final area = Area(id: 'a-new', name: draft.name, color: draft.color);
    areaRows.add(area);
    return ApiSuccess(area);
  }

  @override
  Future<ApiResult<List<EntityRef>>> areaEntities(String areaId) async =>
      const ApiSuccess([
        EntityRef(type: 'project', id: 'p1', title: 'Migration project'),
        EntityRef(type: 'goal', id: 'g1', title: 'Germany goal'),
        EntityRef(type: 'task', id: 't1', title: 'Send CV'),
      ]);

  @override
  Future<ApiResult<AreaAggregate>> areaAggregate(String areaId) async =>
      ApiSuccess(AreaAggregate.fromJson({
        'area': {'id': 'a1', 'name': 'Migration', 'color': '#2F6F62'},
        'counts': {'projects': 1, 'goals': 1, 'tasks': 5},
        'recent': {
          'projects': [
            {'id': 'p1', 'title': 'Migration project', 'status': 'in_progress'}
          ],
          'goals': [
            {'id': 'g1', 'title': 'Germany goal', 'status': 'in_progress'}
          ],
          'transactions': [
            {
              'id': 'tx1',
              'title': 'Course fee',
              'amount': '500000',
              'currency_code': 'IRR',
              'status': 'expense'
            }
          ],
        },
        'finance': {
          'currency_code': 'IRR',
          'income': '2000000.00',
          'expense': '500000.00',
          'net': '1500000.00',
          'budget_total': '4000000.00',
        },
        'dashboard': {
          'pulse': {
            'score': 72,
            'label': 'steady',
            'components': [
              {'code': 'tasks', 'score': 60, 'value': 1},
              {'code': 'goals', 'score': 80, 'value': 80},
            ],
          },
          'share_percent': 40,
          'next_action': {
            'kind': 'overdue_task',
            'severity': 'high',
            'entity_type': 'task',
            'entity_id': 't1',
            'title': 'Send CV',
            'value': 2,
          },
          'attention': [
            {
              'kind': 'overdue_task',
              'severity': 'high',
              'entity_type': 'task',
              'entity_id': 't1',
              'title': 'Send CV',
              'value': 2,
            }
          ],
          'kpis': {
            'active_projects': 1,
            'open_tasks': 3,
            'overdue_tasks': 1,
            'due_today_tasks': 1,
            'goals_progress_percent': 55,
            'habits_done_today': 1,
            'habits_total': 2,
            'month_income': '2000000.00',
            'month_expense': '500000.00',
            'month_net': '1500000.00',
            'budget_total': '4000000.00',
            'budget_pressure_percent': 12.5,
            'people_total': 1,
            'notes_total': 2,
            'upcoming_events': 1,
          },
          'charts': {
            'weekly': [
              for (var i = 0; i < 12; i++)
                {
                  'week_start': '2026-10-03',
                  'activity': i,
                  'tasks_completed': i % 3,
                }
            ],
            'finance_months': [
              for (var i = 0; i < 6; i++)
                {
                  'jalali_year': 1405,
                  'jalali_month': i + 1,
                  'income': '1000000.00',
                  'expense': '400000.00',
                }
            ],
            'habit_heatmap': [
              for (var i = 0; i < 84; i++)
                {'date': '2026-10-03', 'count': i % 3}
            ],
            'distribution': {'project': 1, 'goal': 1, 'task': 5},
          },
          'sections': {
            'projects': [
              {
                'id': 'p1',
                'title': 'Migration project',
                'status': 'in_progress',
                'progress_percent': 58,
                'tasks_done': 3,
                'tasks_total': 5,
                'health': 'on_track',
              }
            ],
            'goals': [
              {
                'id': 'g1',
                'title': 'Germany goal',
                'status': 'in_progress',
                'progress_percent': 55,
                'kr_done': 1,
                'kr_total': 2,
              }
            ],
            'tasks_open': [
              {
                'id': 't1',
                'title': 'Send CV',
                'status': 'todo',
                'overdue': true,
              }
            ],
            'habits': [
              {
                'id': 'h1',
                'title': 'German daily',
                'adherence_percent': 71,
                'current_streak': 4,
                'done_today': true,
              }
            ],
            'people': [
              {
                'id': 'c1',
                'title': 'Referrer',
                'stale': false,
                'open_promises': 1,
              }
            ],
            'events': [],
            'envelopes': [],
          },
          'timeline': [
            {
              'id': 'act1',
              'verb': 'task_completed',
              'entity_type': 'task',
              'entity_id': 't1',
              'title': 'Send CV',
              'created_at': '2026-12-23T10:00:00',
            }
          ],
        },
      }));

  @override
  Future<ApiResult<List<TagItem>>> listTags() async => const ApiSuccess([
    TagItem(id: 'tag1', name: 'urgent'),
    TagItem(id: 'tag2', name: 'germany'),
  ]);

  @override
  Future<ApiResult<ProjectOverview>> projectOverview(String projectId) async =>
      const ApiSuccess(
        ProjectOverview(
          tasks: [
            OverviewItem(
              type: 'task',
              id: 't1',
              title: 'Send CV',
              status: 'todo',
            ),
          ],
          goals: [OverviewItem(type: 'goal', id: 'g1', title: 'Germany goal')],
          people: [OverviewItem(type: 'contact', id: 'c1', title: 'Referrer')],
          notes: [OverviewItem(type: 'note', id: 'n1', title: 'Meeting notes')],
          attachments: [AttachmentItem(id: 'f1', name: 'cv.pdf')],
          moneySpent: '500000',
          moneyBudget: '1000000',
          moneyCurrency: 'IRR',
          rollup: Rollup(
            tasksTotal: 4,
            tasksDone: 2,
            tasksInProgress: 1,
            hoursLogged: 6,
            spentAmount: '500000',
            budgetAmount: '1000000',
            currencyCode: 'IRR',
          ),
        ),
      );
}

Widget _app(
  Widget home,
  FakeRelationsRepository fake, {
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [relationsRepositoryProvider.overrideWithValue(fake)],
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
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'RelatedPanel groups links and add-link flow creates a typed link',
    (tester) async {
      _desktop(tester);
      final fake = FakeRelationsRepository();
      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(
            child: RelatedPanel(entityType: 'project', entityId: 'p1'),
          ),
          fake,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Related'), findsOneWidget);
      expect(find.text('Outgoing'), findsOneWidget);
      expect(find.text('Incoming'), findsOneWidget);
      expect(find.text('Referrer'), findsOneWidget);
      expect(find.text('Meeting notes'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_link_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Choose an item'), findsOneWidget);

      await tester.tap(find.text('Germany goal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Serves'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Add link'));
      await tester.pumpAndSettle();

      expect(fake.createdLink?.targetId, 'g1');
      expect(fake.createdLink?.relationType, RelationType.serves);
      expect(find.text('Germany goal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('RelatedPanel delete link asks and removes', (tester) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: RelatedPanel(entityType: 'project', entityId: 'p1'),
        ),
        fake,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.link_off_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Remove link?'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(fake.deletedLinkId, 'l1');
    expect(find.text('Referrer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EntityPicker filters by type chip and multi-selects', (
    tester,
  ) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    var selection = <EntityRef>[];
    await tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: EntityPicker(
            types: const [EntityTypes.task, EntityTypes.goal],
            multi: true,
            onChanged: (value) => selection = value,
          ),
        ),
        fake,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Send CV'), findsOneWidget);
    expect(find.text('Germany goal'), findsOneWidget);

    await tester.tap(find.text('Goal').first);
    await tester.pumpAndSettle();
    expect(find.text('Send CV'), findsNothing);
    expect(find.text('German B1'), findsOneWidget);

    await tester.tap(find.text('Germany goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('German B1'));
    await tester.pumpAndSettle();
    expect(selection.map((e) => e.id), containsAll(['g1', 'g2']));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AreasPage lists rollup counts and creates an area', (
    tester,
  ) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    await tester.pumpWidget(_app(const AreasPage(), fake));
    await tester.pumpAndSettle();

    expect(find.text('Life areas'), findsOneWidget);
    expect(find.text('Migration'), findsOneWidget);
    expect(find.text('Health'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'New area'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Family');
    await tester.tap(find.widgetWithText(AppButton, 'Save'));
    await tester.pumpAndSettle();

    expect(fake.areaRows.map((a) => a.name), contains('Family'));
    expect(find.text('Family'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AreaDetailPage shows counts and grouped linked entities', (
    tester,
  ) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    await tester.pumpWidget(_app(const AreaDetailPage(areaId: 'a1'), fake));
    await tester.pumpAndSettle();

    expect(find.text('Migration'), findsWidgets);
    // Rich room overview: pulse, next action, KPIs, direct-add bar.
    expect(find.text('Add project'), findsOneWidget);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.textContaining('Area pulse'), findsWidgets);
    expect(find.text('Next action'), findsOneWidget);
    expect(find.text('Send CV'), findsWidgets);
    expect(find.text('This room at a glance'), findsOneWidget);
    // Work lens: project + goal rows with progress.
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(find.text('Migration project'), findsOneWidget);
    expect(find.text('Germany goal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProjectOverviewSections renders linked sections and money', (
    tester,
  ) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: ProjectOverviewSections(projectId: 'p1'),
        ),
        fake,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Send CV'), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.textContaining('500,000'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Attachments'), 300);
    await tester.pumpAndSettle();
    expect(find.text('cv.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'RelationsSection renders backlinks, attachments and Jalali timeline',
    (tester) async {
      _desktop(tester);
      final fake = FakeRelationsRepository();
      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(
            child: RelationsSection(entityType: 'project', entityId: 'p1'),
          ),
          fake,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Backlinks'), 300);
      await tester.pumpAndSettle();
      expect(find.textContaining('[[Migration]]'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Attachments'), 300);
      await tester.pumpAndSettle();
      expect(find.text('cv.pdf'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Activity'), 300);
      await tester.pumpAndSettle();
      // Livefix Jalali-everywhere: Persian month name, ASCII digits in en.
      expect(find.textContaining('2 دی 1405'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('RelatedPanel renders Persian copy in fa locale', (tester) async {
    _desktop(tester);
    final fake = FakeRelationsRepository();
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: RelatedPanel(entityType: 'project', entityId: 'p1'),
        ),
        fake,
        locale: const Locale('fa'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مرتبط‌ها'), findsOneWidget);
    expect(find.text('خروجی'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
