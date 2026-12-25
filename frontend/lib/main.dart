import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No intl date-symbol initialization: every date in the UI is
  // Jalali and formatted manually in core/utils/jalali.dart.
  runApp(buildApp());
}
