import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../localization/generated/app_localizations.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../features/ai_assistant/presentation/ai_assistant_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/auth_pages.dart';
import '../../features/boards/presentation/board_pages.dart';
import '../../features/finance/presentation/finance_page.dart';
import '../../features/goals/presentation/goal_detail_page.dart';
import '../../features/goals/presentation/goals_page.dart';
import '../../features/habits/presentation/habits_page.dart';
import '../../features/insights/presentation/insights_page.dart';
import '../../features/notes/presentation/notes_page.dart';
import '../../features/phase3/presentation/phase3_pages.dart';
import '../../features/phase3/presentation/phase3_sections.dart';
import '../../features/phase4/presentation/phase4_pages.dart';
import '../../features/phase5/presentation/phase5_pages.dart';
import '../../features/phase6/presentation/phase6_pages.dart';
import '../../features/overview/presentation/overview_page.dart';
import '../../features/people/presentation/contact_detail_page.dart';
import '../../features/people/presentation/people_page.dart';
import '../../features/planner/presentation/calendar_page.dart';
import '../../features/planner/presentation/inbox_page.dart';
import '../../features/planner/presentation/my_day_page.dart';
import '../../features/planner/presentation/tasks_page.dart';
import '../../features/projects/presentation/project_detail_page.dart';
import '../../features/projects/presentation/projects_page.dart';
import '../../features/relations/presentation/areas_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/voice/presentation/voice_page.dart';
import 'shell.dart';

const _authRoutes = {
  '/login',
  '/register',
  '/forgot-password',
  '/reset-password',
};

/// Reachable in both auth states: an emailed verification link must be
/// consumable whether or not a session happens to be active. Treating
/// it as a protected route bounced signed-out users to /login before
/// the token was ever verified; treating it as an auth route would
/// bounce signed-in users to /overview the same way.
const _verifyRoute = '/verify-email';

/// Read-only shared board links are public: the share token is the
/// credential, so neither signed-out nor signed-in users bounce.
bool _isSharedRoute(String loc) => loc.startsWith('/shared/board/');

/// A `from` target is only honoured when it is an internal path that
/// is not itself an auth/splash route (which would loop). Returns the
/// target, unwrapping one nested auth-route `from` (e.g. a deep link
/// that passed through /login on its way to the splash screen).
String? _safeTarget(String? from) {
  if (from == null || from.isEmpty) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (!uri.path.startsWith('/') || uri.path.startsWith('//')) return null;
  if (uri.path == '/splash') return null;
  if (_authRoutes.contains(uri.path)) {
    return _safeTarget(uri.queryParameters['from']);
  }
  return from;
}

/// Pure redirect decision for [auth] at [uri]; extracted so the
/// reload/deep-link behaviour is unit-testable without a router.
///
/// The destination the user actually asked for (a refreshed
/// `/projects/:id`, an emailed `/reset-password?token=…`) is carried
/// through the splash screen and, when signed out, through /login, so
/// restoring a session lands back where the reload happened instead
/// of always dumping the user on /overview.
String? authRedirect(AuthState auth, Uri uri) {
  final loc = uri.path;
  final onAuthRoute = _authRoutes.contains(loc);
  final onSplash = loc == '/splash';
  final target = _safeTarget(uri.queryParameters['from']);

  switch (auth) {
    case AuthUnknown():
      if (onSplash) return null;
      return '/splash?from=${Uri.encodeComponent(uri.toString())}';
    case AuthUnauthenticated():
      if (onAuthRoute || loc == _verifyRoute || _isSharedRoute(loc)) {
        return null;
      }
      if (onSplash) {
        final from = uri.queryParameters['from'];
        final fromPath = from == null ? null : Uri.tryParse(from)?.path;
        if (from != null &&
            (fromPath == _verifyRoute || _authRoutes.contains(fromPath))) {
          return from;
        }
        return target == null
            ? '/login'
            : '/login?from=${Uri.encodeComponent(target)}';
      }
      if (loc == '/') return '/login';
      return '/login?from=${Uri.encodeComponent(uri.toString())}';
    case AuthAuthenticated():
      if (loc == _verifyRoute || _isSharedRoute(loc)) return null;
      if (onAuthRoute || onSplash || loc == '/') {
        return target ?? '/overview';
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ValueNotifier<AuthState>(ref.read(authControllerProvider));
  ref.listen<AuthState>(
    authControllerProvider,
    (_, next) => notifier.value = next,
  );
  ref.onDispose(notifier.dispose);

  return GoRouter(
    initialLocation: '/overview',
    refreshListenable: notifier,
    redirect: (context, state) =>
        authRedirect(ref.read(authControllerProvider), state.uri),
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const _SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) =>
            ResetPasswordPage(token: state.uri.queryParameters['token'] ?? ''),
      ),
      GoRoute(
        path: '/shared/board/:token',
        builder: (_, state) =>
            SharedBoardPage(token: state.pathParameters['token'] ?? ''),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, state) =>
            VerifyEmailPage(token: state.uri.queryParameters['token'] ?? ''),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/overview', builder: (_, __) => const OverviewPage()),
          GoRoute(
            path: '/planner/my-day',
            builder: (_, __) => const MyDayPage(),
          ),
          GoRoute(
            path: '/planner/calendar',
            builder: (_, __) => const CalendarPage(),
          ),
          GoRoute(
            path: '/planner/tasks',
            builder: (_, __) => const TasksPage(),
          ),
          GoRoute(
            path: '/planner/inbox',
            builder: (_, __) => const InboxPage(),
          ),
          GoRoute(
            path: '/planner/week',
            builder: (_, __) => const WeekBoardPage(),
          ),
          GoRoute(
            path: '/planner/gantt',
            builder: (_, __) => const GanttPage(),
          ),
          GoRoute(
            path: '/planner/hourly',
            builder: (_, __) => const HourlyCalendarPage(),
          ),
          GoRoute(
            path: '/planner/daily',
            builder: (_, __) => const DailyPagePage(),
          ),
          GoRoute(
            path: '/planner/ritual',
            builder: (_, __) => const RitualPage(),
          ),
          GoRoute(
            path: '/planner/schedule',
            builder: (_, __) => const ScheduleProposalPage(),
          ),
          GoRoute(
            path: '/planner/workload',
            builder: (_, __) => const WorkloadPage(),
          ),
          GoRoute(
            path: '/planner/recurring',
            builder: (_, __) => const RecurringTasksPage(),
          ),
          GoRoute(
            path: '/capture',
            builder: (_, __) => const CaptureInboxPage(),
          ),
          GoRoute(
            path: '/weekly-review',
            builder: (_, __) => const WeeklyReviewPage(),
          ),
          GoRoute(path: '/projects', builder: (_, __) => const ProjectsPage()),
          GoRoute(
            path: '/projects/:id',
            builder: (_, state) =>
                ProjectDetailPage(projectId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/people', builder: (_, __) => const PeoplePage()),
          GoRoute(
            path: '/people/groups',
            builder: (_, __) => const PeopleGroupsPage(),
          ),
          GoRoute(
            path: '/people/:id',
            builder: (_, state) =>
                ContactDetailPage(contactId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/goals', builder: (_, __) => const GoalsPage()),
          GoRoute(
            path: '/goals/tree',
            builder: (_, __) => const GoalTreePage(),
          ),
          GoRoute(
            path: '/goals/:id',
            builder: (_, state) =>
                GoalDetailPage(goalId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/habits', builder: (_, __) => const HabitsPage()),
          GoRoute(path: '/areas', builder: (_, __) => const AreasPage()),
          GoRoute(
            path: '/areas/:id',
            builder: (_, state) =>
                AreaDetailPage(areaId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(path: '/notes', builder: (_, __) => const NotesPage()),
          GoRoute(
            path: '/notes/:id',
            builder: (_, state) =>
                NotesPage(initialNoteId: state.pathParameters['id']),
          ),
          GoRoute(path: '/finance', builder: (_, __) => const FinancePage()),
          GoRoute(
            path: '/finance/envelopes',
            builder: (_, __) => const EnvelopesPage(),
          ),
          GoRoute(path: '/ai', builder: (_, __) => const AiAssistantPage()),
          GoRoute(
            path: '/ai/day-plan',
            builder: (_, __) => const DayPlanPage(),
          ),
          GoRoute(
            path: '/ai/weekly-review',
            builder: (_, __) => const WeeklyNarrativePage(),
          ),
          GoRoute(
            path: '/ai/approvals',
            builder: (_, __) => const ApprovalsPage(),
          ),
          GoRoute(path: '/export', builder: (_, __) => const ExportPage()),
          GoRoute(path: '/voice', builder: (_, __) => const VoicePage()),
          GoRoute(path: '/insights', builder: (_, __) => const InsightsPage()),
          GoRoute(path: '/canvas', builder: (_, __) => const BoardsListPage()),
          GoRoute(
            path: '/canvas/:id',
            builder: (_, state) =>
                CanvasBoardPage(boardId: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(
            path: '/planner/estimate-bias',
            builder: (_, __) => const EstimateBiasPage(),
          ),
          GoRoute(
            path: '/finance/flow',
            builder: (_, __) => const FinanceFlowPage(),
          ),
          GoRoute(
            path: '/automation',
            builder: (_, __) => const AutomationRulesPage(),
          ),
          GoRoute(
            path: '/notifications',
            builder: (_, __) => const NotificationCenterPage(),
          ),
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
            Text(AppLocalizations.of(context).pageNotFound,
                style: context.type.pageTitle),
            const SizedBox(height: Space.sm),
            Text(state.uri.toString(), style: context.type.bodySecondary),
            const SizedBox(height: Space.lg),
            TextButton(
              onPressed: () => context.go('/overview'),
              child: Text(AppLocalizations.of(context).backToOverview),
            ),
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
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.circle_outlined,
                color: Colors.white,
                size: 22,
              ),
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
