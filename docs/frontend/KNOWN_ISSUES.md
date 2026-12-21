# Frontend Known Issues

Only real, current limitations. Each entry: what, impact, owner, and what would
close it. Remove entries when closed (note it in `CHANGELOG.md`).

## Blocking

### KI-001 — Flutter SDK not installed at session start — **CLOSED 2026-12-19**
Flutter 3.50.3 extracted to `C:\Users\soozism\flutter`; `flutter --version` verified;
see `IMPLEMENTATION_STATUS.md`.

### KI-002 — Android / Windows / mobile toolchains unverified
- **Impact:** `flutter doctor -v` on this host reports **no Android SDK** and **no
  Visual Studio** (C++ workload missing). Web (Chrome/Edge) is ready. iOS/macOS/Linux
  builds cannot run on Windows. Android APK, Windows desktop, and mobile builds are
  **not verified**; only `flutter build web --release` passed.
- **Closes when:** the missing toolchains are installed and each platform build is
  run and recorded honestly (unavailable ≠ passing).

### KI-003 — Workspace is not under version control
- **Impact:** no diff/blame safety net; an accidental overwrite is unrecoverable.
- **Closes when:** `git init` + initial commit (needs owner decision on whether the
  repo should include the backend and `.env`).

## Backend dependencies

See `API_INTEGRATION.md` §1, §11, §12. Summary as tracked:

### KI-020 — finance / goals / habits routes are double-prefixed
- **Impact:** real paths are `/api/v1/finance/api/v1/finance/…`,
  `/api/v1/goals/api/v1/goals/goals/…`, `/api/v1/habits/api/v1/habits/habits/…`.
  Frontend constants `ApiPaths.financeRoot/goalsRoot/habitsRoot` include the prefix;
  when the backend is fixed (BR-01) they flip in one place.
- **Closes when:** backend `urls.py` for the three modules uses `path("", include(...))`.

### KI-021 — seven backend modules are empty stubs (404)
- **Impact:** notes, attachments, ai, voice, analytics, notifications, search have no
  endpoints. UI shows backend-dependency/placeholder state; no fake data.
- **Closes when:** BR-04..BR-10 are implemented. Shell global search and the
  notifications button currently show dependency notices; quick capture supports
  only Task (other kinds show a dependency notice).

### KI-022 — profile/settings routes require a `{pk}` segment (ignored by backend)
- **Impact:** frontend calls `/identity/me/{pk}/` with the id from the session or
  the nil UUID on restore, and `/core/settings/{nil UUID}/` for settings reads and
  patches. Works today; the pk is meaningless.
- **Closes when:** BR-02 lands (frontend path constants in `env.dart` /
  `settings_repository.dart` then drop the nil UUID).

### KI-023 — create/update responses for some modules omit `id`; project financials hard-coded zeros
- **Impact:** Projects/People screens (not built yet) must refetch after create and
  must not show `$0` budgets from `financial_summary`.
- **Closes when:** BR-03 and BR-11 land.

### KI-024 — no live backend verification yet
- **Impact:** the whole integration map comes from reading backend source; no Django
  server was run and no request has been issued from the app. Rows marked ⚠ in
  `API_INTEGRATION.md` are unverified.
- **Closes when:** backend runs locally and integration checks in §13 are executed.

## Frontend design/technical debt

### KI-030 — first analyze/test/build — **CLOSED 2026-12-19**
`flutter analyze` → No issues found; `flutter test` → 30 passed;
`flutter build web --release` → `√ Built build\web`. Flutter 3.50 required
migrating imports to `material_ui`/`cupertino_ui` and Riverpod 3 API fixes.
Android/Windows builds remain unverified (KI-002).

### KI-031 - strings outside the initial ARB set are hard-coded English
- **Impact:** Persian UI shows English text in the task editor, quick capture kinds,
  overview notes, settings labels and placeholder pages. Mixed-direction copy.
- **Closes when:** strings are moved into both ARB files and `flutter gen-l10n` passes.

### KI-032 - several modules are placeholder pages — **CLOSED 2026-12-21 (session 8)**
All routes now render either a live API page (Overview, Planner: My Day /
Calendar / Tasks / Inbox, Projects, People, Finance, Goals, Habits, Settings,
Insights) or an honest backend-dependency page (`BackendModulePage`: Notes, AI,
Voice) for modules whose backend is still a stub. No placeholder module pages
remain; remaining per-module gaps are tracked in KI-033..KI-040.

### KI-033 - Calendar lacks drag-and-drop rescheduling
- **Impact:** moving an event/time block requires opening its editor and changing
  start/end; conflict indicators are not computed. Backend exposes `PATCH`
  `/planner/time-blocks/{id}/` and events, so this is frontend-only work.
- **Closes when:** a pointer drag on day/week views PATCHes the moved block and
  scheduling conflicts are surfaced from backend data.

### KI-040 — Settings limitations and backend session defects
- **Impact:**
  - Profile editor covers first/last name and timezone; email, avatar and
    `locale`/preferences live elsewhere (`locale` is editable in Preferences, email
    and avatar editing, and the account-deactivation endpoint UI, are not built).
  - Appearance (theme + UI language) is stored locally in prefs; backend
    `locale` is a separate preference edited in the Preferences panel.
  - No widget tests for `SettingsPage`; tests cover the settings/profile/session
    models only (9 tests).
  - **Backend defect (BR-17):** JWT access tokens carry no `session_key`, so
    `UserSessionSerializer.is_current` is always `false` (the "This device" badge
    never appears), `revoke_all_sessions` and `change_password` revoke the current
    session row too, and revoking a session row does not invalidate stateless
    JWTs. Revoke dialog copy was rewritten to match actual behavior (sessions are
    revoked and removed from the list — no promise of immediate sign-out or of
    sparing this device).
- **Closes when:** BR-17 lands (embed `session_key` claim / enforce revocation in
  auth) and the remaining profile fields/widget tests are added.

### KI-039 - Stub modules (Notes, AI, Voice) are dependency pages
- **Impact:** `/notes`, `/ai`, `/voice` render `BackendModulePage` with the pending
  change request (BR-05/BR-08/BR-09) and planned capabilities; no capture/chat/voice
  interaction exists because the backend endpoints return 404. Notifications overlay
  likewise shows a dependency notice (BR-06); global search still 404s (BR-04).
- **Closes when:** those backend modules are mounted and the UI workflows are built
  against their real contracts.

### KI-038 - Goals and Habits limitations
- **Impact:** key-result and milestone creation hidden (backend BR-16); habit
  statistics/history live in an expandable panel, not a dedicated detail route;
  goal parent/project linking left to the optional parent-goal id field; no widget
  tests for the new pages.
- **Closes when:** backend accepts goal linkage on create and widget tests cover
  the pages.

### KI-037 - Finance module limitations
- **Impact:** no UI for recurring transactions, exchange rates, payees/categories CRUD,
  account balance endpoint, transaction editing (backend has no update), transaction
  summary panel; force-delete on account 409 surfaces the error only.
- **Closes when:** those flows are built against existing/proposed endpoints; money
  display stays backend-authoritative.

### KI-036 - People module limitations
- **Impact:** no contact-groups UI (repository methods exist); contact editor covers
  name/email/phone/relationship/notes/favorite only (address, birthday, timezone,
  description preserved but not editable); events lack edit/confirm; availability
  rules lack edit; mutual availability and summary endpoints unused.
- **Backend defect (BR-15):** People create/update views pass raw JSON strings to
  services expecting typed times/datetimes, so availability-rule and interaction
  saves may return 500 until fixed server-side; events may hit the same issue.
- **Closes when:** backend parses request times and skipped UI lands.

### KI-035 - Projects module limitations
- **Impact:** no drag-and-drop, node move/reorder/re-parent; project editor omits
  budget/color/icon (existing values preserved on PATCH); list loads first 50 only;
  no widget tests for Projects pages.
- **Backend defect (BR-14):** Project serializers reference `title` while the model
  field is `name`; project create/update/retrieve/tree/complete may fail until backend
  is fixed. List + progress custom actions bypass serializer and should work; detail
  page falls back to project fetch + node list.
- **Closes when:** backend field mismatch is fixed and the skipped UI affordances land.

### KI-034 - Phase 2 planner UI gaps
- **Impact:** Tasks page has list + search/filter/CRUD/complete, but no board view,
  bulk actions, subtask/dependency management, or time-tracking timer UI (API paths
  exist in `PlannerRepository` for timers).
- **Closes when:** those planner workflows are implemented against the existing
  endpoints and covered by tests.

### KI-010 — Web token storage trade-off
- **Impact:** with bearer-token-only auth, a Web build cannot keep the refresh token
  out of JS-reachable storage. XSS becomes token theft.
- **Mitigation:** access token in memory; refresh token session-scoped; strict CSP
  recommended for the web host; refresh rotation limits replay.
- **Closes when:** backend exposes an `HttpOnly; Secure; SameSite` refresh cookie
  flow.
