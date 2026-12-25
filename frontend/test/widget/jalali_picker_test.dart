import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/components/app_date_picker.dart';
import 'package:personal_os/core/design_system/components/buttons.dart';
import 'package:personal_os/core/design_system/components/fields.dart';
import 'package:personal_os/core/design_system/theme.dart';

Widget _app(Widget home, {Locale locale = const Locale('fa')}) => MaterialApp(
      theme: AppTheme.build(brightness: Brightness.light, persian: locale.languageCode == 'fa'),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: home),
    );

void main() {
  testWidgets('fa date picker shows Jalali month and returns Gregorian date', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(_app(Center(
      child: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            picked = await showAppDatePicker(
              context: context,
              initialDate: DateTime(2026, 12, 23), // 2 Dey 1405
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
          },
          child: const Text('pick'),
        ),
      ),
    )));
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();

    // Jalali month title with Persian digits, Saturday-first header.
    expect(find.text('دی ۱۴۰۵'), findsOneWidget);
    expect(find.text('ش'), findsOneWidget);

    // Pick 10 Dey 1405 = 2026-12-31, then confirm (last button is OK).
    await tester.tap(find.text('۱۰'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppButton).last);
    await tester.pumpAndSettle();
    expect(picked, DateTime(2026, 12, 31));
  });

  testWidgets('en date picker is Jalali too: Persian names, ASCII digits', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(_app(
      Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              picked = await showAppDatePicker(
                context: context,
                initialDate: DateTime(2026, 12, 23), // 2 Dey 1405
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
            },
            child: const Text('pick'),
          ),
        ),
      ),
      locale: const Locale('en'),
    ));
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();

    // Jalali month title with ASCII digits, Saturday-first header;
    // no Gregorian month name anywhere.
    expect(find.text('دی 1405'), findsOneWidget);
    expect(find.text('December 2026'), findsNothing);
    expect(find.text('ش'), findsOneWidget);

    // Pick 10 Dey 1405 = 2026-12-31, then confirm (last button is OK).
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppButton).last);
    await tester.pumpAndSettle();
    expect(picked, DateTime(2026, 12, 31));
  });

  testWidgets('currency field defaults to IRR and shows ریال in fa', (tester) async {
    String? chosen;
    await tester.pumpWidget(_app(Center(
      child: AppCurrencyField(
        label: 'Currency',
        value: 'IRR',
        onChanged: (code) => chosen = code,
      ),
    )));
    expect(find.text('IRR · ریال'), findsOneWidget);

    await tester.tap(find.byType(AppCurrencyField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD').last);
    await tester.pumpAndSettle();
    expect(chosen, 'USD');
  });
}
