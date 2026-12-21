# Personal OS — Frontend Architecture

Status: **authoritative** (updated as implementation proceeds).

## 1. Stack decisions

| Concern | Decision | Why |
|---|---|---|
| UI framework | Flutter (stable channel) | Single codebase for Web, Windows/macOS/Linux, Android, iOS; custom painting and layout control needed for the design system. |
| State | **Riverpod** (`flutter_riverpod`) with code-*free* providers | Compile-safe DI, no `BuildContext` coupling, trivial override in tests, clean split of async server state vs local UI state. |
| Routing | **go_router** | Declarative, deep-linkable, redirect-based auth guards, one place for the responsive shell. |
| HTTP | **dio** wrapped by a single `ApiClient` | Interceptors for auth/refresh/logging, cancellation tokens, multipart, timeouts. |
| Models | Hand-written `fromJson`/`toJson` + `parse*` helpers in `core/utils/parsing.dart` (no `freezed`/`json_serializable`/`build_runner`) | Chosen to remove the codegen step and keep the build reproducible offline; parsing is centralized and unit-tested (`test/core/*`, `test/features/planner/planner_task_test.dart`). Sealed `AppError`/`ApiResult` replace generated unions. |
| Local storage | `flutter_secure_storage` (native) / memory-only for Web; `shared_preferences` only for non-secret UI prefs (cache + non-secret preferences) | Tokens never in `localStorage`/`sessionStorage` on Web (see §6). |
| Localization | `gen_l10n` (ARB files) + `intl` | Official flow, RTL-ready, compile-checked keys. |
| Fonts | Bundled Inter, Vazirmatn, JetBrains Mono | No runtime dependence on system/browser fonts. |

No other package is added without a written justification in `CHANGELOG.md`.

## 2. Layering

```
features/<feature>/
  data/        # remote repository over ApiClient, query objects, DTO mapping
  domain/      # entity models (hand-written fromJson), enums, feature-local value logic
  presentation/# controllers (Riverpod Notifier/AsyncNotifier), pages, dialogs
```

As built (session 1), cross-cutting code lives in `lib/core/*` and feature code
in `lib/features/<feature>/{domain,data,presentation}/`; there is no per-feature
barrel yet (features import sibling feature widgets directly, e.g. Tasks'
`TaskRow`). `lib/shared/` and `lib/app/bootstrap` are not created. Design tokens
and breakpoints live in `core/design_system/tokens.dart`, not
`core/responsive/` or `core/routing/`.

Rules:
- `presentation` never imports `dio` or DTOs directly; it reads controllers that
  expose domain models.
- `core/` holds cross-cutting infrastructure only and never imports `features/`.
- A feature imports another feature **only** through its barrel, and only for
  navigation targets or embedded read-only widgets (e.g. Overview embeds the
  Planner "today" widget).
- Business truth (money math, permissions, approval policy, progress) lives in the
  backend. The frontend formats and presents; it never recomputes accounting.

## 3. Directory map

```
frontend/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                 # MaterialApp.router, theme, locale
│   │   ├── router/                  # go_router config, routes, guards, shell
│   │   ├── localization/            # ARB files + generated l10n
│   │   └── bootstrap/               # startup, env, error zone, DI overrides
│   ├── core/
│   │   ├── api/                     # ApiClient, interceptors, ApiResult, paging
│   │   ├── auth/                    # AuthController, token store, session lifecycle
│   │   ├── config/                  # environment (API base URL, flavors)
│   │   ├── design_system/           # tokens, theme, components/
│   │   ├── errors/                  # AppError hierarchy + mapping
│   │   ├── responsive/              # breakpoints, AdaptiveScaffold helpers
│   │   ├── routing/                 # route names, typed route params
│   │   ├── storage/                 # secure store abstraction, prefs
│   │   └── utils/                   # formatters (money, date, duration, number)
│   ├── shared/
│   │   ├── widgets/                 # AsyncRegion, EntityPicker, TagInput, ...
│   │   └── models/                  # cross-feature DTOs (paged result, ref)
│   └── features/
│       ├── auth/  overview/  planner/  projects/  people/  finance/
│       ├── goals/  habits/  notes/  ai_assistant/  voice/
│       ├── insights/  notifications/  settings/  search/
└── test/  integration_test/
```

## 4. Application shell & responsive model

Breakpoints (single source: `core/design_system/tokens.dart` → `Breakpoints`/`WindowClass`):

| Name | Width | Navigation | Content |
|---|---|---|---|
| `compact` (phone) | `< 600` | Bottom nav (5 slots as built: Overview, My Day, Tasks, Finance, More) + FAB for Quick Capture | Single column, gutters 12, dialogs→sheets, tables→cards |
| `medium` (tablet / small window) | `600–1023` | Collapsed 72px rail, expandable drawer | 1–2 columns |
| `expanded` (laptop) | `1024–1439` | Persistent 264px sidebar | 2-column grids where useful |
| `large` (desktop) | `≥ 1440` | Persistent sidebar | Content capped 1440, optional contextual side panel |

The shell is built once (`app/router/shell.dart`): `AppShell` owns the sidebar,
header, quick capture trigger, global search trigger, notifications button and
account menu. Modules only render into the content outlet. Sidebar navigation:

```
Overview
Planner        ▸ My Day · Calendar · Tasks · Inbox
Projects
People
Finance
AI Assistant
Insights & Reports
Settings
```

The sidebar is collapsible on `expanded`+ and remembers state per platform
(non-secret pref). RTL: the sidebar is rendered on the logical start side; the
entire chrome uses `Directionality` and logical edge properties only.

## 5. Data flow

```
Widget → Consumer(controller) → controller (AsyncNotifier)
            → repository interface (domain)
                → remote data source (data)
                    → ApiClient (dio) → /api/v1/...
```

- Server state is cached in providers keyed by query parameters; mutations call the
  endpoint then invalidate the affected provider keys (explicit invalidation list
  per mutation) so lists/dashboard stay consistent.
- Optimistic updates only for toggles (task complete, habit check) and only with
  rollback on error; everything financial or destructive waits for the server.
- List controllers own page/filter/sort state; a `PagedController<T>` mixin
  handles infinite scroll on desktop lazy lists and mobile lists uniformly.
- Local UI state (expanded tree nodes, selected tab, panel open) lives in
  `StateProvider`/`ConsumerState`, never in the server cache.

## 6. Authentication & session lifecycle

- Boot: `AuthController` restores session → `unknown → authenticated | unauthenticated`.
  The router shows a splash until resolved; protected routes never flash.
- Login/register/verify/reset per backend contract (see `API_INTEGRATION.md`).
- Access token attached by an auth interceptor. On `401`, a **single-flight**
  refresh runs (concurrent 401s await the same refresh future), then the failed
  request is retried once. Refresh failure → logout + redirect to login with a
  session-expired notice.
- **Token storage:**
  - Native (Android/iOS/desktop): refresh token in `flutter_secure_storage`
    (Keychain / Keystore / libsecret). Access token held in memory only.
  - Web: backend issues bearer tokens today. Preferred future is an
    `HttpOnly; Secure; SameSite` refresh cookie set by the backend. Until that
    exists, Web keeps the access token in memory and the refresh token in
    session-scoped storage with a documented XSS trade-off (tracked in
    `KNOWN_ISSUES.md` as a backend dependency). We do not silently claim this is
    equivalent to cookie storage.
- Logout: best-effort backend revoke → clear tokens, cancel in-flight requests,
    clear all provider caches (`ProviderScope` cache invalidation), route to login.

## 7. Error model

- `ApiClient` turns every failure into `ApiResult.failure(AppError)`:
  `NetworkError`, `TimeoutError`, `UnauthorizedError`, `ForbiddenError`,
  `NotFoundError`, `ValidationError(fieldErrors)`, `ConflictError`,
  `RateLimitError(retryAfter)`, `ServerError`, `BackendBusinessError(message, code)`.
- Parsed from the backend's actual error envelope (see `API_INTEGRATION.md`).
- UI never shows raw exceptions. `ErrorCopy` maps codes to localized, human
  messages; unknown errors show a generic message plus an expandable detail.
- Global: uncaught Flutter errors go to a reporting hook + a non-blocking toast
  outside release, silent log in release.

## 8. Testing strategy

| Layer | Tool | Scope |
|---|---|---|
| Unit | `flutter test` | formatters, error parsing, DTO round-trips, controllers with fake repositories |
| Widget | `flutter_test` + `WidgetTester` | each DS component state matrix, AsyncRegion states, forms validation, RTL snapshots (golden-lite: key geometry asserts) |
| Integration | `integration_test` driving a fake-API `ApiClient` or a local backend | auth flow, planner task↔calendar, finance transaction create, AI approval |
| Responsive | golden/geometry tests at 390, 768, 1024, 1440 widths in `en` and `fa` | no overflow, nav variant correct, RTL mirroring |

Real backend integration is exercised against the Django server via the env
variable `API_BASE_URL`; mocks are never used to claim a backend feature works
(see `IMPLEMENTATION_STATUS.md` evidence column).

## 9. Performance rules

- `ListView.builder`/`SliverList` everywhere; never a `Column` of unbounded rows.
- Project tree and folder tree use lazily-expanded children; a 1,000-node tree is
  the perf budget case.
- Transaction/search lists page at backend page size (server pagination only).
- Search input debounced 250ms; provider autoDispose on search providers.
- Charts draw into a `CustomPainter`; no plot library's full repaint; charts
  rebuild only when their series data identity changes.
- Rebuild boundaries: `select` on providers; each dashboard widget is its own
  `ConsumerWidget` so one metric refresh does not rebuild the page.
