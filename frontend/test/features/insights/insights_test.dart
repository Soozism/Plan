import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/errors/app_error.dart';
import 'package:personal_os/features/ai_assistant/presentation/ai_assistant_page.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/finance/presentation/finance_controller.dart';
import 'package:personal_os/features/goals/domain/goal.dart';
import 'package:personal_os/features/habits/domain/habit.dart';
import 'package:personal_os/features/insights/presentation/insights_page.dart';
import 'package:personal_os/features/notes/presentation/notes_page.dart';
import 'package:personal_os/features/voice/presentation/voice_page.dart';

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

Widget _app(Widget home) => ProviderScope(child: _materialApp(home));

Widget _insightsApp({bool failPlanner = false}) => ProviderScope(
      overrides: [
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
            HabitStreak(habitId: 'h1', habitTitle: 'Read', currentStreak: 3, longestStreak: 9),
          ],
        ),
        insightsGoalProgressProvider.overrideWith(
          (ref) async => const [
            InsightsGoalProgress(
              goal: Goal(id: 'g1', title: 'Ship', status: GoalStatus.inProgress),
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
  testWidgets('Notes, AI and Voice render the backend-dependency state at 390px', (tester) async {
    _setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    final pages = <(Widget, String, String)>[
      (const NotesPage(), l10n.navNotes, 'BR-05'),
      (const AiAssistantPage(), l10n.navAi, 'BR-08'),
      (const VoicePage(), l10n.navVoice, 'BR-09'),
    ];

    for (final page in pages) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_app(page.$1));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(page.$2), findsOneWidget);
      expect(find.text(l10n.errorBackendUnavailable), findsOneWidget);
      expect(find.text(l10n.backendModuleCapabilitiesTitle), findsOneWidget);
      await tester.scrollUntilVisible(find.text(page.$3), 200);
      expect(find.text(page.$3), findsOneWidget);
    }
  });

  testWidgets('Insights renders backend report values at 390px without overflow', (tester) async {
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
  });

  testWidgets('Insights shows a section error and retry when a backend call fails', (tester) async {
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
