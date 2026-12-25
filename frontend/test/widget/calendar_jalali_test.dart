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
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/core/utils/jalali.dart';
import 'package:personal_os/features/planner/data/planner_repository.dart';
import 'package:personal_os/features/planner/domain/calendar_event.dart';
import 'package:personal_os/features/planner/domain/time_block.dart';
import 'package:personal_os/features/planner/presentation/calendar_page.dart';
import 'package:personal_os/features/planner/presentation/tasks_controller.dart';

class _EmptyPlannerRepository extends PlannerRepository {
  _EmptyPlannerRepository() : super(testApiClient(Dio(), MemoryTokenStore()));

  @override
  Future<ApiResult<List<CalendarEvent>>> listCalendarEvents({
    required DateTime start,
    required DateTime end,
    String? areaId,
    CancelToken? cancelToken,
  }) async =>
      const ApiSuccess([]);

  @override
  Future<ApiResult<List<TimeBlock>>> listTimeBlocks(
          {CancelToken? cancelToken}) async =>
      const ApiSuccess([]);
}

void main() {
  // The planner is Jalali in the English UI too: Saturday-first week,
  // Persian month/weekday names, ASCII digits.
  testWidgets('calendar week and month views are Jalali in en locale',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        plannerRepositoryProvider.overrideWithValue(_EmptyPlannerRepository())
      ],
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
        home: const Scaffold(
          body: Padding(padding: EdgeInsets.all(24), child: CalendarPage()),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = startOfAppWeek(today, 'en');
    expect(weekStart.weekday, DateTime.saturday);
    final weekLabel =
        '${formatAppMonthDay(weekStart, 'en')} – ${formatAppDate(weekStart.add(const Duration(days: 6)), 'en')}';
    expect(find.text(weekLabel), findsOneWidget);
    // Day headers carry Persian weekday names even in en.
    expect(find.text(formatAppDayHeader(weekStart, 'en', compact: true)),
        findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(formatAppMonthYear(today, 'en')), findsOneWidget);
    // Saturday-first Persian weekday header row.
    for (final label in jalaliWeekdayShortFa) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // First cell of the Jalali month shows day 1 (ASCII digit in en).
    expect(find.text('1'), findsWidgets);
  });
}
