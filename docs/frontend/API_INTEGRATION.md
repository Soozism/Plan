# Backend API Integration Contract (Frontend)

Verified against backend source on 2026-12-19. Base: `{API_BASE}/api/v1/`.
This file is the **only** place paths are allowed to be defined; `lib/core/api/`
mirrors it in `ApiPaths`.

> Verification method: read of `backend/config/urls.py`, each module's `urls.py`,
> `interfaces/api/urls.py`, `config/settings/base.py`, `shared/exceptions.py`,
> `shared/pagination.py`. **No live server was run.** Rows marked ⚠ need a live
> check before being called "integration-tested".

---

> **Update 2026-12-21:** the double-prefix defect below (BR-01/KI-020) is
> **fixed** in the backend; finance/goals/habits now live at canonical
> `/api/v1/<module>/...` and `ApiPaths` in `env.dart` was updated to match.
> Goals KR/milestone creation now accepts `goal_id` (the create UI is still
> hidden pending a create form). Live integration is still **pending re-run**.

## 1. ⚠ Blocking backend defect: triple-module path double-prefix (FIXED 2026-12-21)

`config/urls.py` mounts each module at `api/v1/<module>/` **and** three modules
re-mount themselves at `api/v1/<module>/` inside their own `urls.py`:

```
backend/modules/finance/urls.py:5  path("api/v1/finance/", include(...))
backend/modules/goals/urls.py:5    path("api/v1/goals/",   include(...))
backend/modules/habits/urls.py:5   path("api/v1/habits/",  include(...))
```

Resulting real paths:

| Module | Working path today |
|---|---|
| Finance | `/api/v1/finance/api/v1/finance/accounts/` … |
| Goals | `/api/v1/goals/api/v1/goals/goals/` … |
| Habits | `/api/v1/habits/api/v1/habits/habits/` … |

`core`, `identity`, `planner`, `projects`, `people` use `path("", include(...))`
and are correct.

**Decision:** the frontend keeps one constant per module in `ApiPaths`
(`financeRoot`, `goalsRoot`, `habitsRoot`) set to the current working prefix, so
the fix is a one-line change per module when the backend is corrected. The defect
is logged as `KI-020` and reported as a backend change request — not patched here.

---

## 2. Base configuration

| Item | Value |
|---|---|
| Auth header | `Authorization: Bearer <access>` |
| Access lifetime | 60 min |
| Refresh lifetime | 7 days, **rotating**, blacklist after rotation |
| Login | `POST /api/v1/identity/auth/login/` `{email,password}` → `{access,refresh,session_key,user}` (see §3) |
| Refresh | `POST /api/v1/identity/auth/token/refresh/` `{refresh}` → `{access, refresh}` (new refresh must replace the stored one) |
| Blacklist on logout | `POST /api/v1/auth/token/blacklist/` `{refresh}` (root auth mount, not under `/identity/`) |
| Pagination | `page` (1-based), `page_size` (default 20, max 100) |
| Datetime format | `YYYY-MM-DDTHH:MM:SS.ffffffZ` |
| Date | `YYYY-MM-DD`, time `HH:MM:SS` |
| Request id | send `X-Request-ID`, echoed in responses and in error bodies |
| CORS | dev: all origins; prod: allowlist + credentials |
| Throttling | none configured |
| OpenAPI | `GET /api/schema/`, docs at `/api/docs/` (incomplete for custom list views) |

### 2.1 Error envelope — three shapes must be handled

```jsonc
// A. DRF/domain errors
{"error": {"code": "VALIDATION_ERROR", "message": "Request validation failed",
           "details": {"email": ["Enter a valid email."]}, "request_id": "..."}}
// B. bare string (many custom actions)
{"error": "start and end query parameters are required"}
// C. DRF default
{"detail": "No running timer"}
```

Client rule: parse A first, then B, then C, then fall back to HTTP status. Field
errors only exist in shape A under `details`.

### 2.2 Pagination envelopes — three shapes

```jsonc
// P1 (planner, projects, people, core, identity, habits list, goals goals, finance accounts)
{"items": [], "total": 0, "page": 1, "page_size": 20, "total_pages": 0,
 "has_next": false, "has_previous": false}
// P2 (habits/goals/finance sub-lists, finance transactions…): no has_next
{"items": [], "total": 0, "page": 1, "page_size": 20, "total_pages": 0}
// P3 (payees, categories, journal, transactions, budgets, key-results, milestones…)
{"items": [], "total": 0}
// Unpaginated bare arrays: /me/sessions/, /contacts/favorites/, /contacts/birthdays/,
// /habits/streaks/
```

Client rule: one `Paged<T>` parser that treats `has_next` as optional and derives
it from `page * page_size < total` when absent; `has_previous` from `page > 1`.

---

## 3. Authentication & identity

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/identity/auth/register/` | `{email,password,password_confirm,first_name?,last_name?}` | 201 `User` (no tokens) |
| POST | `/identity/auth/login/` | `{email,password}` | `{access,refresh,session_key,user}` |
| POST | `/identity/auth/token/refresh/` | `{refresh}` | `{access,refresh}` |
| POST | `/identity/auth/verify-email/` | `{token}` | `User` |
| POST | `/identity/auth/password-reset/` | `{email}` | 200 always `{message}` |
| POST | `/identity/auth/password-reset/confirm/` | `{token,new_password,new_password_confirm}` | `User` |
| GET/PATCH | `/identity/me/{pk}/` ⚠ pk required but ignored | `User` fields | `User` |
| POST | `/identity/me/change_password/` | `{current_password,new_password,new_password_confirm}` | `{message}` |
| POST | `/identity/me/deactivate/` | – | `{message}` |
| GET | `/identity/me/sessions/` | – | `[Session]` |
| DELETE | `/identity/me/revoke_all_sessions/` | – | `{message}` |
| DELETE | `/identity/sessions/{id}/` | – | 204 |

`User`: `id,email,first_name,last_name,full_name,is_active,is_verified,is_staff,timezone,locale,avatar,last_login,date_joined`.

Notes: register does **not** return tokens → after register the UI routes to
"check your email". Login returns the user so boot can skip a second call.

⚠ Session ownership/revocation (BR-17, verified by source read 2026-12-21):
- `request.auth` is SimpleJWT's validated access token, which has **no
  `session_key` claim** (login only adds `session_key` to the response body).
  Therefore `UserSessionSerializer.is_current` (`obj.session_key == getattr(request.auth, "session_key", None)`) is always `false`, and `revoke_all_sessions` (`getattr(request.auth, "session_key", None)` → `None`) revokes **all** active sessions including the caller's row.
- `change_password` excludes `user.session_key` (attribute does not exist →
  `""`), so it also revokes all active session rows including the caller's.
- `UserSessionViewSet.destroy` sets `revoked_at` on the row, but
  `JWTAuthentication` never checks `UserSession`, so already-issued access/refresh
  tokens keep working until natural expiry.
- Settings UI (session 8) uses these routes as-is; revoke dialog copy states the
  sessions are revoked and removed from the list rather than promising immediate
  sign-out or sparing the current device.

Settings/profile usage in the app (session 8): profile PATCH sends only changed
`first_name`/`last_name`/`timezone`; settings PATCH sends only keys changed from
the last server response and adopts the returned singleton; the six routes above
are used verbatim with the nil UUID for `{pk}` (KI-022). `timezone` on
`/core/settings/` is validated by `TimezoneField`; invalid names return a field
error (400).

---

## 4. Core (settings, tags, categories)

| Method | Path | Notes |
|---|---|---|
| GET/PATCH | `/core/settings/{pk}/` ⚠ pk required but ignored | user settings singleton |
| CRUD | `/core/tags/` | filters `name`, `search`, `ordering` |
| CRUD | `/core/categories/` | filters `parent`, `is_active` |
| GET | `/core/categories/tree/` | tree |
| POST | `/core/categories/{id}/move/` | `{parent_id}` nullable |
| POST | `/core/categories/{id}/reorder/` | `{sort_order}` |

---

## 5. Planner

| Resource | Path | Actions |
|---|---|---|
| Tasks | `/planner/tasks/` | `POST {id}/complete|cancel|archive|reopen/`; `GET {id}/dependencies/?direction=both`; `GET tasks/overdue/`; `GET tasks/today/` |
| Dependencies | `/planner/task-dependencies/` | CRUD |
| Calendar | `/planner/calendar/` | **requires `start` & `end`** (400 otherwise) |
| Time entries | `/planner/time-entries/` | `POST start_timer/`, `POST stop_timer/`, `GET running_timer/` (404 `{"detail":"No running timer"}`) |
| Time blocks | `/planner/time-blocks/` | `POST {id}/complete/` |
| Schedule | `/planner/schedule/` | `GET today/?date=&timezone=`, `GET weekly/?week_start=&timezone=`, `GET available/?start=&end=&duration=&timezone=&exclude_task_id=` |

Task list query params (read manually by the view): `status` (repeatable),
`priority` (repeatable), `project_id`, `project_node_id`, `goal_id`, `tag_ids`
(repeatable), `category_id`, `overdue_only`, `due_before`, `due_after`, `search`,
`ordering` (repeatable), `page`, `page_size`.

Create/update response includes `id` (serializers subclass the read serializer).

**Domain rule the UI must respect:** a Task is work; a TimeBlock is when it is
scheduled. Scheduling writes a TimeBlock referencing the task — it never creates a
second task. Rescheduling = move/patch the TimeBlock. A task with no block is
valid and appears in the unscheduled lane.

---

## 6. Projects

| Resource | Path | Actions |
|---|---|---|
| Projects | `/projects/projects/` | `POST {id}/complete|cancel/`, `GET {id}/tree/`, `GET {id}/progress/`, `GET {id}/financial_summary/` |
| Nodes | `/projects/project-nodes/` | `POST {id}/move/ {new_parent_id}`, `POST project-nodes/reorder/ {project_id,node_orders}` |
| Milestones | `/projects/milestones/` | `POST {id}/complete|cancel/` |

Params: `page,page_size,status(repeat),priority(repeat),search,ordering(repeat)`;
nodes add `project_id,parent_id,is_active,workflow_stage`; milestones add
`project_id,project_node_id,status(repeat),overdue_only`.

⚠ `financial_summary` currently returns hard-coded zeros → UI must show
"not yet available" rather than a $0 budget that looks real.

⚠ Create/update responses for Project, ProjectNode, Milestone **omit `id`**. The
client must not depend on `id` from those responses: after create, refetch the
list/detail; after update, keep the known id.

---

## 7. People

| Resource | Path | Actions |
|---|---|---|
| Contacts | `/people/contacts/` | `POST {id}/archive|unarchive/`, `GET contacts/favorites/`, `GET contacts/birthdays/` |
| Groups | `/people/contact-groups/` | `POST {id}/add_contact|remove_contact/ {contact_id}` |
| Group members | `/people/group-members/` | read-only |
| Availability rules | `/people/availability-rules/` | CRUD, filters `contact_id,weekday` |
| Contact events | `/people/contact-events/` | `POST {id}/confirm/` |
| Interactions | `/people/interactions/` | CRUD, `follow_up_due` filter |
| Availability | `/people/availability/` | `GET mutual/?contact_ids=&start_date=&end_date=&duration=&timezone=` |
| Summary | `/people/summary/summary/?contact_id=` ⚠ double segment | unified contact summary |

⚠ Contact create/update responses omit `id` (same cause as projects).

---

## 8. Finance — root `/api/v1/finance/api/v1/finance/`

| Resource | Sub-path | Actions |
|---|---|---|
| Accounts | `accounts/` | `GET {id}/balance/?as_of=` → `{amount,currency,formatted}`; delete `?force=true` (409 if non-empty) |
| Payees | `payees/` | CRUD |
| Categories | `categories/` | CRUD, hierarchy |
| Journal | `journal-entries/` | `POST {id}/post|reverse/`, `POST {id}/void/ {reason}` (required) |
| Transactions | `transactions/` | `POST income/|expense/|transfer/`, `POST {id}/reconcile|unreconcile/`, `GET summary/?start_date=&end_date=&account_id=` |
| Exchange rates | `exchange-rates/` | `GET convert/?amount=&from_currency=&to_currency=&date=` |
| Budgets | `budgets/` | `GET {id}/performance/?include_transactions=true` |
| Recurring | `recurring-transactions/` | `POST generate/?as_of=` |
| Reconciliations | `reconciliations/` | `POST {id}/complete/` |
| Reports | `reports/` | `GET net_worth/?as_of=&functional_currency=USD`, `GET cash_flow/?start_date=&end_date=&group_by=month`, `GET spending_by_category/?start_date=&end_date=&category_type=` |

Transaction summary response: `{total_income,total_expenses,net_amount,transaction_count,period_start,period_end,currency_code,is_surplus}`.

**Money rule:** amounts are decimal strings. The client renders `amount` +
`currency`; when the backend supplies a converted amount and rate it shows
original → converted with rate and fees, and labels the reporting currency. The
client never computes exchange conversion or balances itself.

---

## 9. Goals — root `/api/v1/goals/api/v1/goals/`

| Resource | Sub-path | Actions |
|---|---|---|
| Goals | `goals/` | `POST {id}/start|complete|pause|cancel/`, `GET {id}/summary/`, delete `?cascade=true` |
| Key results | `key-results/` | `POST {id}/progress/ {current_value}` |
| Milestones | `milestones/` | `POST {id}/complete/` |

## 10. Habits — root `/api/v1/habits/api/v1/habits/`

| Resource | Sub-path | Actions |
|---|---|---|
| Habits | `habits/` | `POST {id}/complete|skip/ {completion_date?,notes?}` → 201; `POST {id}/activate|pause|archive|unarchive/`; `GET {id}/statistics/`; `GET {id}/completions/?start_date=&end_date=`; `GET habits/due_today/?date=`; `GET habits/summary/?date=`; `GET habits/streaks/?min_streak=` |

---

## 11. Modules with **no** backend implementation

These prefixes exist but resolve to an empty URLconf → every request is 404:

`/notes/`, `/attachments/`, `/ai/`, `/voice/`, `/analytics/`, `/notifications/`, `/search/`.

Frontend consequence, per module:

| Module | UI plan |
|---|---|
| Notes | Full UI built (list, folders, editor, autosave states, pin/archive) against the proposed contract below; every call surfaces the backend-dependency state instead of fake data. |
| AI Assistant | UI built (conversations, streaming display, tool timeline, approvals); no request is made until endpoints exist; screen states the dependency. |
| Voice | Recorder + permission handling + upload UI built; upload disabled with a clear "backend not available" notice. |
| Insights | Built only on real endpoints that exist (planner/finance/goals/habits reports); no fabricated metrics. |
| Notifications | Shell bell shows "not configured" until the API exists; no fake unread counts. |
| Global search | Client-side search across already-loaded lists is **not** presented as global search; the palette calls `/search/` and shows the dependency state when it 404s. |
| Attachments | Upload UI hidden until the endpoint exists. |

---

## 12. Missing backend capabilities (change requests)

Each is a concrete contract the frontend needs. None are mocked in production paths.

| ID | Need | Proposed contract |
|---|---|---|
| BR-01 | Fix double prefix | `finance/goals/habits/urls.py` should use `path("", include(...))` like the other modules. Frontend constants flip in one place. |
| BR-02 | Profile without pk | `GET /identity/me/` (no `{pk}`), same for `GET/PATCH /core/settings/`. |
| BR-03 | Create/update return `id` | Project, ProjectNode, Milestone, Contact, ContactGroup create/update responses must include `id`. |
| BR-04 | Global search | `GET /search/?q=&types=task,project,contact,note&page=&page_size=` → grouped `{groups:[{type,total,items:[{id,title,subtitle,url}]}]}`. |
| BR-05 | Notes | `GET/POST /notes/`, `GET/PATCH/DELETE /notes/{id}/`, `GET /notes/{id}/versions/`, folders, `?pinned&archived&tag_ids&folder_id&search`. |
| BR-06 | Notifications | `GET /notifications/?unread=`, `POST /notifications/{id}/read/`, `POST /notifications/read-all/`, `GET /notifications/unread_count/`. |
| BR-07 | Dashboard aggregate | `GET /analytics/dashboard/?date=` → the widget payloads (today tasks/events, time allocation, project/goal/habit summaries, finance snapshot) in one round trip. |
| BR-08 | AI agent | `GET/POST /ai/conversations/`, `GET /ai/conversations/{id}/messages/`, `POST /ai/conversations/{id}/messages/` (streaming), `GET /ai/runs/{id}/`, `POST /ai/approvals/{id}/approve|reject/`. |
| BR-09 | Voice | `POST /voice/transcriptions/` (multipart audio) → `{id,status,text}`, `GET /voice/transcriptions/{id}/`, `POST /voice/commands/interpret/`. |
| BR-10 | Insights | `GET /analytics/insights/?from=&to=` for productivity/time/habit/finance series in one shape. |
| BR-11 | Project financials | `/projects/{id}/financial_summary/` returns real aggregates instead of zeros. |
| BR-12 | Uniform errors/pagination | Adopt shape A and P1 everywhere, or confirm the client's three-shape tolerance is permanent. |
| BR-13 | Web refresh cookie | Optional `HttpOnly; Secure; SameSite=Lax` refresh cookie to remove the Web token-storage trade-off (`KI-010`). |
| BR-14 | Project serializer field mismatch | `Project` model has `name` but `ProjectSerializer`/`ProjectCreateSerializer`/`ProjectUpdateSerializer` declare `title` — DRF raises `ImproperlyConfigured` when those serializers are built (list/progress custom actions bypass them). Align field to `name` (or add a `title` source alias) and return `name` consistently; frontend parser accepts both. |
| BR-15 | People raw time string parsing | `ContactEventViewSet`, `AvailabilityRuleViewSet`, `InteractionViewSet` pass raw request strings (`start`, `end`, `start_time`, `end_time`, `occurred_at`, `valid_from`, `valid_until`) into commands/services that expect typed `time`/`datetime` objects (e.g. `command.start_time.hour`, timezone comparisons). Parse with `parse_time`/`parse_datetime` in the views or accept ISO strings in DTOs so create/update return 201/200 instead of 500. |
| BR-16 | Goal key-result / milestone creation | `CreateKeyResultSerializer` and `CreateMilestoneSerializer` omit `goal_id`/`goal` while the create commands require a goal, so POST `/goalsRoot/key-results/` and `/milestones/` cannot attach to a goal (500). Add `goal_id` (or nest the routes under `/goals/{id}/key-results/`, `/goals/{id}/milestones/`) and return it. Frontend hides create until then; editing/progress/complete/delete work. |
| BR-17 | Session identity, revocation and current-session exclusion | (a) Embed the login-created `session_key` into the JWT access token (custom `TokenObtainPairSerializer.get_token`) or resolve the session in a custom `JWTAuthentication` so `request.auth.session_key` exists; this makes `UserSessionSerializer.is_current` work and lets `revoke_all_sessions` / `change_password` actually spare the caller's session. (b) Enforce revocation: `JWTAuthentication` (or a permission) should reject tokens whose `UserSession.revoked_at` is set so revoking a session or revoke-all signs that device out. (c) Optional: block `DELETE /identity/sessions/{id}/` for the current session. Frontend hides per-session revoke only when `is_current` is true and its copy currently avoids promising immediate sign-out. |

---

## 13. Integration verification plan

1. Start backend (`docker compose up` or `make run`) with a test user.
2. `manage.py show_urls` → confirm every path in §3–§10 (settles ⚠ rows).
3. Flutter integration test hits the live server via `API_BASE_URL` for: login,
   refresh rotation, task CRUD + schedule→timeblock, project tree, transaction
   create + summary, goal key-result progress, habit complete, settings GET/PATCH,
   profile PATCH, change password, sessions list + revoke.
4. Only after (3) passes may a module be marked `integration-tested`.
