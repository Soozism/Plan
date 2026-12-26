import 'runtime_config_stub.dart'
    if (dart.library.js_interop) 'runtime_config_web.dart';

/// Configuration: runtime `window.__PLAN_API_BASE_URL__` (set by
/// config.js, generated from the API_BASE_URL env var when the web
/// container starts) wins over the build-time
/// --dart-define=API_BASE_URL=https://api.example.com.
abstract final class Env {
  static const String _buildTimeApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  static String get apiBaseUrl =>
      runtimeApiBaseUrl() ?? _buildTimeApiBaseUrl;

  /// Legacy flag, kept so existing --dart-define invocations keep working.
  /// The BR-04..BR-10 modules are wired to real endpoints; nothing is
  /// gated behind this any more.
  static const bool gateUnavailableModules = bool.fromEnvironment(
    'GATE_UNAVAILABLE_MODULES',
    defaultValue: false,
  );

  static String get apiRoot => '$apiBaseUrl/api/v1';
  static String get healthUrl => '$apiBaseUrl/api/health/';
}

/// Single source of truth for every backend path. Mirrors
/// docs/frontend/API_INTEGRATION.md. All module roots are canonical
/// `/api/v1/<module>/...` paths (the former finance/goals/habits double
/// prefix, KI-020 / BR-01, was fixed in the backend).
abstract final class ApiPaths {
  // Auth & identity
  static const String login = '/identity/auth/login/';
  static const String register = '/identity/auth/register/';
  static const String refresh = '/identity/auth/token/refresh/';
  static const String verifyEmail = '/identity/auth/verify-email/';
  static const String passwordReset = '/identity/auth/password-reset/';
  static const String passwordResetConfirm =
      '/identity/auth/password-reset/confirm/';
  static const String tokenBlacklist = '/auth/token/blacklist/';
  static const String me = '/identity/me/';
  static const String changePassword = '/identity/me/change_password/';
  static const String deactivate = '/identity/me/deactivate/';
  static const String mySessions = '/identity/me/sessions/';
  static const String revokeAllSessions = '/identity/me/revoke_all_sessions/';
  static const String sessions = '/identity/sessions/';
  static const String personalAccessTokens = '/identity/tokens/';

  // Core
  static const String settings = '/core/settings/';
  static const String tags = '/core/tags/';
  static const String areas = '/core/areas/';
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

  // Finance
  static const String financeRoot = '/finance';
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

  // Goals
  static const String goalsRoot = '/goals';
  static const String goals = '$goalsRoot/goals/';
  static const String keyResults = '$goalsRoot/key-results/';
  static const String goalMilestones = '$goalsRoot/milestones/';

  // Habits
  static const String habitsRoot = '/habits';
  static const String habits = '$habitsRoot/habits/';

  // Notes (BR-05), attachments, AI (BR-08), voice (BR-09),
  // analytics (BR-07/BR-10), notifications (BR-06), search (BR-04).
  static const String notes = '/notes/';
  static const String noteFolders = '/notes/folders/';
  static const String attachments = '/attachments/';
  static const String ai = '/ai/';
  static const String aiConversations = '/ai/conversations/';
  static const String aiApprovals = '/ai/approvals/';
  static const String voice = '/voice/';
  static const String voiceTranscriptions = '/voice/transcriptions/';
  static const String voiceInterpret = '/voice/commands/interpret/';
  static const String analytics = '/analytics/';
  static const String analyticsDashboard = '/analytics/dashboard/';
  static const String analyticsInsights = '/analytics/insights/';
  static const String notifications = '/notifications/';
  static const String notificationsUnreadCount = '/notifications/unread_count/';
  static const String notificationsReadAll = '/notifications/read-all/';
  static const String search = '/search/';

  // Relations (phase 1): typed links, entity picker search, backlinks,
  // activity timeline. Centralized here so integration can reconcile
  // paths in one place if the backend contract shifts.
  static const String relationsLinks = '/relations/links/';
  static const String relationsEntities = '/relations/entities/';
  static const String relationsBacklinks = '/relations/backlinks/';
  static const String relationsActivity = '/relations/activity/';

  // Phase 2: boards & views. Reconciled 2026-12-23 against backend
  // README/urls: finance series live under /analytics/charts/<chart>/.
  static const String savedViews = '/core/saved-views/';
  static const String weekBoard = '/planner/week-board/';
  static const String relationsOrphans = '/relations/orphans/';
  static String habitHeatmap(String id) => '$habits$id/heatmap/';
  static const String financeCashflowSeries = '/analytics/charts/cashflow/';
  static const String financeSpendByCategory =
      '/analytics/charts/spend-by-category/';
  static const String financeSpendByProject =
      '/analytics/charts/spend-by-project/';
  static const String financeNetWorthSeries = '/analytics/charts/net-worth/';

  // Phase 3: time & planning. Reconciled to backend canonical paths:
  // workload (not capacity), rituals/ (plural), auto-schedule/propose,
  // finance/zero-based, core/capture/inbox + capture/{id}/triage,
  // goals/kpis, key-results/{id}/checkins, core/daily-page.
  static const String plannerGantt = '/planner/gantt/';
  static const String plannerCapacity = '/planner/workload/';
  static const String goalsTree = '/goals/tree/';
  static const String relationsGraph = '/relations/graph/';
  static const String plannerDailyPage = '/core/daily-page/';
  static const String areasBalance = '/core/areas/balance/';
  static const String ritualMorning = '/planner/rituals/morning/';
  static const String rituals = '/planner/rituals/';
  static const String ritualEvening = '/planner/rituals/evening/';
  static const String scheduleProposal = '/planner/auto-schedule/propose/';
  static const String plannerWorkload = '/planner/workload/';
  static const String plannerRecurringTasks = '/planner/recurring-tasks/';
  static const String plannerOccurrenceStatus = '/planner/occurrences/status/';
  static const String peoplePersonEvents = '/people/person-events/';
  static String peopleContactPersonEvents(String id) =>
      '/people/contacts/$id/person-events/';
  static String peopleGroupMembers(String id) =>
      '/people/contact-groups/$id/members/';
  static const String financeEnvelopes = '$financeRoot/envelopes/';
  static const String financeUnassigned = '$financeRoot/zero-based/';
  static String financeEnvelopeAllocate(String id) =>
      '$financeEnvelopes$id/allocate/';
  static String financeEnvelopeCover(String id) =>
      '$financeEnvelopes$id/cover/';
  static const String coreCapture = '/core/capture/';
  static const String coreInbox = '/core/capture/inbox/';
  static String coreInboxItem(String id) => '/core/capture/$id/triage/';
  static const String standingKpis = '/goals/kpis/';
  static String projectHealthCheckins(String id) =>
      '$projects$id/health-checkins/';
  static String keyResultCheckins(String id) => '$keyResults$id/checkins/';
  static String noteConvert(String id) => '$notes$id/convert/';

  // Phase 4: canvas boards, automation, insight. Reconciled:
  // relations/canvas/boards, habits/shrink-suggestions +
  // habits/{id}/shrink-suggestion/apply|dismiss, relations/rules
  // (+ rules/runs/?rule_key=), analytics/heatmap, analytics/plan-adherence.
  static const String relationsBoards = '/relations/canvas/boards/';
  static String relationsBoard(String id) => '$relationsBoards$id/';
  static String relationsBoardCards(String id) => '$relationsBoards$id/cards/';
  static String relationsBoardCard(String boardId, String cardId) =>
      '$relationsBoards$boardId/cards/$cardId/';
  static String relationsBoardEdges(String id) => '$relationsBoards$id/edges/';
  static String relationsBoardConvertEdge(String boardId, String edgeId) =>
      '$relationsBoards$boardId/edges/$edgeId/convert/';
  static const String plannerEstimateBias = '/planner/estimate-bias/';
  static const String habitSuggestions = '/habits/shrink-suggestions/';
  static String habitSuggestionAccept(String habitId) =>
      '$habits$habitId/shrink-suggestion/apply/';
  static String habitSuggestionDismiss(String habitId) =>
      '$habits$habitId/shrink-suggestion/dismiss/';
  static const String financeAgeOfMoney = '$financeRoot/age-of-money/';
  static const String financeSankey = '$financeRoot/sankey/';
  static const String financeTreemap = '$financeRoot/treemap/';
  static const String coreRules = '/relations/rules/';
  static String coreRuleToggle(String id) => '$coreRules$id/toggle/';
  static String coreRuleRun(String id) => '$coreRules$id/run/';
  static const String coreRuleRuns = '/relations/rules/runs/';
  static String coreRuleRunLog(String key) => coreRuleRuns;
  static const String notificationsDigest = '/notifications/digest/';
  static const String notificationsSettings = '/notifications/settings/';
  static const String analyticsCorrelation = '/analytics/correlation/';
  static const String analyticsYearHeatmap = '/analytics/heatmap/';
  static const String analyticsAdherence = '/analytics/plan-adherence/';

  // Phase 5: local rule-based AI agent + voice (no provider keys;
  // backend reports mode/provider and honest pending states).
  static const String aiDayPlan = '/ai/day-plan/';
  static const String aiDayPlanAccept = '/ai/day-plan/accept/';
  static const String aiWeeklyReview = '/ai/weekly-review/';
  static const String voiceConfirm = '/voice/commands/confirm/';
  static String voiceTranscriptionLink(String id) =>
      '$voiceTranscriptions$id/link/';

  // Phase 6: export, read-only board sharing, hardening info.
  static const String coreExport = '/core/export/';
  static const String coreBackupStatus = '/core/backup-status/';
  static const String coreSecurityStatus = '/core/security-status/';
  static String relationsBoardShares(String boardId) =>
      '$relationsBoards$boardId/shares/';
  static String relationsBoardShare(String boardId, String shareId) =>
      '$relationsBoards$boardId/shares/$shareId/';
  static String sharedBoard(String token) => '/relations/canvas/shared/$token/';

  // Areas-first upgrade: area aggregate + project hub. Both are
  // optional aggregates; repositories fall back to the older
  // entities/overview endpoints when these are unavailable.
  static String areaAggregate(String id) => '$areas$id/aggregate/';
  static String projectHub(String id) => '$projects$id/hub/';
}
