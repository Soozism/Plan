import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/features/goals/domain/goal.dart';
import 'package:personal_os/features/goals/presentation/goals_forms.dart';

Widget _app(Widget home) => ProviderScope(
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
        home: Scaffold(body: SingleChildScrollView(child: home)),
      ),
    );

Future<void> _pump(WidgetTester tester, Widget home) async {
  // Tall surface so the whole form (incl. Save) is on screen without scrolling.
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(home));
}

void main() {
  testWidgets('KeyResultForm without existing is create mode with type dropdown', (tester) async {
    await _pump(tester, const KeyResultForm(goalId: 'g-1'));

    expect(find.text('Add key result'), findsOneWidget);
    final dropdown = tester.widget<DropdownButtonFormField<KeyResultType>>(
      find.byType(DropdownButtonFormField<KeyResultType>),
    );
    expect(dropdown.initialValue, KeyResultType.number);

    // Empty title/target must not reach the repository.
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Title is required'), findsOneWidget);
    expect(find.text('Enter a number'), findsOneWidget);
  });

  testWidgets('KeyResultForm with existing is edit mode without type dropdown', (tester) async {
    await _pump(
      tester,
      const KeyResultForm(
        goalId: 'g-1',
        existing: KeyResult(id: 'kr-1', goalId: 'g-1', title: 'Signups', targetValue: 500),
      ),
    );

    expect(find.text('Edit key result'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<KeyResultType>), findsNothing);
  });

  testWidgets('MilestoneForm without existing is create mode', (tester) async {
    await _pump(tester, const MilestoneForm(goalId: 'g-1'));

    expect(find.text('Add milestone'), findsOneWidget);
    expect(find.text('No date'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Title is required'), findsOneWidget);
  });

  testWidgets('MilestoneForm with existing is edit mode', (tester) async {
    await _pump(
      tester,
      const MilestoneForm(
        goalId: 'g-1',
        existing: GoalMilestone(id: 'm-1', goalId: 'g-1', title: 'Beta'),
      ),
    );

    expect(find.text('Edit milestone'), findsOneWidget);
  });

  test('create labels exist in both locales', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final fa = await AppLocalizations.delegate.load(const Locale('fa'));

    expect(en.goalsKeyResultAdd, 'Add key result');
    expect(en.goalsKeyResultCreated, 'Key result created');
    expect(en.goalsMilestoneAdd, 'Add milestone');
    expect(en.goalsMilestoneCreated, 'Milestone created');
    expect(fa.goalsKeyResultAdd, 'افزودن نتیجه کلیدی');
    expect(fa.goalsKeyResultCreated, 'نتیجه کلیدی ساخته شد');
    expect(fa.goalsMilestoneAdd, 'افزودن نقطه عطف');
    expect(fa.goalsMilestoneCreated, 'نقطه عطف ساخته شد');
  });
}
