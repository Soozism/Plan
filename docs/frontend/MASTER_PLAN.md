# Personal OS — Frontend Master Plan

This document is the contract between the product specification and the code.
It is updated whenever scope or sequence changes. `IMPLEMENTATION_STATUS.md`
records verified progress against it.

## 0. Ground truth

| Fact | Value | Checked |
|---|---|---|
| Frontend root | `frontend/` exists with platform runners `web/ windows/ android/ ios/` | 2026-12-19: `flutter create` + green analyze/test/web build |
| Backend | Django modular monolith in `backend/`, base namespace `/api/v1/` | 2026-12-19 |
| Flutter SDK | Flutter 3.50.3 / Dart 3.14.3 at `C:\Users\soozism\flutter` (not on PATH) | see RESUME_GUIDE |
| Build toolchains | Web ready; Android SDK and Visual Studio **absent** on host (see IMPLEMENTATION_STATUS) | `flutter doctor -v` 2026-12-19 |
| Git | Workspace is not a git repo | 2026-12-19 |

## 1. Definition of done (per module)

A module is done only when **all** hold:

1. All routes for the module exist and are reachable from the shell.
2. Every list/detail/create/edit/delete (or business action) in the spec calls a
   real backend endpoint from `API_INTEGRATION.md`; missing endpoints are listed
   as backend dependencies, not mocked.
3. Loading, empty, error/retry and unauthorized states are implemented via `AsyncRegion`.
4. Responsive behavior verified at 390 / 768 / 1024 / 1440 widths.
5. RTL (`fa`) and LTR (`en`), light and dark verified.
6. Keyboard/accessibility pass on desktop, touch target pass on mobile.
7. Unit + widget tests for the module pass; `flutter analyze` clean for touched files.
8. `IMPLEMENTATION_STATUS.md` updated with the evidence (commands + result).

## 2. Phases

### Phase 0 — Foundation (in progress)
- Fetch/verify Flutter SDK; `flutter create` for web, windows, android, ios (and
  linux/macos where tooling allows).
- `pubspec.yaml` with the pinned dependency set; analysis options.
- Design tokens (`DesignTokens`, `AppColors` ThemeExtension, typography with
  bundled Inter / Vazirmatn / JetBrains Mono), `AppTheme.light/dark`.
- Core: `Env`, `ApiClient` + interceptors, `AppError` + parser, `TokenStore`,
  `AuthController`, `go_router` with guards, localization scaffolding (`en`, `fa`),
  responsive breakpoints.
- Design System component library (buttons, inputs, overlays, table, badges,
  charts, feedback, AsyncRegion).

### Phase 1 — Application shell
`AppShell` (sidebar/rail/bottom nav), header, global search (`⌘/Ctrl+K`),
quick capture (`⌘/Ctrl+J`), notifications, account menu, routing for all modules.

### Phase 2 — Overview & Planner
Dashboard widgets; My Day; Tasks (list/board, filters, bulk, subtasks,
dependencies, time tracking); Calendar (day/week/month, events, recurrence,
time blocks, drag scheduling); Inbox processing.

### Phase 3 — Projects & People
Hierarchical project explorer (lazy tree), project overview/list/board/timeline,
milestones, custom statuses, budget/time; contacts list/detail/edit, groups,
availability rules, interactions, contact events.

### Phase 4 — Finance
Overview, accounts, transactions (income/expense/transfer), multi-currency
presentation (original vs converted vs reporting, rate, fees), budgets,
recurring, reconciliation, reports/charts.

### Phase 5 — Goals, Habits, Notes
Goals + key results + milestones; habits (daily check-in, streaks, history);
notes (folders, tags, editor with autosave states, pin/archive, versions).

### Phase 6 — AI Assistant & Voice
Conversation list, streaming responses, structured responses, tool execution
timeline, approval cards, execution history, retries; voice capture →
transcription → interpreted command preview → confirmation → execution.

### Phase 7 — Insights & Settings
Unified analytics/reports; settings (profile, language, theme, timezone,
formats, currency, notifications, AI provider, sessions, security).

### Phase 8 — Integration & polish
Cross-module workflows, responsive/RTL/a11y/perf review, builds, final report.

## 3. Dependency & capability policy

- **Backend is authoritative.** Money, permissions, approval state, progress and
  validation come from the API. No frontend recomputation of accounting.
- **No invented endpoints.** If a UI need has no endpoint, add a row to
  `API_INTEGRATION.md` § "Missing backend capabilities" with the exact proposed
  contract and continue independent work.
- **No fake data in production paths.** Test doubles live only under `test/`.
- **Module gating:** modules whose backend is not yet implemented still get their
  routes and UI, but render the backend-dependency state when their API is absent,
  and are marked `blocked-backend` in status.

## 4. Change control

- New package → add row to `CHANGELOG.md` with reason; remove unused ones.
- Design token change → `DESIGN_SYSTEM.md` + `AppTheme` + contrast test in one change.
- Route change → `ARCHITECTURE.md` §4 and the router in one change.
- Task order may change to unblock dependencies; the Definition of Done may not.
