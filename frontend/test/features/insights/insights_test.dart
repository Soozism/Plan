import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/errors/app_error.dart';
import 'package:personal_os/features/analytics/domain/analytics.dart';
import 'package:personal_os/features/analytics/presentation/analytics_controller.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/finance/presentation/finance_controller.dart';
import 'package:personal_os/features/goals/domain/goal.dart';
import 'package:personal_os/features/habits/domain/habit.dart';
import 'package:personal_os/features/insights/presentation/insights_page.dart';

Widget _materialApp(Widget home) => MaterialApp(
      theme: AppTheme.build(brightness: Brightness.light, persian: false),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: home),
    );

Widget _insightsApp({bool failPlanner = false}) => ProviderScope(
      overrides: [
        analyticsInsightsProvider.overrideWith(
          (ref) async => InsightsData.fromData({
            'from': '2026-12-01',
            'to': '2026-12-31',
            'currency_code': 'IRR',
            'series': [
              {
                'date': '2026-12-20',
                'tasks_created': 2,
                'tasks_completed': 9,
                'habit_completions': 1,
                'tracked_minutes': 60,
                'income': '2000000.00',
                'expenses': '0.00',
                'net': '2000000.00',
                'currency_code': 'IRR',
              },
            ],
            'summary': {'tasks_completed': 9, 'income': '2000000.00'},
            'spending_by_category': [],
            'projects': {'counts_by_status': {}, 'active': []},
            'goals': {'counts_by_status': {}, 'active': []},
            'habits': {
              'active_count': 0,
              'due_today_count': 0,
              'completed_today_count': 0,
              'top_streaks': [],
            },
            'finance': {
              'functional_currency': 'IRR',
              'accounts_by_currency': [],
              'cash_flow_by_currency': [],
            },
          }),
        ),
        insightsPlannerSummaryProvider.overrideWith(
          (ref) async => failPlanner
              ? throw TimeoutError()
              : const InsightsPlannerSummary(total: 12, done: 5, overdue: 2),
        ),
        financeNetWorthProvider.overrideWith(
          (ref) async => const NetWorthReport(
            totalAssets: '1000',
            totalLiabilities: '250',
            netWorth: '750',
            functionalCurrency: 'EUR',
          ),
        ),
        financeCashFlowProvider.overrideWith(
          (ref) async => const CashFlowReport(
            points: [
              CashFlowPoint(
                period: '2026-12',
                income: '500',
                expenses: '200',
                net: '300',
                currencyCode: 'EUR',
              ),
            ],
            totalIncome: '500',
            totalExpenses: '200',
            netCashFlow: '300',
            currencyCode: 'EUR',
          ),
        ),
        financeSpendingProvider.overrideWith(
          (ref) async => const SpendingByCategoryReport(
            items: [
              SpendingByCategoryItem(
                categoryId: 'c1',
                categoryName: 'Food',
                amount: '120',
                currencyCode: 'EUR',
                percentage: '60',
              ),
            ],
            total: '200',
            currencyCode: 'EUR',
          ),
        ),
        insightsHabitStreaksProvider.overrideWith(
          (ref) async => const [
            HabitStreak(
                habitId: 'h1',
                habitTitle: 'Read',
                currentStreak: 3,
                longestStreak: 9),
          ],
        ),
        insightsGoalProgressProvider.overrideWith(
          (ref) async => const [
            InsightsGoalProgress(
              goal:
                  Goal(id: 'g1', title: 'Ship', status: GoalStatus.inProgress),
              progress: GoalProgress(completed: 2, total: 4, percentage: 50),
            ),
          ],
        ),
      ],
      child: _materialApp(const InsightsPage()),
    );

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
      'Insights renders backend report values at 390px without overflow',
      (tester) async {
    _setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.pumpWidget(_insightsApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.insightsPlannerTitle), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('750'), findsOneWidget);
    expect(find.text('EUR'), findsWidgets);
    expect(find.text('2026-12'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text(l10n.habitsStreakBadge(3)), findsOneWidget);
    expect(find.text('Ship'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text(l10n.insightsAnalyticsTitle), findsOneWidget);
    expect(find.text('2,000,000 IRR'), findsWidgets);
  });

  testWidgets(
      'Insights shows a section error and retry when a backend call fails',
      (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.pumpWidget(_insightsApp(failPlanner: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
    // The other sections still render real provider data.
    expect(find.text('750'), findsOneWidget);
  });
}
