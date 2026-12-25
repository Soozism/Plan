import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_os/app/router/orbit_dock.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DockConfig', () {
    test('orb and all can never be hidden', () {
      const config = DockConfig(hidden: {'orb', 'all', 'habits'});
      final ids = config.visible.map((i) => i.id).toList();
      expect(ids, containsAll(['orb', 'all']));
      expect(ids, isNot(contains('habits')));
    });

    test('custom order is honoured, unknown ids dropped', () {
      const config = DockConfig(order: ['money', 'bogus', 'today']);
      final ids = config.visible.map((i) => i.id).toList();
      expect(ids.first, 'money');
      expect(ids[1], 'today');
      expect(ids, isNot(contains('bogus')));
      expect(ids.length, dockItemDefs.length);
    });

    test('json round trip', () {
      const config = DockConfig(
        order: ['money', 'today'],
        hidden: {'habits'},
        side: 'end',
        compactSize: true,
        showLabels: false,
      );
      final back = DockConfig.fromJson(config.toJson());
      expect(back.order, config.order);
      expect(back.hidden, config.hidden);
      expect(back.side, 'end');
      expect(back.compactSize, isTrue);
      expect(back.showLabels, isFalse);
    });
  });

  testWidgets('mobile tap opens semicircle, tap option closes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var composed = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: OrbitDock(
                location: '/overview',
                vertical: false,
                onComposer: ([kind]) => composed = true,
                onAll: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Money'), findsOneWidget);
    await tester.tap(find.text('Money'));
    await tester.pumpAndSettle();
    // Semicircle options appear.
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    expect(composed, isTrue);
    expect(find.text('Income'), findsNothing);
  });

  testWidgets('customize panel toggles visibility and persists',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showDockCustomize(context),
                    child: const Text('open'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Customize dock'), findsOneWidget);
    // Hide Habits (its switch is the one in the Habits row).
    final habitsRow = find.ancestor(
      of: find.text('Habits'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
        find.descendant(of: habitsRow, matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    final config = capturedRef.read(dockConfigProvider).value!;
    expect(config.hidden, contains('habits'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('personal_os.dock_config'), contains('habits'));
  });
  group('dockArcGeometry', () {
    test('desktop fan rows keep pitch above pill height', () {
      for (var count = 2; count <= 8; count++) {
        final g = dockArcGeometry(count, vertical: true);
        expect(g.pitch, greaterThanOrEqualTo(52), reason: 'count=$count');
      }
    });

    test('mobile round buttons never touch on the semicircle', () {
      for (var count = 2; count <= 8; count++) {
        final g = dockArcGeometry(count, vertical: false);
        final step = g.spanDeg / (count - 1) * math.pi / 180;
        final chord = 2 * g.radius * math.sin(step / 2);
        expect(chord, greaterThanOrEqualTo(56),
            reason: 'count=$count chord=$chord');
        // Fits a 390px phone: extent + button radius within half width.
        final extent = g.radius * math.sin(g.spanDeg / 2 * math.pi / 180);
        expect(extent + 29, lessThanOrEqualTo(195),
            reason: 'count=$count extent=$extent');
      }
    });

    test('two items stay compact, eight spread widest', () {
      expect(dockArcGeometry(2, vertical: true).spanDeg, lessThan(60));
      expect(dockArcGeometry(8, vertical: true).spanDeg,
          greaterThan(dockArcGeometry(5, vertical: true).spanDeg));
    });
  });
}

