import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/design_system/components/buttons.dart';
import 'package:personal_os/core/design_system/components/fields.dart';
import 'package:personal_os/core/design_system/components/glass.dart';
import 'package:personal_os/core/design_system/components/surfaces.dart';
import 'package:personal_os/core/design_system/theme.dart';

void main() {
  testWidgets('glass preview', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pw = TextEditingController(text: 'secret123');
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(persian: true),
      home: Scaffold(
        body: AmbientBackground(
          child: Center(
            child: SizedBox(
              width: 420,
              child: GlassSurface(
                borderRadius: BorderRadius.circular(28),
                blur: Glass.blurDialog,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Personal OS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    AppTextField(label: 'Password', controller: pw, obscureText: true),
                    const SizedBox(height: 16),
                    AppButton(label: 'Sign in', expand: true, onPressed: () {}),
                    const SizedBox(height: 16),
                    const AppPanel(title: 'Today', child: Text('Glass panel over ambient backdrop')),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    // eye toggle exists and reveals
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);

  });
}
