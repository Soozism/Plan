/// Build-time configuration. Override with:
///   --dart-define=API_BASE_URL=https://api.example.com
abstract final class Env {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// When true, features whose backend module is still a stub show the
  /// "not available yet" state without issuing a request. Default true.
  static const bool gateUnavailableModules = bool.fromEnvironment(
    'GATE_UNAVAILABLE_MODULES',
    defaultValue: true,
  );

  static String get apiRoot => '$apiBaseUrl/api/v1';
  static String get healthUrl => '$apiBaseUrl/api/health/';
}

/// Single source of truth for every backend path. Mirrors
/// docs/frontend/API_INTEGRATION.md. `financeRoot`, `goalsRoot`, `habitsRoot`
/// currently include the backend's double prefix (KI-020 / BR-01); fixing the
/// backend is a one-line change here per module.
abstract final class ApiPaths {
  // Auth & identity
  static const String login = '/identity/auth/login/';
  static const String register = '/identity/auth/register/';
  static const String refresh = '/identity/auth/token/refresh/';
  static const String verifyEmail = '/identity/auth/verify-email/';
  static const String passwordReset = '/identity/auth/password-reset/';
  static const String passwordResetConfirm = '/identity/auth/password-reset/confirm/';
  static const String tokenBlacklist = '/auth/token/blacklist/';
  static const String me = '/identity/me/';
  static const String changePassword = '/identity/me/change_password/';
  static const String deactivate = '/identity/me/deactivate/';
  static const String mySessions = '/identity/me/sessions/';
  static const String revokeAllSessions = '/identity/me/revoke_all_sessions/';
  static const String sessions = '/identity/sessions/';

  // Core
  static const String settings = '/core/settings/';
  static const String tags = '/core/tags/';
  static const String categories = '/core/categories/';
  static const String categoryTree = '/core/categories/tree/';

  // Planner
  static const String tasks = '/planner/tasks/';
  static const String taskDependencies = '/planner/task-dependencies/';
  static const String calendar = '/planner/calendar/';
  static const String timeEntries = '/planner/time-entries/';
  static const String timeBlocks = '/planner/time-blocks/';
  static const String scheduleToday = '/planner/schedule/today/';
  static const String scheduleWeekly = '/planner/schedule/weekly/';
  static const String scheduleAvailable = '/planner/schedule/available/';

  // Projects
  static const String projects = '/projects/projects/';
  static const String projectNodes = '/projects/project-nodes/';
  static const String projectMilestones = '/projects/milestones/';

  // People
  static const String contacts = '/people/contacts/';
  static const String contactGroups = '/people/contact-groups/';
  static const String groupMembers = '/people/group-members/';
  static const String availabilityRules = '/people/availability-rules/';
  static const String contactEvents = '/people/contact-events/';
  static const String interactions = '/people/interactions/';
  static const String mutualAvailability = '/people/availability/mutual/';
  static const String contactSummary = '/people/summary/summary/';

  // Finance (double-prefixed on the backend today — see BR-01)
  static const String financeRoot = '/finance/api/v1/finance';
  static const String financeAccounts = '$financeRoot/accounts/';
  static const String financePayees = '$financeRoot/payees/';
  static const String financeCategories = '$financeRoot/categories/';
  static const String financeJournal = '$financeRoot/journal-entries/';
  static const String financeTransactions = '$financeRoot/transactions/';
  static const String financeExchangeRates = '$financeRoot/exchange-rates/';
  static const String financeBudgets = '$financeRoot/budgets/';
  static const String financeRecurring = '$financeRoot/recurring-transactions/';
  static const String financeReconciliations = '$financeRoot/reconciliations/';
  static const String financeReports = '$financeRoot/reports/';

  // Goals (double-prefixed today)
  static const String goalsRoot = '/goals/api/v1/goals';
  static const String goals = '$goalsRoot/goals/';
  static const String keyResults = '$goalsRoot/key-results/';
  static const String goalMilestones = '$goalsRoot/milestones/';

  // Habits (double-prefixed today)
  static const String habitsRoot = '/habits/api/v1/habits';
  static const String habits = '$habitsRoot/habits/';

  // Modules with no backend implementation yet (stubs return 404).
  static const String notes = '/notes/';
  static const String attachments = '/attachments/';
  static const String ai = '/ai/';
  static const String voice = '/voice/';
  static const String analytics = '/analytics/';
  static const String notifications = '/notifications/';
  static const String search = '/search/';
}
