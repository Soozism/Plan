import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/components/async_region.dart';
import 'package:personal_os/core/design_system/components/buttons.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/errors/app_error.dart';

Widget _app(Widget home, {Locale locale = const Locale('en')}) => ProviderScope(
      child: MaterialApp(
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
      ),
    );

void main() {
  testWidgets('AppButton fires onPressed and blocks when loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(Center(
      child: AppButton(label: 'Save', onPressed: () => taps++),
    )));
    await tester.tap(find.text('Save'));
    expect(taps, 1);

    await tester.pumpWidget(_app(Center(
      child: AppButton(label: 'Save', loading: true, onPressed: () => taps++),
    )));
    await tester.tap(find.text('Save'), warnIfMissed: false);
    expect(taps, 1);
  });

  testWidgets('AsyncRegion renders data, empty and localized error states', (tester) async {
    await tester.pumpWidget(_app(const AsyncRegion<int>(
      value: AsyncData(3),
      builder: _asText,
    )));
    expect(find.text('3'), findsOneWidget);

    await tester.pumpWidget(_app(const AsyncRegion<int>(
      value: AsyncData(0),
      isEmpty: _isZero,
      empty: Text('nothing'),
      builder: _asText,
    )));
    expect(find.text('nothing'), findsOneWidget);

    await tester.pumpWidget(_app(const AsyncRegion<int>(
      value: AsyncError<int>(TimeoutError(), StackTrace.empty),
      builder: _asText,
    )));
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text('Error code: TIMEOUT'), findsOneWidget);
  });

  testWidgets('Persian locale renders RTL copy from ARB', (tester) async {
    await tester.pumpWidget(_app(
      Center(child: Builder(builder: (context) => Text(AppLocalizations.of(context).loginTitle))),
      locale: const Locale('fa'),
    ));
    expect(find.text('خوش آمدید'), findsOneWidget);
  });
}

bool _isZero(int v) => v == 0;

Widget _asText(int v) => Text('$v');
