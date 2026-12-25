// Smoke test: the design-system brand mark renders standalone.
// (Replaces the stale flutter-create counter template, which
// referenced a MyApp class that never existed in this project.)
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/design_system/components/motif.dart';
import 'package:personal_os/core/design_system/theme.dart';

void main() {
  testWidgets('BrandMark renders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: Scaffold(body: Center(child: BrandMark()))),
    );
    expect(find.byType(BrandMark), findsOneWidget);
  });
}
