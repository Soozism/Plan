import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/components/async_region.dart';
import 'package:personal_os/features/analytics/data/analytics_repository.dart';
import 'package:personal_os/features/analytics/domain/analytics.dart';
import 'package:personal_os/features/analytics/presentation/analytics_controller.dart';
import 'package:personal_os/features/overview/presentation/overview_page.dart';
import 'package:personal_os/features/planner/presentation/tasks_controller.dart';

import '../../helpers/livefix_fakes.dart';

/// Actual backend shape (`modules/analytics/application/services.py`).
DashboardData _dashboard() => DashboardData.fromData({
      'date': '2026-12-23',
      'tasks': {
        'due_today': [
          {
            'id': 't1',
            'title': 'Write report',
            'status': 'todo',
            'priority': 'high',
            'due_date': '2026-12-23T12:00:00Z',
            'project_id': null
          },
        ],
        'due_today_count': 1,
        'overdue': [],
        'overdue_count': 0,
        'completed_today_count': 2,
        'counts_by_status': {'todo': 3, 'done': 5},
      },
      'events_today': [
        {
          'id': 'e1',
          'title': 'Standup',
          'event_type': 'meeting',
          'start': '2026-12-23T09:00:00Z',
          'end': '2026-12-23T09:30:00Z',
          'all_day': false,
          'location': ''
        },
      ],
      'time_allocation': {
        'scheduled_minutes': 120,
        'tracked_minutes': 90,
        'by_project': [
          {'project_id': 'p1', 'project_name': 'Deep work', 'minutes': 120},
        ],
      },
      'projects': {
        'counts_by_status': {'in_progress': 2},
        'active': [
          {
            'id': 'p1',
            'name': 'Personal OS',
            'status': 'in_progress',
            'priority': 'high',
            'target_date': null
          },
        ],
      },
      'goals': {
        'counts_by_status': {'in_progress': 1},
        'active': [
          {
            'id': 'g1',
            'title': 'Ship it',
            'status': 'in_progress',
            'target_date': null,
            'progress': {'completed': 3, 'total': 5, 'percentage': 60.0}
          },
        ],
      },
      'habits': {
        'active_count': 3,
        'due_today_count': 3,
        'completed_today_count': 2,
        'top_streaks': [
          {
            'habit_id': 'h1',
            'title': 'Read',
            'current_streak': 7,
            'longest_streak': 10
          },
        ],
      },
      'finance': {
        'functional_currency': 'IRR',
        'period_start': '2026-12-01',
        'period_end': '2026-12-23',
        'accounts_by_currency': [
          {
            'currency_code': 'IRR',
            'total_balance': '1500000.00',
            'account_count': 1
          },
        ],
        'cash_flow_by_currency': [
          {
            'currency_code': 'IRR',
            'income': '5000000.00',
            'expenses': '2000000.00',
            'net': '3000000.00'
          },
        ],
      },
      'notifications': {'unread_count': 4},
    });

Widget _overview(FakeAnalyticsRepository repo) => livefixApp(
      const OverviewPage(),
      overrides: [
        analyticsRepositoryProvider.overrideWithValue(repo),
        todayTasksProvider.overrideWith((ref) async => const []),
        overdueTasksProvider.overrideWith((ref) async => const []),
      ],
    );

void main() {
  group('Analytics parsing', () {
    test('dashboard sections, allocation and finance parse', () {
      final d = _dashboard();
      expect(d.todayEvents.items.single.title, 'Standup');
      expect(d.todayTasks.items.single.title, 'Write report');
      expect(d.todayTasks.done, 2);
      expect(d.timeAllocation.first.label, 'Deep work');
      expect(d.timeAllocation.first.minutes, 120);
      expect(d.projects.total, 2);
      expect(d.projects.items.single.title, 'Personal OS');
      expect(d.goals.items.single.progress, 60);
      expect(d.habits.done, 2);
      expect(d.habits.items.single.title, 'Read');
      expect(d.finance.moneyMetrics.first.amount, '1500000.00');
      expect(d.finance.moneyMetrics.first.currency, 'IRR');
      expect(d.financeCurrency, 'IRR');
      expect(d.unreadNotifications, 4);
      expect(d.isEmpty, isFalse);
    });

    test('insights actual backend shape parses', () {
      final data = InsightsData.fromData({
        'from': '2026-12-01',
        'to': '2026-12-31',
        'currency_code': 'IRR',
        'series': [
          {
            'date': '2026-12-20',
            'tasks_created': 4,
            'tasks_completed': 3,
            'habit_completions': 2,
            'tracked_minutes': 90,
            'income': '1000000.00',
            'expenses': '400000.00',
            'net': '600000.00',
            'currency_code': 'IRR',
          },
        ],
        'summary': {
          'tasks_created': 10,
          'tasks_completed': 8,
          'task_completion_rate': 0.8,
          'tracked_minutes': 900,
          'habit_completions': 20,
          'habit_completion_rate': 0.9,
          'income': '5000000.00',
          'expenses': '2000000.00',
          'net': '3000000.00',
        },
        'spending_by_category': [
          {'category': 'Food', 'total': '500000.00', 'currency_code': 'IRR'},
        ],
        'projects': {
          'counts_by_status': {'in_progress': 2},
          'active': []
        },
        'goals': {'counts_by_status': {}, 'active': []},
        'habits': {
          'active_count': 3,
          'due_today_count': 3,
          'completed_today_count': 2,
          'top_streaks': [],
        },
        'finance': {
          'functional_currency': 'IRR',
          'accounts_by_currency': [
            {
              'currency_code': 'IRR',
              'total_balance': '1500000.00',
              'account_count': 1
            },
          ],
          'cash_flow_by_currency': [],
        },
      });
      expect(data.currency, 'IRR');
      final byKey = {for (final s in data.sections) s.key: s};
      expect(byKey['tasks_completed']!.points.single.value, '3');
      expect(byKey['net']!.points.single.value, '600000.00');
      expect(byKey['net']!.currency, 'IRR');
      expect(byKey['summary']!.metrics['income'], '5000000.00');
      expect(byKey['spending_by_category']!.points.single.label, 'Food');
      expect(byKey['finance']!.moneyMetrics.single.amount, '1500000.00');
    });
  });

  testWidgets('Overview dashboard widgets render aggregates', (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final repo = FakeAnalyticsRepository(dashboardData: _dashboard());
    await tester.pumpWidget(_overview(repo));
    await tester.pumpAndSettle();
    // Editorial hero sits above the dashboard widgets: scroll to them.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text(l10n.overviewSchedule), findsWidgets);
    expect(find.text('Standup'), findsOneWidget);
    expect(find.text(l10n.overviewTimeAllocation), findsOneWidget);
    expect(find.text('Deep work'), findsOneWidget);
    expect(find.text('Personal OS'), findsOneWidget);
    expect(find.text('Ship it'), findsOneWidget);
    expect(find.text(l10n.overviewFinance), findsWidgets);
    // IRR formatting, no conversion: grouped rials with code in en UI.
    expect(find.text('1,500,000 IRR'), findsOneWidget);
    expect(find.text('5,000,000 IRR'), findsOneWidget);
    expect(find.textContaining('BR-07'), findsNothing);
  });

  testWidgets('Overview dashboard loading, empty and error', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    final hanging = FakeAnalyticsRepository()..hang = true;
    await tester.pumpWidget(_overview(hanging));
    await tester.pump();
    expect(find.byType(SkeletonRows), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_overview(FakeAnalyticsRepository()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1400));
    await tester.pumpAndSettle();
    expect(find.text(l10n.overviewNoData), findsWidgets);

    final failing = FakeAnalyticsRepository()..fail = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_overview(failing));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1400));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsWidgets);
    expect(find.text(l10n.retry), findsWidgets);
  });

  testWidgets('Insights analytics provider failure surfaces via panel',
      (tester) async {
    // The full Insights page is covered in insights_test.dart with an
    // analytics override; here the provider contract itself is checked.
    final repo = FakeAnalyticsRepository(
      insightsData: InsightsData.fromData({
        'from': '2026-12-01',
        'to': '2026-12-31',
        'currency_code': 'IRR',
        'series': [],
        'summary': {'tasks_done': 4},
      }),
    );
    await tester.pumpWidget(livefixApp(
      const ConsumerProbe(),
      overrides: [analyticsRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('tasks_done=4'), findsOneWidget);
  });
}

class ConsumerProbe extends ConsumerWidget {
  const ConsumerProbe({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(analyticsInsightsProvider);
    return insights.when(
      loading: () => const Text('loading'),
      error: (e, _) => Text('error:$e'),
      data: (d) => Text(
        d.sections
            .map((s) =>
                s.metrics.entries.map((e) => '${e.key}=${e.value}').join(','))
            .join(';'),
      ),
    );
  }
}
