# Frontend Changelog

Newest first. One entry per meaningful unit of work: what changed, why, and what it
touches. File renames and dependency additions always get an entry.

## Unreleased

### 2026-12-21 — Session 8: Settings completion
- **New:** `features/settings/domain/user_settings.dart` (`UserSettings`, `profilePatch`, `UserSessionInfo`), `features/settings/data/settings_repository.dart`, `features/settings/presentation/settings_controller.dart`, `test/features/settings/settings_test.dart` (9 tests); `settings_page.dart` expanded (profile editor, core preferences editor, change-password form, active sessions list with revoke/revoke-all).
- **Changed:** `app_{en,fa}.arb` + generated l10n (+78 keys each, parity 776/776). Session revoke copy updated after contract audit to stop claiming "this device stays signed in"/"signed out immediately" (backend BR-17: no `session_key` JWT claim; revocation not enforced on JWT requests).
- **Endpoints (verbatim from backend URL configs, no invented routes):** GET/PATCH `/core/settings/{nil}/`, GET/PATCH `/identity/me/{nil}/`, POST `/identity/me/change_password/`, GET `/identity/me/sessions/`, DELETE `/identity/me/revoke_all_sessions/`, DELETE `/identity/sessions/{id}/`.
- **Verified:** `flutter analyze` No issues; `flutter test` 131 passed; `flutter build web --release --no-wasm-dry-run` → `√ Built build\web` (81.8s, exit 0) after l10n update.
- **Docs:** `API_INTEGRATION.md` BR-17 + §3 session notes; `KNOWN_ISSUES.md` KI-040, KI-032 closed; `IMPLEMENTATION_STATUS.md`; `FINAL_REPORT.md` written.
- **Skipped:** settings page widget tests; email/avatar editing; account deactivation UI; backend session-key/revocation fix.

### 2026-12-20 — Session 7: Notes/AI/Voice dependency pages + real Insights
- **New:** `lib/app/widgets/backend_module_page.dart`, `features/notes/presentation/notes_page.dart`, `features/ai_assistant/presentation/ai_assistant_page.dart`, `features/voice/presentation/voice_page.dart`, `features/insights/presentation/insights_page.dart`, `test/features/insights/insights_test.dart` (3 tests).
- **Changed:** `app_router.dart` routes `/notes`, `/ai`, `/voice`, `/insights`; `nav_destinations.dart` Notes + Voice entries; `app_{en,fa}.arb` + generated l10n (parity 698/698).
- **Verified:** `flutter analyze` No issues; `flutter test` 122 passed.
- **Docs:** KNOWN_ISSUES KI-039.
- **Skipped:** nav/shell widget tests, live backend run.

### 2026-12-20 — Session 6: Goals and Habits modules
- **New:** `features/goals/{domain/goal.dart,data/goals_repository.dart,presentation/{goals_controller,goals_labels,goals_forms,goals_page,goal_detail_page}.dart}`, `features/habits/{domain/habit.dart,data/habits_repository.dart,presentation/{habits_controller,habits_labels,habits_forms,habits_page}.dart}`, `test/features/goals/goal_test.dart` (14), `test/features/habits/habit_test.dart` (22).
- **Changed:** `app_router.dart` `/goals`, `/goals/:id`, `/habits`; `nav_destinations.dart` Goals + Habits entries; `app_{en,fa}.arb` + generated l10n (+174 keys each).
- **Verified:** `flutter analyze` No issues; `flutter test` 119 passed.
- **Docs:** `API_INTEGRATION.md` BR-16; KNOWN_ISSUES KI-038.
- **Skipped:** KR/milestone creation UI (BR-16), habit detail route, page widget tests.

### 2026-12-20 — Session 5: Finance module
- **New:** `features/finance/{domain/finance.dart,data/finance_repository.dart,presentation/{finance_controller,finance_labels,finance_sheet,finance_widgets,finance_page,accounts_section,transactions_section,budgets_section,reports_section}.dart}`, `test/features/finance/finance_test.dart` (16 tests).
- **Changed:** `app_router.dart` `/finance` → `FinancePage`; `app_{en,fa}.arb` + generated l10n (120 keys each).
- **Verified:** `flutter analyze` No issues; `flutter test` 83 passed.
- **Docs:** KNOWN_ISSUES KI-037.
- **Skipped:** recurring transactions UI, exchange rates, payees/categories CRUD, account balance, transaction edit, summary panel, force-delete 409.

### 2026-12-20 — Session 4: People module
- **New:** `features/people/{domain/contact.dart,data/people_repository.dart,presentation/{people_controller,people_labels,people_page,contact_detail_page}.dart}`, `test/features/people/people_test.dart` (20 tests).
- **Changed:** `app_router.dart` `/people` + new `/people/:id`; `app_{en,fa}.arb` + generated l10n (128 keys).
- **Verified:** `flutter analyze` No issues; `flutter test` 67 passed.
- **Docs:** `API_INTEGRATION.md` BR-15 (People raw time strings); KNOWN_ISSUES KI-036.
- **Skipped:** contact groups UI, optional contact fields, event edit/confirm, availability edit, mutual availability/summary.

### 2026-12-20 — Session 3: Projects module
- **New:** `features/projects/{domain/project.dart,data/projects_repository.dart,presentation/{projects_controller,project_labels,projects_page,project_detail_page}.dart}`, `test/features/projects/project_test.dart` (12 tests).
- **Changed:** `app_router.dart` `/projects` + new `/projects/:id`; `app_{en,fa}.arb` + generated l10n (82 keys, parity 232/232).
- **Verified:** `flutter analyze` No issues; `flutter test` 51 passed.
- **Docs:** `API_INTEGRATION.md` BR-14 (Project serializer `title` vs model `name`); KNOWN_ISSUES KI-035.
- **Skipped:** People, node move/reorder, project budget/color/icon editor, widget tests.

### 2026-12-20 — Session 2: Calendar + Inbox live, auth refresh tests
- **New:** `features/planner/domain/{calendar_event,time_block}.dart`, `presentation/{calendar_page,inbox_page,calendar_controller}.dart`, `test/features/planner/calendar_models_test.dart`, `test/core/auth_interceptor_test.dart`.
- **Changed:** `planner_repository.dart` calendar/time-block calls; `app_router.dart` `/planner/calendar` and `/planner/inbox` wired to real pages; `tasks_page.dart` task editor exposed for Inbox quick add; `app_{en,fa}.arb` + regenerated l10n (41 new keys for calendar/inbox); `app_router.dart` import cleanup from session 1c.
- **Fixed:** `AuthInterceptor` retries through the origin Dio client (not the refresh Dio) so retried requests keep base URL and auth; time-block create sends `task_id` to match `TimeBlockViewSet.create`.
- **Verified:** `flutter analyze` No issues; `flutter test` 39 passed; `flutter build web --release` built.
- **Docs:** status, known issues (KI-033/KI-034), changelog, resume guide, master plan ground truth refreshed.

### 2026-12-19 — Session 1c: SDK verified, Flutter 3.50 migration, first green build
- **Verified:** Flutter 3.50.3 installed; `flutter create --platforms=web,windows,android,ios` runners added (pubspec preserved).
- **Dependency change:** added direct `material_ui ^1.14.0` and `cupertino_ui ^1.1.8`; Flutter 3.50 deprecated `package:flutter/material.dart`, so all app/test imports moved to `material_ui` (and `cupertino_ui` for localizations / page transitions).
- **Fixes:** Riverpod 3 (`AsyncValue.value` instead of `valueOrNull`; `Override` from `flutter_riverpod/misc.dart`; `authControllerProvider` moved beside controller; `TasksController.update` → `updateTask`); `AuthInterceptor` marks failed refresh as `UnauthorizedError(expired: true)`; removed unused `ApiClient._onSessionExpired`; secure storage default `AndroidOptions` (removed nonexistent `encryptedSharedPreferences` param); const fixes in skeleton/icon buttons/theme; removed unused imports/locals.
- **Evidence:** `flutter analyze` 0 issues; `flutter test` 30 passed; `flutter build web --release` OK. Android SDK and Visual Studio absent on host → those builds unverified.
- **Docs:** `API_INTEGRATION.md` §2 token rows corrected to `/identity/auth/*`; status/known-issues/changelog/resume-guide refreshed.

### 2026-12-19 — Session 1b: source tree, shell, auth, overview, tasks, my day, settings
- **Approach change:** skipped `json_serializable`/`freezed`/`build_runner` codegen; models are hand-written with centralized parse helpers (`core/utils/parsing.dart`). Reason: no codegen build step, simpler offline verification. `ARCHITECTURE.md` §1 updated.
- **Added** `frontend/l10n.yaml`, `lib/app/localization/app_{en,fa}.arb` (English + Persian RTL).
- **Added** core: `core/design_system/components/{buttons,fields,surfaces,async_region}.dart`, `core/di/preferences.dart`, `core/errors/error_copy.dart`, `core/utils/parsing.dart`.
- **Added** app: `lib/main.dart`, `lib/app/app.dart`, `lib/app/router/{app_router,nav_destinations,shell,pending_module_page}.dart`, `lib/app/widgets/global_actions.dart` (quick capture, global search overlay, notifications notice, ⌘/Ctrl+K and ⌘/Ctrl+J shortcuts).
- **Added** auth screens: `features/auth/presentation/auth_pages.dart` (login, register, forgot/reset password, verify email).
- **Added** planner: `features/planner/domain/planner_task.dart`, `features/planner/data/planner_repository.dart`, `features/planner/presentation/{tasks_controller,my_day_page,tasks_page}.dart` — live against `/planner/tasks/`, `tasks/today/`, `tasks/overdue/`, `{id}/complete|reopen/`, time-entry timer endpoints. `TaskQuery` supports status, ordering, search, page.
- **Added** `features/overview/presentation/overview_page.dart` (today tasks, overdue, roadmap note) and `features/settings/presentation/settings_page.dart` (theme, language, account, sign out).
- **Fixed** during pre-analyze review: `sessionEpochProvider` now bumps via a `Notifier` (invalidate alone would reset to 0); `AuthInterceptor` uses the configured `apiRoot` for refresh; removed unused imports/leftover `_UnusedRef`; typed `_AccountMenu`; cleaned `TaskRow`/toggle helper (`toggleTaskCompletion`) so Overview/My Day share optimistic completion + cache invalidation.
- **Assets:** fetched bundled fonts into `frontend/assets/fonts/` (Inter v4.1 Regular/Medium/SemiBold, Vazirmatn Regular/Medium/SemiBold, JetBrainsMono Regular). Removed whole-folder `assets:` entry from `pubspec.yaml` (fonts are declared individually).
- **Added** tests: `test/core/{api_result,parsing,error_mapping}_test.dart`, `test/features/planner/planner_task_test.dart`, `test/widget/app_button_test.dart`. Not yet executed.
- **SDK:** extraction pending; download re-run with `curl.exe` at higher throughput.

### 2026-12-19 — Session 1: inspection and foundation docs
- **Inspection.** Confirmed: no `frontend/` project exists; backend is a Django
  modular monolith exposing `/api/v1/`; workspace is not a git repository; Flutter
  SDK absent from the machine.
- **Added** `docs/frontend/MASTER_PLAN.md` — phases, per-module definition of done,
  capability policy.
- **Added** `docs/frontend/DESIGN_SYSTEM.md` — "Ink & Slate" visual direction, color
  ramps (light/dark), semantic tokens, type scale with bundled Inter/Vazirmatn/
  JetBrains Mono, spacing/radius/elevation/motion tokens, component specs,
  accessibility and theming contract.
- **Added** `docs/frontend/ARCHITECTURE.md` — stack decisions (Riverpod, go_router,
  dio), layering rules, directory map, responsive model with four breakpoints, data
  flow, auth/session lifecycle incl. Web token trade-off, error model, testing and
  performance rules.
- **Added** `docs/frontend/RESUME_GUIDE.md` — environment facts, resume procedure,
  verification commands, "never redo" list.
- **Added** `docs/frontend/IMPLEMENTATION_STATUS.md` — verified status table and
  next task.
- **Added** `docs/frontend/API_INTEGRATION.md` — backend contract audit from source:
  real endpoint map, 3 error shapes, 3 pagination shapes, double-prefix defect on
  finance/goals/habits, create/update responses omitting `id`, stub modules, and
  backend change requests BR-01..BR-13.
- **Added** `docs/frontend/KNOWN_ISSUES.md` — KI-001/002/003 (environment) and KI-010 (web token storage trade-off), KI-020 (double prefix).
- **Environment action:** Flutter stable 3.50.3 downloaded to `C:\Users\soozism\flutter`
  (not on `PATH`).
