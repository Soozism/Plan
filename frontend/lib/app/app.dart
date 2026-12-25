import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../core/design_system/theme.dart';
import '../core/di/preferences.dart';
import '../features/auth/presentation/auth_controller.dart';
import 'localization/generated/app_localizations.dart';
import 'router/app_router.dart';

class PersonalOsApp extends ConsumerStatefulWidget {
  const PersonalOsApp({super.key});

  @override
  ConsumerState<PersonalOsApp> createState() => _PersonalOsAppState();
}

class _PersonalOsAppState extends ConsumerState<PersonalOsApp> {
  @override
  void initState() {
    super.initState();
    // Resolve the session before the router can show any authenticated screen.
    Future.microtask(
        () => ref.read(authControllerProvider.notifier).bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final prefs = ref.watch(prefsProvider).value ?? const PrefsState();
    final persian = prefs.isPersian;

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.build(brightness: Brightness.light, persian: persian),
      darkTheme: AppTheme.build(brightness: Brightness.dark, persian: persian),
      themeMode: prefs.themeMode,
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        // Locale already drives direction; keep text scaling bounded for layout safety.
        textDirection: persian ? TextDirection.rtl : TextDirection.ltr,
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.6,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Shows the app inside a ProviderScope. Tests override providers here.
Widget buildApp({List<Override> overrides = const []}) => ProviderScope(
      overrides: overrides,
      child: const PersonalOsApp(),
    );
