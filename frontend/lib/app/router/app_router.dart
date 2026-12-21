import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../features/ai_assistant/presentation/ai_assistant_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/auth_pages.dart';
import '../../features/finance/presentation/finance_page.dart';
import '../../features/goals/presentation/goal_detail_page.dart';
import '../../features/goals/presentation/goals_page.dart';
import '../../features/habits/presentation/habits_page.dart';
import '../../features/insights/presentation/insights_page.dart';
import '../../features/notes/presentation/notes_page.dart';
import '../../features/overview/presentation/overview_page.dart';
import '../../features/people/presentation/contact_detail_page.dart';
import '../../features/people/presentation/people_page.dart';
import '../../features/planner/presentation/calendar_page.dart';
import '../../features/planner/presentation/inbox_page.dart';
import '../../features/planner/presentation/my_day_page.dart';
import '../../features/planner/presentation/tasks_page.dart';
import '../../features/projects/presentation/project_detail_page.dart';
import '../../features/projects/presentation/projects_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/voice/presentation/voice_page.dart';
import 'shell.dart';

const _authRoutes = {'/login', '/register', '/forgot-password', '/reset-password'};

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ValueNotifier<AuthState>(ref.read(authControllerProvider));
  ref.listen<AuthState>(authControllerProvider, (_, next) => notifier.value = next);
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: '/overview',
    refreshListenable: notifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;
      final onAuthRoute = _authRoutes.contains(loc);
      final onSplash = loc == '/splash';

      if (auth is AuthUnknown) return onSplash ? null : '/splash';
      if (auth is AuthUnauthenticated) {
        if (onAuthRoute) return null;
        return '/login';
      }
      // Authenticated
      if (onAuthRoute || onSplash || loc == '/') return '/overview';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const _SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordPage()),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => ResetPasswordPage(token: state.uri.queryParameters['token'] ?? ''),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, state) => VerifyEmailPage(token: state.uri.queryParameters['token'] ?? ''),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/overview', builder: (_, __) => const OverviewPage()),
          GoRoute(path: '/planner/my-day', builder: (_, __) => const MyDayPage()),
          GoRoute(path: '/planner/calendar', builder: (_, __) => const CalendarPage()),
          GoRoute(path: '/planner/tasks', builder: (_, __) => const TasksPage()),
          GoRoute(path: '/planner/inbox', builder: (_, __) => const InboxPage()),
          GoRoute(path: '/projects', builder: (_, __) => const ProjectsPage()),
          GoRoute(
            path: '/projects/:id',
            builder: (_, state) => ProjectDetailPage(projectId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/people', builder: (_, __) => const PeoplePage()),
          GoRoute(
            path: '/people/:id',
            builder: (_, state) => ContactDetailPage(contactId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/goals', builder: (_, __) => const GoalsPage()),
          GoRoute(
            path: '/goals/:id',
            builder: (_, state) => GoalDetailPage(goalId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/habits', builder: (_, __) => const HabitsPage()),
          GoRoute(path: '/notes', builder: (_, __) => const NotesPage()),
          GoRoute(path: '/finance', builder: (_, __) => const FinancePage()),
          GoRoute(path: '/ai', builder: (_, __) => const AiAssistantPage()),
          GoRoute(path: '/voice', builder: (_, __) => const VoicePage()),
          GoRoute(path: '/insights', builder: (_, __) => const InsightsPage()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: context.colors.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Page not found', style: context.type.pageTitle),
            const SizedBox(height: Space.sm),
            Text(state.uri.toString(), style: context.type.bodySecondary),
            const SizedBox(height: Space.lg),
            TextButton(onPressed: () => context.go('/overview'), child: const Text('Back to overview')),
          ],
        ),
      ),
    ),
  );
});

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(11)),
              child: const Icon(Icons.circle_outlined, color: Colors.white, size: 22),
            ),
            const SizedBox(height: Space.lg),
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
            ),
          ],
        ),
      ),
    );
  }
}
