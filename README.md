# Personal OS

## Phase 1 — Relations board (backend)

Implements sections 3 + 4.1 (features 1, 2, 3, 5, 6, 7, 8, 13) and the
backend parts of 38/39 of
`workspace/goals/personal-os/files/feature-design-relations-board.md`.

### Decisions

- **Rollups are computed on read** (ORM aggregation, no stored counters).
  They are embedded as `rollup` in project/goal/habit/contact read
  payloads and also exposed via dedicated endpoints
  (`/projects/projects/{id}/rollup/`, `/goals/goals/{id}/rollup/`,
  `/relations/rollup/?entity_type=&entity_id=`,
  `/core/areas/{id}/rollup/`). Money inside rollups is a **decimal
  string**; percents are numbers 0–100. Exception: project
  `financial_summary` keeps numeric floats for backward compatibility.
- **Link direction reads source-first**: `task belongs_to project`,
  `task blocks task`, `task waiting_on contact` (the contact owes
  something), `transaction funds project|goal`, `project serves goal`,
  `task involves contact`, `note mentions task`. Rollups accept `funds`
  and `waiting_on` in either direction defensively.
- **Areas seed lazily, once per user**: first `GET /core/areas/` (or
  `POST /core/areas/seed/`) creates کار، مهاجرت آلمان، یادگیری، سلامت،
  مالی، روابط، شخصی if the user has no Area rows at all (soft-deleted
  rows count, so edits/deletes are never re-seeded). Areas are fully
  editable/archivable afterwards.
- **Core Tag/Category are canonical.** Goal/Habit/Contact/finance-Category
  previously used shared-database Tag/Category; those fields were renamed
  to `legacy_tags`/`legacy_category` (tables untouched, preserved) and
  data migrations copy them into core Tag/Category and link the entities.
  Legacy category hierarchy is flattened (parent not reconstructed);
  a later cleanup migration can drop the legacy fields.
- **`Goal.project` is a real FK** in the existing `project_id` column.
  The migration nulls loose UUIDs that don't name a project owned by the
  goal's owner. API create/update validates the project (404 if
  missing/unowned).
- **Notes/attachments are the livefix modules** (rebased 2026-12-23):
  note `content` (with `body` alias), folders, pin/archive actions,
  version snapshots (pin-only edits create no version), attachment
  storage/download. Phase 1 added area/category/tags assignment +
  mention sync to notes and destination-entity validation to
  attachments; payloads are the union of both shapes (see API below).
- **Activity** is written by model signals + a subscriber on the shared
  event bus (`backend/shared/events/bus.py`) + explicit writes on link
  creation. Identical owner/verb/entity writes within 2 s are deduped
  (signal + bus may both fire). Signal failures are logged and swallowed
  so they never break the primary write.
- **Mentions** (`[[Title]]`, `[[type:Title]]`, `|alias` ignored) sync on
  save for note body and task/project/goal descriptions. Unresolved or
  self mentions are ignored; removed mentions soft-delete their link.
- **Task payload links**: `habit_id` → `related` link, `contact_ids` →
  `involves` links, `note_ids` → `related` links. Present keys replace
  the set (explicit `[]`/null clears); absent keys leave links untouched.
  Transaction create: `project_id`/`goal_id` → `funds` link,
  `contact_id` → `involves` link (create only; update doesn't rewire).
- **Currency default is IRR** (`UserSettings.default_currency`,
  `Project.budget_currency`). Area rollup currency is fixed IRR; project
  rollup uses the project's budget currency.
- **Goal progress is weighted KR progress with partial credit**
  (boolean KR counts 0/1, numeric KR clamped fraction, weight ≥ 1).
  **Project progress** combines tasks + nodes + milestones.

### API (Phase 1 additions)

Entity ref shape everywhere:
`{type, entity_type, id, entity_id, title, subtitle}`.

Areas / tags / categories:

- `GET/POST /core/areas/`, `GET/PATCH/DELETE /core/areas/{id}/` —
  `{id,name,color,icon,sort_order,archived,counts,rollup,created_at,updated_at}`;
  list is a bare list, seeds defaults, hides archived unless
  `?archived=true` (archived only) or `?include_archived=true`.
- `POST /core/areas/seed/` — idempotent, returns bare list.
- `GET /core/areas/{id}/entities/` — refs grouped by entity type.
- `GET /core/areas/{id}/rollup/` — `{area,counts,entities,rollup}`.
- `GET /core/tags/{id}/entities/`, `GET /core/categories/{id}/entities/`
  — refs grouped by type. Tag objects include `kind`
  (`general|context|energy|area`) and `entity_count`.

Relations module:

- `GET /relations/links/?entity_type=&entity_id=` —
  `{entity,outgoing,incoming,grouped:{outgoing:{relation_type:[link]},incoming:{...}}}`.
  Link: `{id,relation_type,source_type,source_id,source_title,source,target_type,target_id,target_title,target,created_at}`.
- `GET /relations/links/` — bare list of caller's links (optional
  `relation_type` filter, cap 200).
- `POST /relations/links/` — `{source_type,source_id,target_type,target_id,relation_type?}`
  (`related` default). 201 new / 200 existing-or-restored / 404
  missing-or-unowned end / 409 `blocks` cycle / 400 self-link or unknown
  type. Relation types: `belongs_to, blocks, related, mentions,
  waiting_on, funds, serves, involves`.
- `DELETE /relations/links/{id}/` — 204 (soft delete).
- `GET /relations/entities/?q=&types=task,project&limit=` — picker,
  bare list of refs. Default types task/project/goal/habit/contact/
  note/event; `search`/`type` accepted as aliases; limit clamped 1–200.
- `GET /relations/backlinks/?entity_type=&entity_id=` — bare list of
  `{id,source_type,source_id,source_title,source,snippet,created_at}`.
- `GET /relations/unlinked-mentions/?entity_type=&entity_id=` — bare
  list of refs + `snippet` (known titles appearing in text without
  `[[...]]`; scan capped at 500 entities per picker type).
- `GET /relations/activity/` — global feed, or per-entity timeline with
  `entity_type`+`entity_id`; optional `verb`, `limit`. Bare list of
  `{id,verb,action,entity_type,entity_id,title,entity_title,detail,metadata,created_at,occurred_at}`.
- `GET /relations/rollup/?entity_type=&entity_id=` — `{entity,rollup}`.

Project aggregate (feature 38):

- `GET /projects/projects/{id}/overview/` —
  `{project,tasks,goals,people,contacts,notes,money,attachments,rollup}`;
  money: `{spent,spent_amount,income,budget,budget_amount,currency,currency_code,transactions}`
  (decimal strings). `people` and `contacts` are the same list.
- `GET /projects/projects/{id}/rollup/` — `{project_id,rollup}`.
- `GET /goals/goals/{id}/rollup/` — `{goal_id,rollup}`.

Notes / attachments (livefix modules + phase-1 additions):

- `GET/POST /notes/` (alias `/notes/notes/`), `GET/PATCH/DELETE
  /notes/{id}/`, `POST /notes/{id}/pin|unpin|archive|unarchive/`,
  `GET /notes/{id}/versions/`, `/notes/folders/`. Note:
  `{id,title,body,content,folder,folder_id,area,area_id,area_name,area_color,tags,tag_ids,category,category_id,is_pinned,is_archived,archived_at,version,created_at,updated_at}`
  (`body` aliases `content`; write accepts either, plus
  `tags`/`tag_ids`, `area`/`area_id`, `category`/`category_id`,
  `folder`/`folder_id`, `is_archived`; `tags` reads as
  `[{id,name,color}]`, `tag_ids` as id strings). List is the P1
  envelope; filters: `pinned`, `archived`, `folder_id`, `tag_ids`,
  `tag_id`, `area_id`, `category_id`, `search`, `ordering`.
- `GET /attachments/?entity_type=&entity_id=` (P1 envelope),
  `POST /attachments/` (multipart `file,entity_type,entity_id[,description]`;
  a known entity_type destination must exist and be owned, else 404;
  filename-only metadata create also accepted),
  `GET /attachments/{id}/`, `GET /attachments/{id}/download/`,
  `DELETE /attachments/{id}/`. Payload:
  `{id,name,filename,url,file,download_url,size,size_bytes,mime_type,content_type,checksum,checksum_sha256,description,entity_type,entity_id,created_at,updated_at}`.

Write-payload additions on existing endpoints:

- Project/goal/habit/contact/note create+update: `area_id`/`area`,
  `tag_ids`/`tags`, `category_id`/`category` (owner-validated; present
  null/empty clears, absent leaves untouched). Budget: `area_id`.
- Task create+update: `goal_id`/`goal` (real FK), `habit_id`/`habit`,
  `contact_ids`/`contacts`, `note_ids`/`notes`. Task read adds
  `goal,goal_id,goal_name,habit_id,contact_ids,note_ids`.
- Calendar event create+update: `habit_id`/`habit` (real FK); read adds
  `habit,habit_id,habit_title`.
- Transaction create: `project_id`, `goal_id`, `contact_id` (links, see
  decisions above).
- Project/goal/habit/contact read payloads embed `rollup` plus
  area/tags/category fields.

### Tests

```bash
python3 -m venv ~/workspace/.pos-venv   # /tmp is too small on the VM
~/workspace/.pos-venv/bin/pip install -e '.[dev]'
~/workspace/.pos-venv/bin/python -m pytest -q -p no:cacheprovider
```

Livefix baseline: 356 passed. Phase 1 (rebased onto livefix
2026-12-23) adds 20 tests in
`backend/modules/relations/tests/test_relations.py`, including the
doc's real-world scenario (resume task ↔ migration project + Germany
goal + referrer contact, mentioned in a meeting note, translation
expense raising project cost): 376 passed.

## Phase 2 — Boards, horizons, cadence, charts, Celery (backend)

All paths below are relative to `/api/v1`. Money is IRR (Rial) decimal
strings unless noted. Dates are stored Gregorian; Jalali labels are
computed (`shared/utilities/jalali.py`, no dependency) and the Jalali
week is Saturday–Friday. Rollups stay computed-on-read; `DailySummary`
is the one materialized aggregate.

### Defaults / settings

`GET|PATCH /core/settings/me/` (singleton; any pk works, `me` is the
convention) adds: `habit_active_cap` (default **7**), `work_days`
(Python weekday numbers, default `[5,6,0,1,2]` = Sat–Wed),
`work_start`/`work_end` (`09:00`/`18:00`), `awake_start`/`awake_end`
(`08:00`/`01:00`), `scheduling_windows`
(`{work:{days,start,end},awake:{days,start,end}}`, materialized from
the flat fields when unset).

### Boards, saved views, smart filters (15, 16, 35)

- `GET /relations/board/?module=&group_by=&filter=<json>&sort=&layout=`
  — generic kanban. `module` ∈ `tasks|projects|project_nodes|goals|
  habits|people|contacts|budgets|notes|all`. Default `group_by`:
  tasks/projects/goals/habits `status`, project_nodes
  `workflow_stage`, people `cadence_status`, budgets
  `funding_status`, notes `para_bucket`. Also `group_by=horizon|
  priority|health|routine_stack|area_id|project_id|goal_id|…` (any
  card field). Response:
  `{module,entity_type,group_by,layout,sort,filter_json,cards[],
  columns:[{key,label,count,cards[]}],total}`; predefined columns are
  present even when empty; each card has `group` = its column key.
  Card base: `{id,type,entity_type,title,subtitle,module,group}` plus
  per-type fields (task: status/horizon/priority/start_date/due_date/
  is_overdue/rollover_count/project_id/goal_id/milestone_id/
  board_order/is_blocked/blocked_by/blocking/is_next_action/people;
  project: outcome/target_date/progress_percent/spent/budget/people/
  rollup; goal: health/outcome/score/progress_percent/strict/people/
  money; habit: kind/cue/routine_stack/waitlisted/strength/xp/goal_id;
  contact: cadence fields + money; budget: funding performance;
  note: para_bucket/template_type/project_id).
- `POST /relations/board/move/` (also `POST /relations/board/`)
  `{module,id,group_by,value,board_order?}` → updated card. Writable
  pairs only: task `status|horizon|priority`, project `status`
  (completed auto-archives its notes), project_node
  `workflow_stage`, goal `status|health`, habit
  `status|routine_stack` (activating over cap → 400 + waitlisted),
  note `para_bucket` (archive sets `archived_at`, leaving clears it).
  Computed columns (cadence_status, funding_status, …) → 400.
  Task → done sets `completed_at` + horizon `logbook`; horizon
  today/evening lifts inbox → todo.
- SavedView CRUD `/core/saved-views/` (`?module=` filter; list is the
  standard paginated envelope). Read/write shape:
  `{id,module,name,filter_json,sort,layout,group_by,is_default,
  sort_order,created_at,updated_at}`; write also accepts `filter`/
  `filters` aliases and `sort` as a list. `layout` ∈
  `list|board|timeline|calendar|heatmap`.
  `GET /core/saved-views/{id}/apply/` → board response + `saved_view`.
- `GET /relations/smart-filter/?module=all&filter=<json>` → board
  response. Filter grammar: flat `{field:value, field__in:[],
  field__gte/lte, overdue:bool, blocked:bool, search:"x"}` or boolean
  `{all:[cond],any:[cond],not:cond}`, cond `{field,op,value}`, op ∈
  `eq|ne|in|not_in|contains|gt|gte|lt|lte|before|after|is_null|
  truthy`. Flat query params (`status,horizon,priority,health,
  cadence_status,funding_status,para_bucket,area_id,project_id,
  goal_id,search,overdue,blocked`) also work on the board endpoint.
- `GET /relations/orphans/` → `{groups,counts,total,date,jalali}`;
  groups: `projects_without_next_action, projects_without_outcome,
  goals_without_project_or_habit, goals_failing_strict_form,
  habits_without_goal, contacts_overdue,
  contacts_without_recent_touch, tasks_without_project_or_goal,
  notes_unfiled`; items are refs + `reason`.

### Week board, horizons, dependencies (9, 17, 28)

- `GET /planner/week-board/?date=YYYY-MM-DD` → `{week_start,
  week_end,anchor_date,jalali_week_start,jalali_week_end,days[7],
  columns[7] (same),overdue_contacts,budget_alerts,next_actions,
  settings}`. Each day (Sat..Fri): `{date,jalali,jalali_label,
  jalali_label_fa,weekday,weekday_index (0=Sat),is_today,tasks[],
  habits[],events[],promises[],budget_alerts,overdue_contacts,
  counts}`. Overdue/due-this-week contacts and budget alerts appear
  top-level and on the first (Saturday) column. Tasks join by
  start/due date or open today/evening horizon; habits by due
  schedule/record with `status,is_freeze,is_rest,strength`; promises
  are open tasks `waiting_on` a contact.
- Task payload adds `horizon` (`inbox|someday|anytime|upcoming|
  today|evening|logbook`), `start_date` (existing), `rollover_count`,
  `milestone_id`, `board_order`, `is_blocked`, `blocked_by[]`,
  `blocking[]`, `is_next_action`, `people[]`. Create/update accept
  `horizon,milestone_id,board_order`; horizon derives from
  status/start/due when omitted. `GET /planner/tasks/?horizon=today,
  evening&milestone_id=`; `GET /planner/tasks/next-actions/` → bare
  task list (open, unblocked, not someday/logbook);
  `GET /planner/tasks/horizons/` → `{horizons:{…cards},counts}`;
  `today` action excludes blocked unless `include_blocked=true`.
  Dependencies: `TaskDependency` rows and `blocks` links both count;
  creating a dependency mirrors a `blocks` link. Rollover: stale
  today/evening tasks roll once per day (`rollover_count++`), via
  Celery `rollover_tasks`.
- Project payload adds `outcome`, `target_date` (existing),
  `milestones` grouping `[{id,title,tasks_total,tasks_done,
  progress_percent,tasks[]}, …, Ungrouped]`, `people[]`, `money`.
  Milestone payload adds `tasks_total,tasks_done,progress_percent`
  (tasks grouped by `Task.milestone`).

### Money, people, goals (10, 11, 12, 36, 40, 46, 47)

- Transaction create/update accept `project_id,goal_id,contact_id`
  (real FKs + `funds`/`involves` links); read adds those +
  `recurring_template_id,payee_contact_id`. Attached money
  (project/goal/contact payloads + board cards):
  `{spent,income,net,budget,budget_remaining,budget_percent_used,
  currency_code,transaction_count,transactions[≤50]}` from FKs,
  links, legacy reference, and payee-contact.
- Payee = Contact: `POST /finance/payees/ {contact_id}` derives
  name/email/phone/address and returns the existing payee for that
  contact if any; payee read/write carries `contact_id`.
- Budget create/update/read: `goal_id,project_id` + performance
  `{spent,remaining,percent_used,funding_status:
  over|near_limit|funded|unfunded,alert}` (alert at
  `alert_threshold`, default 0.80).
- Involvement roles: `GET /relations/involvements/?entity_type=
  &entity_id=` → bare list `[{link_id,contact_id,contact,name,role,
  relation_type,direction}]`; `POST` same path
  `{entity_type,entity_id,contact_id,role,relation_type?:
  involves|waiting_on}`. Links carry `role` + `metadata`.
- Contact payload adds `cadence_days,cadence_tier,last_touch,
  next_due,cadence_status (overdue|due_this_week|ok|dormant),
  overdue_days,open_promises`. Write accepts `cadence_days,
  cadence_tier,last_touch_at`. `last_touch` = max(interaction,
  past calendar event with contact, `last_touch_at`), capped at the
  evaluation day. `GET /people/contacts/cadence/` →
  `{groups:{overdue,due_this_week,ok,dormant},counts}`.
  Creating an interaction advances `last_touch_at`.
- `GET /people/contacts/{id}/timeline/` → `{contact_id,items[]}`,
  items `{kind: interaction|calendar_event|contact_event|promise,
  id,title,subtitle,at,…}` newest first. ContactEvent create/update
  syncs a CalendarEvent twin (`source="contact_event"`,
  `source_contact_event_id`, contacts set); contact-event payload
  adds `calendar_event_id`; the timeline de-duplicates the twin.
- Goal payload adds `outcome,score,health
  (on_track|at_risk|off_track|done; manual or computed),strict:
  {valid,errors,…},people,money`. Strict form (40): outcome
  required, 2–5 KRs, score 0–1 — hard-validated when create sends
  `strict:true` or nested `key_results:[{title,target_value,
  current_value?,source_type?,source_id?,weight?,unit?}]`; otherwise
  reported in `strict`. KR create enforces max 5. KR payload:
  `source_type,source_id,computed_current,current_value (computed),
  progress,progress_percent`. Source types: `manual,
  habit_adherence, habit_completions, budget_balance, budget_spent,
  project_progress, tasks_done, note_count, goal_progress,
  account_balance` (percent vs 0–1 by target magnitude).

### Habits (21, 43, 44)

- Habit payload adds `kind (build|break|maintain),cue,
  routine_stack (morning|evening|work_start|work_end|custom),
  routine_order,waitlisted,rest_weekdays (Python weekday numbers),
  strength/strength_score (0–1 forgiving weighted adherence, 90d,
  freeze/rest/skipped excluded),xp,xp_per_completion,goal_id`.
  Create/update accept the same fields. Cap: creating/activating
  beyond `habit_active_cap` waitlists (`waitlisted:true`,
  status `paused` on create; activate → 400 + waitlisted).
  `GET /habits/habits/waitlist/` → bare list. XP accrues to the
  habit's goal (FK or serves link) and feeds KR auto-sources.
- `GET /habits/habits/{id}/heatmap/?year_jalali=1405` (alias
  `year=`) → `{habit_id,title,jalali_year,year_jalali,start_date,
  end_date,strength,cells[],days[] (same),months:[{month,
  month_name,completed,scheduled,percent,cells[]}],completed}`;
  cell `{date,jalali,jalali_label,status:
  completed|missed|failed|skipped|freeze|rest|future|
  not_scheduled|pending,value,weekday_index (0=Sat)}`.
- `POST /habits/habits/{id}/freeze/` and `/rest/`
  `{date?,notes?}` → 201 `{habit_id,date,status:freeze|rest,
  is_freeze,is_rest}`.

### Finance catch-up, notes PARA/templates (55, 56, 57)

- Recurring create/update/read: `project_id,goal_id,contact_id`.
  `POST /finance/recurring-transactions/generate/?as_of=` and
  `POST /finance/recurring-transactions/{id}/catch-up/ {as_of?}`
  generate **all** missed occurrences up to `as_of` (idempotent per
  template+date; generated rows carry `recurring_template_id` +
  project/goal/contact FKs and links) →
  `{generated,transactions[],recurring?}`.
  `GET /finance/recurring-transactions/due/?as_of=` →
  `{as_of,count,results:[{id,name,next_date,overdue_days,amount,
  currency_code,project_id,goal_id,contact_id}]}`.
- `GET /finance/reconciliations/unreconciled/?account_id=` and
  `GET /finance/journal-entries/catch-up/` (unposted drafts with
  `reference_type/reference_id`) → `{count,results[]}`.
- Note payload adds `para_bucket (project|area|resource|archive|
  inbox),template_type,template_data,project,project_id`; list
  filters `para_bucket,template_type,project_id`.
  `GET /notes/templates/` → `{templates:[{template_type,title,
  sections,content}]}` (meeting/book/decision/weekly_review/daily/
  blank). `POST /notes/from-template/ {template_type,title?,
  project_id?,area_id?,template_data?,content?}` → 201 note
  (bucket `project` when a project is given).
  `POST /notes/{id}/action-items/` extracts `- [ ]` lines into
  tasks linked to the note/project → 201 `{created,tasks[]}`.
  `POST /notes/auto-archive/` → `{archived}`; completing a project
  (API or board move) and the nightly Celery job archive its notes
  to PARA `archive`.

### Dashboard, charts, search (22, 25, 65)

- `GET /analytics/dashboard/?date=` keeps phase-1 keys and adds
  `jalali,week_start,kpis,kpi_cards (same list),next_actions,
  budget_alerts,overdue_contacts,orphans:{counts,total},settings`.
  KPI card: `{key,label,value,delta,sparkline[14],unit,
  currency_code}`; keys: `tasks_completed,open_tasks,overdue_tasks,
  focus_minutes,habit_completions,habit_strength_avg,spent,
  net_worth,budget_alerts,contacts_overdue,goals_at_risk,
  projects_without_next_action`. Sparkline = last 14 days computed
  on read; flow-metric delta = today − mean(previous 7 days);
  stock-metric delta = 0 (documented, no invented history).
- Charts `GET /analytics/charts/{chart}/?from=&to=` (default last
  90 days), each `{currency_code:"IRR",from,to,points[],series[]
  (same)}`: `cashflow` (`group_by=day|week|jalali_month`; point
  `{key,date,label,jalali,income,expenses,net}`),
  `spend-by-category|spend-by-project|spend-by-goal|
  spend-by-contact` (point `{id,name,total,count,percent}`),
  `net-worth` (point `{date,label,jalali,net_worth}`; basic:
  current balances walked backwards by daily net), `age-of-money`
  (`{average_age_days,unspent_amount,unspent_average_age_days,
  points,method}`; basic FIFO income lots, not YNAB-exact).
- `GET /search/?q=&types=&type=&page=&page_size=` → phase-1
  `{query,total,groups:[{type,total,items}]}` plus flat ranked
  `results[]` and `types[]`. Item: `{id,type,entity_type,title,
  subtitle,url,updated_at,score,rank}`; score exact title 100 >
  prefix 80 > title contains 60 > subtitle 30 > other field 10,
  ties by `updated_at` desc. Types: `task,project,contact,note,
  goal,habit,transaction,event,attachment,interaction,budget,
  payee,account,journal_entry,recurring_transaction,
  reconciliation,contact_event,project_node,milestone,key_result`
  (aliases `finance,events,calendar_event,attachments,
  interactions,journal,recurring,…`). Unknown type → 400.

### Celery (60)

App: `config.celery` (exposed as `celery_app`); tasks in
`modules/notifications/tasks.py`, all idempotent (dedupe keys) and
returning count dicts:

- `generate_notifications` — task due/overdue, habit due, event
  ≤24h, budget alert, goal at-risk/near target, goal+project
  milestone ≤7d, birthday ≤7d (Jalali label in body/data),
  follow-up due, contact cadence overdue, recurring due. Gated by
  the `*_reminders`/`budget_alerts` settings toggles.
- `daily_summary` — nightly DailySummary for yesterday (Gregorian
  `date` + Jalali fields/label; `GET /core/daily-summaries/`,
  `POST /core/daily-summaries/generate/ {date?}` → 201).
- `auto_archive`, `rollover_tasks`, `generate_recurring`
  (catch-up generation), `promote_habit_waitlist`.

Beat: `CELERY_BEAT_SCHEDULE` in settings, `CELERY_TIMEZONE=
Asia/Tehran` (notifications 08:00/20:00, rollover 00:05,
daily-summary 00:30, auto-archive 01:00, recurring 06:00, waitlist
every 6h). With the DatabaseScheduler, materialize rows once:
`python manage.py seed_periodic_tasks`. Run:
`celery -A config worker -l info` +
`celery -A config beat -l info --scheduler django_celery_beat.schedulers:DatabaseScheduler`.

### Migrations / tests (Phase 2)

New migrations: core 0005, goals 0006, habits 0004, notifications
0002, projects 0007, relations 0002, notes 0003, finance 0007,
people 0006, planner 0004. `makemigrations --check --dry-run` clean.

Phase 2 adds 14 tests in
`backend/modules/relations/tests/test_phase2.py` (Saturday week
board with overdue contact + budget alert, drag-equivalent move,
Dey heatmap, cap/waitlist, catch-up idempotency, KPI/charts,
ranked search, Celery generators) and updates the search group
test to the expanded type set: **390 passed**
(`~/workspace/.pos-venv/bin/python -m pytest -q -p no:cacheprovider`).

Deferred / basic-by-design: net-worth and age-of-money are basic
approximations (method stated in payload + above); stock-KPI delta
is 0 without history; search is icontains + scoring (no FTS);
birthday notifications use Gregorian month/day with a Jalali label
(phase-3 dual-trigger is out of scope); recurring generation is
notify-by-default in the notification scan, with actual catch-up
generation in its own task/endpoint.


## Phase 3 — Time & planning (backend)

Features 18, 19, 20, 23, 26, 27, 29, 30, 31, 32, 34, 37, 41, 42,
48, 49, 50, 51, 52, 53, 58, 63. All paths relative to `/api/v1`.
Money is IRR decimal strings; dates stored Gregorian, Jalali labels
computed; the Jalali week is Saturday–Friday. Cross-module logic:
`modules/relations/application/phase3.py` (+ `phase3_finance.py`,
`phase3_capture.py`), views in
`modules/relations/interfaces/api/phase3_views.py`, mounted under
each owning module's prefix.

### Defaults (stated)

- **Scheduling timezone** = `UserSettings.timezone`, falling back to
  `Asia/Tehran` when unset/`UTC` (Jalali/Rial product default). All
  capacity/window day boundaries are in this timezone; block
  payloads carry `start_local`/`end_local` alongside UTC ISO.
- **Capacity**: `daily_capacity_minutes` default **300** (5h planned
  focus/day), `weekly_capacity_minutes` 0 = sum of daily caps,
  `capacity_by_weekday` (`{"5": 300}`, Python weekday) overrides per
  day. All three are readable/writable via `GET|PATCH
  /core/settings/me/` and echoed in workload/hourly/auto-schedule
  `settings`. Work blocks (`kind=work`) don't eat personal capacity.
  A day is `red`/`is_over` when planned block minutes > capacity,
  `amber` at ≥85% utilization.
- **Windows**: work Sat–Wed 09:00–18:00, awake 08:00–01:00 (phase-2
  settings). Personal scheduling window = awake minus work.
  Auto-scheduling defaults to the personal window; `window=work|awake`
  or per-task `task_windows` override.
- **Auto-scheduling is a proposal**: deterministic greedy
  earliest-fit (order: due date, priority, created, id), respecting
  windows, existing blocks/events, daily capacity and deadlines;
  nothing is written unless `apply=true`. No splitting unless
  `allow_split=true` (chunks ≥15 min). Same for Gantt shift
  (`apply=false` default) and morning ritual blocks are applied by
  default (`apply=false` previews; `strict=true` rejects overcommit
  with 409 instead of warning).
- **Time-block conflicts** keep the legacy hard behaviour: create/
  move overlapping a block/event → **409** with `details.conflicts`;
  `force`/`allow_conflict=true` creates anyway and returns
  `conflicts`; `dry_run=true` on move only reports.
- **Goal horizon** (`life|year|quarter|month` + `jalali_year`/
  `jalali_quarter`) is writable on goal create/update and read back
  on goal payloads; when unset the tree infers it from parent depth
  and target span (root long-term → life, then year, then quarter).
- **Envelopes**: balance = sum of signed ledger entries (never
  stored); unassigned Rial = IRR account balances − envelope
  balances; monthly share spreads remaining target over remaining
  Jalali months including the current one, rounded up to whole Rial
  (refill tops up to target); creating an envelope auto-creates this
  Jalali month's funding task (disable with
  `create_funding_task=false`), idempotent per month.
- **Capture/conversion parsing** is deterministic rules, no AI:
  `[[mentions]]`, Jalali/Gregorian `YYYY-MM-DD` (Persian digits ok,
  year <1700 = Jalali), امروز/فردا/هفته بعد, `HH:MM`, amounts with
  هزار/میلیون/میلیارد and تومان (×10 → Rial) or ریال, email/phone.

### Gantt, hourly calendar, workload (18, 19, 32)

- `GET /planner/gantt/?from=&to=&types=project,goal,task` (alias
  `/relations/gantt/`) → `{items[] (=bars), edges[], dependencies[]
  (blocks only), critical_path[ids], critical_path_days, range,
  axis[]/jalali_months[], today, jalali_today}`. Item:
  `{id,type,entity_type,title,start_date,end_date,start,end,
  jalali_start,jalali_end,duration_days,status,progress,parent_id,
  project_id?,goal_id?,area_id?,health?,priority?,horizon?,
  rollover_count?,estimate_minutes?,is_critical,slack_days,
  dependencies[],dependents[],dependency_violation}`. Ranges derive
  from start/target/due, falling back to child tasks (project) or
  estimate (task). Critical path = CPM longest path over task
  dependency DAG (TaskDependency + `blocks` links); hierarchy edges
  have `relation_type=contains`.
- `POST /planner/gantt/shift/` `{entity_type,id,delta_days|new_start,
  apply=false,shift_all=false}` → `{delta_days,applied,shifts[]
  (=proposal),affected_count}`; shift entry `{entity_type,id,title,
  old_start,old_end,new_start,new_end,jalali_new_start/end,
  delta_days,reason}`. Dependents cascade only as much as
  finish-to-start+lag requires (`shift_all` moves the whole chain).
- Time blocks: existing CRUD `/planner/time-blocks/` now accepts
  `title,kind (task|focus|work|personal|habit|event|buffer),force`
  and task-less titled blocks; read payload adds `task_id,title,kind,
  duration_minutes`. `POST /planner/time-blocks/{id}/move/` (also
  `.../{id}/move/` action) `{start,end?,title?,kind?,force?,dry_run?}`
  → block + `{conflicts[],capacity,dry_run}`.
  `GET /planner/time-blocks/conflicts/?start=&end=&exclude_id=` →
  `{conflicts[],has_conflicts,capacity}`; conflict
  `{kind:time_block|calendar_event,id,title,start,end,overlap_minutes}`.
- `GET /planner/hourly-calendar/?date=&days=7` (`week=true` snaps to
  Saturday) → `{anchor_date,days[],timezone,settings,overcommit[]}`;
  day `{date,jalali,weekday,weekday_index,is_today,blocks[],events[],
  hours[24],capacity{…},capacity_minutes,planned_minutes,is_over,
  status,conflicts[],has_conflicts}`. Block: `{id,task_id,title,kind,
  start,end,start_local,end_local,date,minutes,is_completed,…}`.
- `GET /planner/workload/?date=` → Jalali week `{week_start,week_end,
  jalali_week_start/end,days[7],capacity_minutes/hours,
  planned_minutes/hours,remaining_minutes,free_capacity_minutes,
  is_over,overcommitted,status/color (red when over),
  overcommitted_days[],overcommit[],settings}`. Day capacity object:
  `{date,jalali,…,capacity_minutes/hours,planned_minutes/hours,
  work_block_minutes,estimate_due_minutes,remaining_minutes,
  free_capacity_minutes (cap- and window-bound),window_minutes,
  free_window_minutes,utilization,is_over,overcommitted,
  excess_minutes,status,color,windows[],work_window[],timezone}`.
  Overcommit dialog entry = day capacity + `{blocks[],suggestions[]
  (move_block, latest-first covering the excess),message}`.

### Goal tree, graph, daily page, area balance (20, 23, 26, 27)

- `GET /goals/tree/` (alias `/relations/goal-tree/`) → `{tree[]
  (=roots),goals[] (flat),levels,today,jalali_today}`; node = goal
  ref + `{horizon,level,depth,status,outcome,health,
  progress_percent,start_date,target_date,jalali_target,jalali_year,
  jalali_quarter,quarter_label ("1405 Q4"),area_id,project_id,
  confidence,confidence_band,key_results[],projects[],habits[],
  children[]}`; KR entry adds `{target_value,current_value,unit,
  weight,source_type,source_id,confidence,confidence_band,
  confidence_series[],projects[],habits[]}`.
- `GET /relations/graph/?entity_type=&entity_id=&depth=2` (max 3,
  ≤200 nodes) → `{root,nodes[] (ref+depth,degree,key "type:id"),
  edges[] {source_type,source_id,target_type,target_id,
  relation_type,source,target},depth,node_count,edge_count}` over
  Links + FK relations (task→project/goal, goal→project/parent/area,
  habit→goal, note→project/area, transaction→project/goal/contact,
  envelope→goal/KR/area, event↔contacts, …).
  `GET /relations/graph/orphans/` → phase-2 orphans report +
  `{nodes[],edges[],degree_zero[] (no link/FK neighbour),
  degree_zero_count,graph{nodes,edges}}`.
- `GET /core/daily-page/?date=YYYY-MM-DD` or `?jalali=1405-10-09`
  (alias `/planner/daily-page/`) → `{date,jalali,weekday,
  weekday_index,is_today,free_text,journal,journal_note,
  journal_notes[],energy,highlights,blocks[],events[],habits[]
  {id,title,status,is_freeze,is_rest,routine_stack,cue,goal_id,
  strength},tasks_due[],tasks_done[],expenses[],income[],
  people_touched[] (ref+via,title),capacity,summary{blocks,
  planned_minutes,capacity_minutes,is_over,habits_done/total,
  tasks_done/due,spent_irr,income_irr,people_touched},timezone}`.
  `PUT|PATCH|POST` same path `{date?,free_text|journal,energy 1..5,
  highlights[]}` stores the free-text half and returns the page.
- `GET /core/areas/balance/?jalali_year=&jalali_month=` (alias
  `/relations/area-balance/`, defaults current Jalali month) →
  `{jalali_year,month,month_name,start_date,end_date,jalali_start/end,
  areas[] (=radar=axes),neglected[]}`; row `{area_id,name,color,icon,
  tasks_done,tasks_open,block_minutes,habit_completions,
  notes_created,spent_irr,income_irr,projects,goals,habits,
  activity_score,value/radar_value (0–100 vs busiest area),
  neglected (<25)}`. Task/block/transaction activity attributes via
  project/goal area.

### Weekly cycle, rituals, auto-scheduling (29, 30, 31)

- `GET /planner/weekly-cycle/?date=` → `{week_start,week_end,
  jalali_week_start/end,previous_week_start,rollover_applied,rolled[]
  (task ref+rollover_count,rolled_label "×N",rolled_x,
  already_rolled_this_week),rolled_count,done_previous_week,
  workload}`. `POST /planner/weekly-cycle/rollover/ {date?}` rolls
  open today/evening or due-last-week tasks into this week
  (`rollover_count++`, horizon today, stale start moved to Saturday
  09:00; due dates never move), idempotent per Jalali week.
- `POST /planner/rituals/morning/` `{date,task_ids,estimates
  {task_id:minutes},blocks[{task_id|title,start,end,kind}],apply=true,
  strict=false,note}` → `{date,jalali,kind,applied,selected_tasks[],
  blocks[],capacity_check{…day capacity,selected_minutes/hours,
  proposed_block_minutes,planned_after_minutes,fits_capacity,
  overcommitted,excess_minutes},capacity,overcommitted,overcommit[],
  plan_id}`; estimates persist to tasks, horizon lifts to today.
  `POST /planner/rituals/evening/` `{date,completed_task_ids,
  rollover_task_ids,energy,note|free_text}` → `{review{tasks_done,
  tasks_due,planned_minutes,capacity_minutes,habits_done/total,
  spent_irr,people_touched,energy},completed_tasks[],rolled_tasks[]
  (+rolled_label),tomorrow{date,jalali,capacity},daily_page,plan_id}`.
  `GET /planner/rituals/?date=` → `{morning,evening,capacity}`.
- `POST /planner/auto-schedule/propose/` (alias `/auto-schedule/`)
  `{task_ids? (default open unblocked),from_date,to_date|horizon_days=14,
  window=personal,task_windows{},allow_split,ignore_capacity,apply}`
  → `{from_date,to_date,jalali_from/to,window,applied,proposals[]
  {task_id,title,start,end,date,jalali,minutes,window},blocks[]
  (created when applied),unscheduled[] {task_id,title,
  remaining_minutes,due_date,reason},overcommit[],
  overcommitted_days[],deadline_risks[],capacity[] (per day),
  settings}`.
- `GET /planner/deadline-risks/?date=` → `{risks[],at_risk[],
  at_risk_count}` for tasks/goals/projects; entry `{entity_type,id,
  title,deadline,jalali_deadline,days_left,
  remaining_estimate_minutes/hours,free_capacity_minutes/hours,
  deficit_minutes,deadline_at_risk,at_risk,status}`. Remaining
  estimate = estimate − completed block/actual minutes (goal/project
  = sum of open linked tasks); free capacity = Σ daily
  min(capacity−planned, free window) from date to deadline.

### Recurring, check-ins, KPI (34, 37, 41, 42)

- Recurring tasks CRUD `/planner/recurring-tasks/` (+`/{id}/`):
  write `{title,description,frequency daily|weekly|monthly|yearly,
  interval,weekdays[] (Python weekday, Sat=5),month_day,start_date,
  end_date,time_of_day "HH:MM",duration_minutes,priority,project_id,
  goal_id,is_active,generate?,generate_days?}`; read adds
  `jalali_start,next_occurrence,jalali_next_occurrence,
  last_generated_date`. List is a bare list.
  `POST /planner/recurring-tasks/generate/` and
  `.../{id}/generate/` `{from_date,to_date}` materialize occurrences
  as tasks, idempotent per template+date → `{generated,tasks[],
  occurrences[]}`. `GET .../{id}/occurrences/?from=&to=` →
  `{occurrences[] {occurrence_date,date,jalali,status,task_id,…},
  count}`.
- `POST /planner/occurrences/status/` `{source_type
  recurring_task|calendar_event,source_id,occurrence_date,
  status pending|done|skipped|cancelled,notes?}` sets one
  occurrence (done/skipped also updates the materialized task).
  `GET /planner/calendar/{id}/occurrences/?from=&to=` expands the
  RRULE (exceptions honoured) with per-occurrence status.
- `GET|POST /projects/projects/{id}/health-checkins/` — POST
  `{date|week_start,health on_track|at_risk|off_track,score? 1..5
  (default 5/3/1),note}` upserts per Jalali week; response
  `{project_id,title,check_ins[]/series[],sparkline[],latest,
  current_health}` (+`check_in` on POST).
- `GET|POST /goals/key-results/{id}/checkins/` — POST
  `{date|week_start,confidence 0..1 | confidence_band,current_value?
  (default computed),note}` upserts per Jalali week; response
  `{key_result_id,check_in?,check_ins[]/series[]/confidence_series[],
  sparkline[],latest?}`; entry `{week_start,jalali_week_start,
  confidence,confidence_band,current_value,note}`.
- Standing KPI CRUD `/goals/kpis/` (+`/{id}/`, `?area_id=` filter):
  write `{name,unit,area_id,target_value,direction
  higher_better|lower_better,source_type (KR auto-source vocabulary
  or manual),source_id,sort_order,value?,date?}`; read adds
  `{current_value,percent_of_target,on_target,status,readings[]/
  series[],sparkline[]}`. `POST /goals/kpis/{id}/readings/
  {value,date?,note?}` upserts a dated reading.

### People (48, 49)

- Contact payload/write adds `birthday_calendar
  gregorian|jalali|both` (default both), `birthday_jalali_month/day`
  (derived from Gregorian birthday when unset).
  `GET /people/person-events/?days=90&date=` → `{events[],triggers[],
  count}`: dual birthdays (next occurrence per calendar) +
  anniversary/job_change/city_change/life_event triggers (annual
  recurrence in its calendar system; one-off job/city changes stay
  triggers for 30 days); entry `{kind,event_type,contact,contact_id,
  title,date,jalali,days_until,trigger,trigger_date?,calendar_system?,
  jalali_month/day?,recurring_annual?,old_value,new_value,birthday?}`.
- `GET|POST /people/contacts/{id}/person-events/` — POST
  `{event_type birthday|anniversary|job_change|city_change|life_event,
  date|jalali_date,jalali_month/day,calendar_system,recurring_annual
  (default true for birthday/anniversary),trigger_days_before=7,
  old_value,new_value,title,description}` creates the event + unified
  calendar twin → event + `{calendar_event_id,birthday}`; GET returns
  `{contact_id,birthday{calendar,birthday,jalali_month/day,
  jalali_label,next_gregorian,next_jalali,next_occurrence,
  jalali_next_occurrence,days_until},events[],count}`.
- Contact groups: existing CRUD + single add/remove, plus bulk
  `GET|POST|DELETE /people/contact-groups/{id}/members/
  {contact_ids[]}` → `{group_id,name,members[] (ref+member_id),
  member_count,contact_ids[]}`.
  `GET /people/network-graph/` → `{nodes[] (contacts with
  cadence_status+birthday, groups with member_ids),edges[]
  (member_of, contact↔contact links, shared_context via shared
  project/goal involvement),contacts[],groups[],node_count,
  edge_count}`.

### Finance: zero-based + envelopes (50–53)

- `GET /finance/zero-based/?date=` → `{currency_code:"IRR",date,
  jalali,account_total_irr,assigned_irr,unassigned_irr
  (=ready_to_assign_irr=unassigned),is_zero_based,needs_allocation,
  over_assigned,income_this_jalali_month_irr,
  monthly_share_total_irr,envelopes[],overspent_envelopes[],
  accounts[]}`.
- `POST /finance/allocations/` `{allocations[{envelope_id,amount}],
  transaction_id? (the income),date?,note?,force?}` → 201
  `{allocated_irr,entries[],transaction_id,unassigned_before/after_irr,
  zero_based}`; total > unassigned → 400 unless `force`.
- Envelopes CRUD `/finance/envelopes/` (+`/{id}/` with `entries[]`,
  `?kind=&is_active=true`): write `{name,kind
  refill|save_by|sinking|debt_payoff,target_amount,refill_amount,
  save_by_date|jalali_save_by|jalali_year+jalali_month,monthly_share
  (override),area_id,goal_id,key_result_id (implies goal),category_id,
  initial_amount,create_funding_task=true,sort_order}`; read
  `{id,name,kind,target_amount,balance/current_amount,remaining,
  overspent_amount,percent_funded,funding_status/status
  overspent|funded|funding|unfunded,is_overspent,currency_code,
  refill_amount,save_by_date,jalali_save_by,monthly_share,
  monthly_share_override,months_remaining,area_id,goal_id,
  key_result_id,category_id,is_active,last_funding_task_month,
  funding_task? {id,title,due_date,created}}`. Sinking funds are
  `kind=sinking` (same save-by math).
- `POST /finance/envelopes/{id}/allocate/ {amount,…}` (single
  allocation), `.../spend/ {amount,date?,transaction_id?,note?}` →
  `{entry_id,envelope,is_overspent,overspent_amount,zero_based}`,
  `.../cover/ {from_envelope_id,amount? (default full overspend),
  force?}` → `{covered_irr,envelope,from_envelope,tradeoff
  {source_name,source_balance_before/after,
  source_monthly_share_before/after,source_percent_funded_after,
  estimated_delay_months,message},zero_based}` (source balance must
  cover unless `force`), `.../funding-task/ {date?,force?}` creates/
  returns this Jalali month's funding task.

### Note conversion + capture (58, 63)

- `POST /notes/{id}/convert/` (alias `/notes/notes/{id}/convert/`)
  `{target_type task|project|person|expense|event (default:
  classified),title?,date?,amount?,account_id?,project_id?,goal_id?,
  contact_id?,area_id?,archive_note=true}` → 201 `{note_id,
  target_type,converted_type,converted_id,entity (ref+prefill),
  parsed{mentions[] {title,mention_type,resolved},date,jalali_date,
  time,amount_irr,amount_raw,email,phone},note_archived}`. Mention
  resolves project/goal/contact; expense defaults to the first IRR
  account and decrements its balance; note links to the new entity
  and archives (PARA archive) by default.
- `POST /core/capture/ {text,kind?,source?}` → 201 capture item
  `{id,text,kind/suggested_kind,status,source,parsed,converted_type,
  converted_id,…}`; `GET /core/capture/?status=` bare list;
  `GET /core/capture/inbox/` → `{items[],count,rules[]}`;
  `GET /core/capture/rules/` → classification rules;
  `POST /core/capture/{id}/triage/ {action convert|dismiss|reclassify,
  target_type?,kind?,…conversion overrides}` → `{capture,action,
  converted_type?,converted_id?,entity?,parsed?}`.

### Migrations / tests (Phase 3)

New migrations: core 0006 (capacity settings, DailyPage,
CaptureItem), planner 0005 (TimeBlock title/kind + nullable task,
RecurringTask, OccurrenceStatus, DayPlan), goals 0007 (Goal horizon,
KeyResultCheckIn, StandingKPI, KPIReading), projects 0008
(ProjectHealthCheckIn), people 0007 (dual birthday + person-event
fields), finance 0008 (Envelope, EnvelopeEntry).
`makemigrations --check --dry-run` clean.

Phase 3 adds 16 tests in
`backend/modules/relations/tests/test_phase3.py` (next-week
German/open-source/personal blocks with Wednesday overcommit flagged
in advance, Germany goal deadline-at-risk, plus a contract test per
feature): **406 passed**
(`~/workspace/.pos-venv/bin/python -m pytest -q -p no:cacheprovider`).


## Phase 4 — Canvas, automation, insight (backend)

Features 24, 33, 45, 54, 59, 61, 66, 67. All paths relative to
`/api/v1`. Money is IRR decimal strings; dates stored Gregorian with
computed Jalali labels; Jalali week Saturday–Friday. Cross-module
logic: `modules/relations/application/phase4.py`, views in
`modules/relations/interfaces/api/phase4_views.py`, mounted under
each owning module's prefix.

### Defaults (stated)

- **Canvas dependency direction**: edge `source -blocks-> target`
  means source must finish before target; `dependency`/`depends_on`
  are accepted aliases and stored as `blocks`. A card is blocked
  while any incoming `blocks` predecessor is not done; a deleted
  live entity counts as done so it cannot block forever.
- **Estimate pad**: `pad = clamp(actual/estimated, 0.5, 3.0)`, shrunk
  halfway toward 1.0 below 3 samples; most specific sample wins
  (project → tag → overall). `estimate_auto_pad_enabled` (default
  true) gates application; `force=true` overrides.
- **Habit misses**: consecutive missed due days ending at the most
  recent due day; today never counts; freeze/rest/rest-weekdays are
  excused; absent records count only once tracking has started.
  Shrink halves `goal_target_value` (floor 1), or doubles `interval`
  when there is no numeric target.
- **Quiet window**: default enabled 23:00–08:00 local
  (`UserSettings.timezone`, fallback Asia/Tehran), may wrap midnight.
  Non-high-priority notifications created inside it get
  `deliver_after` = window end and `bundled=true` when the morning
  digest is enabled; they still list normally (`?deliverable=true`
  filters them out, `unread_count` reports
  `deliverable_count`/`deferred_count`). High priority is never
  deferred.
- **Plan adherence**: blocks kept 50% + tasks due done 30% + habit
  adherence 20%, weights renormalized when a part has no plan; work
  blocks excluded. `plan_adherence_enabled` (default true) disables
  the score (`enabled:false, score:null`; `?force=true` previews).
- **Rules are fixed**: 8 default rules, toggle + whitelisted config
  only, no generic builder (unknown key → 404, unknown config key →
  400). Every fired action writes a `RuleRun` with a unique
  `dedupe_key`; re-running fires 0.

### Canvas boards (24)

Models `CanvasBoard`/`BoardCard`/`BoardEdge` (relations). Cards are
live entity refs (title/status read from the entity on every read,
never copied) or free-text; one live card per entity per board.

- `GET|POST /relations/canvas/boards/` — list is bare (archived
  hidden unless `?include_archived=true`). Create accepts inline
  `cards:[{key,entity_type,entity_id,x,y,width,height,z_index,
  color,title,body}]` + `edges:[{source,target,relation_type,label}]`
  (source/target are card keys or ids) and `convert_edges:true`, so a
  strategy map saves in one call. Board: `{id,name,title,description,
  kind:strategy|project|life|custom,area_id,is_archived,viewport,
  card_count,edge_count,done_count,blocked_count,progress_percent,
  cards[],edges[],suggestions[],conversion_suggestions[]}`.
- `GET|PATCH|PUT|DELETE /relations/canvas/boards/{id}/`.
- `POST /relations/canvas/boards/{id}/save/` — bulk save
  `{name?,viewport?,cards:[{id,x,y,…}|new card],edges:[…],
  convert_edges?}` → board + `saved:true`. **Every board read/save
  response carries `suggestions`**: edges between two live cards not
  yet converted, each `{edge_id,relation_type,label,source,target
  (entity refs),message,action{type:convert_edge,method,endpoint}}`.
- `POST /relations/canvas/boards/{id}/convert-edges/` — convert all
  convertible edges → `{converted[],skipped[],converted_count,board}`
  (blocks cycles are skipped with the error, not fatal).
- Cards: `GET|POST /relations/canvas/boards/{id}/cards/`,
  `GET|PATCH|PUT|DELETE …/cards/{card_id}/`, flat aliases
  `/relations/canvas/cards/{id}/`. Card: `{id,board_id,entity_type,
  entity_id,is_live,entity_deleted,title,subtitle,body,x,y,width,
  height,z_index,color,collapsed,position,size,is_done,done,
  is_blocked,blocked_by[card_ids],depends_on[],frees[]/next_cards[],
  live{entity,status,…per-type fields},entity,status,metadata}`.
  Duplicate live entity on a board → 409; unknown entity → 404.
- `POST …/cards/{card_id}/complete/` (flat alias too) — completes the
  live entity (task→done+logbook, project/goal/milestone→completed
  (+ project notes auto-archive), project_node→done, note→archived,
  habit→today's record completed, free-text→`metadata.done`) →
  `{card,board,freed_next[cards],freed[ids],notifications[]}`.
  Cards whose last predecessor just finished are freed and notified
  (`kind=canvas`, dedupe per board+card+predecessor set, direct
  action `open_card`).
- Edges: `GET|POST /relations/canvas/boards/{id}/edges/`,
  `GET|PATCH|PUT|DELETE …/edges/{edge_id}/`, flat aliases
  `/relations/canvas/edges/{id}/`. Edge: `{id,board_id,
  source_card_id,target_card_id,source,target,label,relation_type,
  link_id,converted,convertible,metadata}`; create is idempotent per
  (board,source,target,relation) and returns `suggestions`;
  `convert:true` converts immediately.
- `POST …/edges/{edge_id}/convert/ {relation_type?}` — creates the
  real typed `Link` (cycle-checked for `blocks` → 409) →
  `{edge,link,link_id,created,converted}`. Free-text ends → 400.
  Boards are also a linkable entity type (`board`/`canvas_board`).

### Estimate bias + auto pad (33)

- `GET /planner/estimate-bias/?project_id=&tag_id=&from=&to=`
  (aliases `/analytics/estimate-bias/`, `/relations/estimate-bias/`)
  → `{overall,by_project[]/projects[],by_tag[]/tags[],tasks[≤100],
  auto_pad_enabled,method,from,to}`. Stats: `{sample_count,
  estimated_minutes,actual_minutes,bias_ratio,bias_percent,
  mean_ratio,median_ratio,pad_factor,suggested_pad_factor,
  confidence:none|low|medium|high,direction:
  underestimate|overestimate|accurate}`. Sample = done tasks with an
  estimate and an actual (`actual_duration` or summed time entries).
- `POST|GET /planner/estimate-pad/ {estimate_minutes,project_id?,
  tag_id?,task_id?,force?}` (aliases under analytics/relations) →
  `{estimate_minutes,original_minutes,pad_factor,padded_minutes,
  padded_estimate_minutes,based_on:project|tag|overall,sample_count,
  bias_ratio,bias_percent,confidence,direction,auto_pad_enabled,
  applied,project_id,tag_id,task_id}`.

### Habit shrink (45)

- `GET /habits/habits/{id}/shrink-suggestion/?date=` →
  `{habit_id,title,suggested,has_suggestion,consecutive_misses,
  miss_dates[],last_miss_date,threshold:3,dismissed,dismissed_until,
  current_target_value,suggested_target_value,goal_type,
  current_interval,suggested_interval,strength,message,action}`.
- `GET /habits/shrink-suggestions/` → `{suggestions[],all[],count}`.
- `POST /habits/habits/{id}/shrink-suggestion/apply/
  {suggested_target_value?}` → `{applied,habit_id,
  goal_target_value,interval,suggestion}`.
- `POST …/shrink-suggestion/dismiss/ {days=14}` → `{dismissed,
  habit_id,dismissed_until,suggestion}` (persisted
  `Habit.shrink_dismissed_until`).

### Age of Money, Sankey, treemap (54)

- `GET /finance/age-of-money/?from=&to=` (aliases
  `/analytics/age-of-money/`, `/analytics/charts/age-of-money-rial/`;
  the phase-2 `/analytics/charts/age-of-money/` is unchanged) →
  `{currency_code:"IRR",average_age_days,age_of_money_days,
  unspent_amount,unspent_average_age_days,buffer_days,
  average_daily_spend_irr,spent_in_window_irr,points[]/series[]
  {date,jalali,transaction_id,amount,age_days},from,to,jalali_to,
  interpretation,method}`. FIFO income lots, IRR only; buffer =
  unspent lots ÷ 90-day average daily spend.
- `GET /finance/sankey/?from=&to=` (default last 90 days; aliases
  `/analytics/sankey/`, `/analytics/charts/sankey/`) → `{nodes[]
  {id,name,label,layer:0|1|2,kind,value,inflow,outflow},links[]
  {source,target,source_index,target_index,value,amount},
  total_income_irr,total_expense_irr,total_allocated_irr,
  unassigned_irr,envelopes[],jalali_from/to,method}`. Layers:
  income by category → envelopes by allocation entries in period
  (scaled to income when allocations exceed it) + «تخصیص‌نیافته» →
  category spend + remainder/savings sinks; every Rial of income is
  accounted for exactly once.
- `GET /finance/treemap/?group_by=project|area|category&from=&to=`
  (aliases under analytics) → `{name:"خرج",value,total_irr,
  children[]/groups[] {id,name,label,value,amount,percent,count,
  children[] (category breakdown)},group_by,jalali_from/to}`.
  Area attribution: project area → goal area → «بدون حوزه».

### Rule engine (59)

8 fixed rules: `task_done_kr_log` (done task → +1 to its linked
manual KR or the goal's only manual KR; auto-sourced KRs log a
computed snapshot), `envelope_overspend_review` (negative envelope →
Today review task, once per Jalali month), `contact_cadence_today`
(overdue cadence → Today task with open-promise context),
`habit_shrink_suggestion` (≥3 misses → notification with apply
action; config `miss_threshold`), `project_complete_archive_notes`,
`deadline_near_notification` (config `task_days=3,goal_days=7,
project_days=7,milestone_days=7`; ≤1 day left = high priority),
`canvas_next_freed`, `estimate_bias_alert` (config
`bias_threshold=1.3,min_samples=3`; once per Jalali month).

- `GET /relations/rules/` → `{rules[],count,note}`; rule:
  `{key,id,name,title,description,trigger,action,enabled,config,
  last_run_at,run_count,last_run}`. Rules seed lazily per owner.
- `GET|PATCH|PUT /relations/rules/{key}/` (`{enabled?,config?}`),
  `POST /relations/rules/{key}/toggle/ {enabled?}`.
- `POST /relations/rules/run/ {rule_keys?,date?}` and
  `POST /relations/rules/{key}/run/ {date?}` → `{date,jalali,
  results[]/rules[] {key,enabled,evaluated,fired,skipped,actions[],
  status,last_run_at},total_fired,total_evaluated}`. **Idempotent**:
  a second run fires 0 and repeats no side effect.
- `GET /relations/rules/runs/?rule_key=&limit=` → `{runs[],count}`;
  run: `{id,rule_key,dedupe_key,status,entity_type,entity_id,
  detail,result,created_at}`.
- Celery: `run_rules` beat 07:30/13:30/19:30, `morning_digest`
  08:05 (Asia/Tehran); both idempotent, materialize via
  `seed_periodic_tasks` as before.

### Notification intelligence (61)

- Notification payload adds `priority:low|normal|high,deliver_after,
  is_deferred,bundled,digest_date,context,action,dedupe_key`.
  `context` = entity/kind/date facts; `action` = direct action
  `{type,label,method,endpoint,url,entity_type,entity_id}` derived
  per entity type (task→complete, habit→complete, contact→open,
  envelope→cover, board→open, …) unless the producer supplies one;
  legacy rows derive both on read. New kinds: `rule,canvas,digest,
  estimate,habit_shrink,plan`.
- List filters add `priority`, `bundled`, `deliverable`;
  `GET /notifications/unread_count/` → `{unread_count,
  deliverable_count,deferred_count}`.
- `GET|PATCH|PUT|POST /notifications/settings/` → `{quiet_hours_
  enabled,quiet_start,quiet_end,morning_digest_enabled,
  morning_digest_time,timezone,in_quiet_window,deliver_after}`.
  The same fields (plus `estimate_auto_pad_enabled`,
  `plan_adherence_enabled`) are on `GET|PATCH /core/settings/me/`.
- `GET /notifications/digest/?date=` → preview `{date,jalali,
  settings,total,bundled_count,deferred_count,groups[{kind,count,
  items[]}],items[]}` (unread, digest rows excluded).
- `POST /notifications/digest/generate/ {date?,force?}` — bundles
  unread into one `kind=digest` notification, stamps items
  `bundled+digest_date` (not read), idempotent per day →
  `{generated,created,digest,date,jalali,total,groups,items}` or
  `{generated:false,reason:digest_disabled|nothing_to_bundle}`.

### DailySummary correlation + heatmap (66)

- `GET /analytics/daily-summary/correlation/?days=90&habit_id=&to=`
  (aliases `/analytics/correlation/`,
  `/relations/daily-correlation/`) → `{from,to,jalali_from/to,days,
  habit_id,cards[]/correlations[],series[],method}`. Card:
  `{key,title,x,x_label,y,y_label,correlation,strength:
  strong|moderate|weak|none|insufficient_data,direction,
  sample_days,insight,points[{date,jalali_label,x,y}]}`. Cards:
  German adherence vs evening block minutes (habit by `habit_id`,
  else title match آلمانی/German/Deutsch, else overall habit score),
  habit score vs tasks done, focus vs tasks done, energy vs spend,
  people touched vs energy. Pearson; days missing either metric are
  excluded per card. `series` rows carry the bulk-aggregated daily
  metrics (tasks, focus/block/evening minutes, habit score, German
  adherence, spent/income IRR, people, energy).
- `GET /analytics/heatmap/?jalali_year=1405&metric=habit_score`
  (aliases `/analytics/daily-summary/heatmap/`,
  `/relations/heatmap/`) → `{jalali_year,year_jalali,metric,
  start_date,end_date,max_value,total,active_days,cells[]/days[]
  {date,jalali,jalali_label,jalali_year/month/day,weekday_index
  (0=Sat),value,level:0-4,is_future},months[12]{month,month_name,
  days,total,average,active_days,cells[]}}`. Metrics:
  `tasks_completed,habit_score,habit_completions,focus_minutes,
  block_minutes,evening_block_minutes,spent_irr,income_irr,
  people_touched,energy,german_adherence`.

### Plan adherence (67)

- `GET /analytics/plan-adherence/?date=&weeks=8&force=` (aliases
  `/planner/plan-adherence/`, `/relations/plan-adherence/`) →
  `{enabled,score,current/week,week_start,week_end,
  jalali_week_start,trend[]/weeks[],sparkline[],
  delta_vs_previous_average,method}`; week: `{week_start,week_end,
  jalali_week_start/end,score,planned_block_minutes,
  kept_block_minutes,block_adherence,tasks_due,tasks_done,
  task_adherence,habits_scheduled,habits_done,habit_adherence,
  parts[{key,weight,value}]}`. Score is adherence, not raw counts;
  a week with no plan scores `null`.
- `GET|POST|PATCH /analytics/plan-adherence/settings/ {enabled}`
  (alias under planner) → `{enabled,plan_adherence_enabled}`; also
  writable via core settings.

### Migrations / tests (Phase 4)

New migrations: relations 0003 (CanvasBoard, BoardCard, BoardEdge,
AutomationRule, RuleRun), core 0007 (estimate/quiet/digest/adherence
settings), notifications 0003 (priority, deliver_after, bundled,
digest_date, context, action, new kinds), habits 0005
(shrink_dismissed_until). `makemigrations --check --dry-run` clean.

Phase 4 adds 8 tests in
`backend/modules/relations/tests/test_phase4.py` (canvas migration
path anabin→resume→apply→interview with dependency edges, conversion
suggestion + real Link, completing a card frees the next +
notification; rules fire idempotently with every effect landing
once; estimate bias/pad, habit shrink, Age of Money/Sankey/treemap,
quiet window + digest, German-vs-evening correlation + Jalali
heatmap, plan-adherence score/trend/disable) and updates the
notifications unread-count test to the expanded payload:
**414 passed**
(`~/workspace/.pos-venv/bin/python -m pytest -q -p no:cacheprovider`).

## Phase 5 — AI agent + voice (backend)

Features 62, 64. Defaults (stated): **LLM/STT stay local rule-based
behind provider boundaries, no keys** (`AI_PROVIDER=local`,
`VOICE_STT_PROVIDER` unset = honest `pending`); local deployment.

### Day plan (62)

- `POST /ai/day-plan/ {date?}` → 201 proposal, nothing created:
  `{id,date,status:proposed,mode:"local_rule_based",items[],blocks[]
  (timed only),unscheduled[],constraints{timezone,awake_windows
  (default 08:00–01:00),work_windows (default Sat–Wed 09:00–18:00
  from settings),personal_windows,is_work_day,capacity_minutes},
  capacity,narrative,warnings[]}`. Task placement reuses the phase-3
  scheduler (deadline order, daily capacity, awake-minus-work
  windows, existing blocks/events avoided); due habits and fixed
  events ride along as items; every block cites its task.
- `POST /ai/day-plan/{id}/accept/ {items?|blocks?}` → tweaked list
  wins (drop/move/resize/add titled blocks); materializes real
  planner `TimeBlock`s (work block idempotent per day), returns
  `{status:accepted,created_blocks[],created_count}`.
  `POST /ai/day-plan/accept/ {date,blocks}` is the frontend shape
  (latest proposal for the date). `POST /ai/day-plan/{id}/reject/`
  is a no-op. Double-accept → 400.
- `GET /ai/day-plan/?date=` lists proposals.

### Weekly review + Q&A with citations (62)

- `POST|GET /ai/weekly-review/ {week_start?|date?}` → Saturday-week
  narrative over real data (tasks done/overdue/due next, block
  minutes kept, habit completions/streaks, goal rollups, income/
  expenses) with `entity_refs`/`citations` (real refs),
  `sections[{title,body,citations}]`, `tasks_done`, `spent_irr`.
  `GET ?list=1` returns history.
- `POST /ai/ask/ {question}` → `{answer,data,citations[],provider,
  model}`; conversation messages carry the same citations. Answers
  append `[n] type: title` footnotes. Graph questions ("what is X
  related to?", «مرتبط») and questions naming a real entity answer
  from the relations graph + rollups with citations for both ends.

### Approvals with a real executor (62)

- `POST /ai/approvals/ {action_type,title,description?,payload?,
  conversation_id?}` proposes; `POST /ai/approvals/{id}/approve/`
  **executes in the same transaction** and records
  `executed_at`/`execution_result`; failure rolls back and the
  approval stays pending. Reject is a domain no-op. Both write audit
  `ActivityEvent`s (`ai_approval_executed`/`ai_approval_rejected`).
- Supported `action_type`s (owner-scoped payloads): `create_task`
  `{title,priority?,due_date?,estimated_minutes?,project_id?,
  goal_id?}`, `create_block`/`create_time_block` `{task_id?|title,
  start,end,kind?}`, `create_note` `{title,content?}`, `create_link`
  `{source_type,source_id,target_type,target_id,relation_type?}`,
  `complete_task` `{task_id}`, `create_event` `{title,start,end}`.
  Unknown types → 400 at approve time, never silently "approved".

### Voice → linked entity (64)

- `POST /voice/transcriptions/{id}/create-entity/ {kind?,text?}` and
  `.../link/ {entity_type,entity_id}` (existing note/task) create/
  attach the entity and link it by FK (`created_note`/`created_task`)
  **and** a relations Link (`transcription -mentions-> entity`), so
  backlinks/graph see it. Serializer exposes `linked_entity`,
  `interpreted`, `linked_at`. Duplicate creation → 400.
- `POST /voice/commands/interpret/ {text}` stays preview-only;
  `{execute:true,kind?,transcription_id?}` creates for real.
  `POST /voice/commands/confirm/` (frontend) always executes and
  honours `{intent,entities,transcription_id}`.
- STT honesty: a `pending` transcription has no text; create-entity
  without supplied `text` → 400 explaining the provider boundary.
  `PATCH /voice/transcriptions/{id}/ {text}` is manual correction.

## Phase 6 — Publishability + hardening (backend)

Features 68, 69. Defaults (stated): local deployment;
publishability = export + hardening basics.

### Export + backup/restore (68)

- `GET /core/export/` → full JSON (`personal-os-export-v1`): every
  owner-scoped row across all modules, profile without password,
  counts; `?format=csv` = one CSV across modules
  (`__module/__model` + union columns); `?download=1` sets filename.
- `GET /core/export/{module}.csv` per-module CSV;
  `GET /core/export/{module}/{model}.csv` single model. Unknown
  module/model → 404. Secrets (password, token hashes, session keys)
  are never exported; other users' rows never included.
- Backup (DB-level): `python manage.py backup_data --output
  backups/personal-os.json` writes a fixture + `.manifest.json`
  (counts, SHA-256). Restore: `python manage.py restore_data
  --input backups/personal-os.json` verifies the checksum, then
  loads (migrate first on a fresh install). Round-trip + tamper
  refusal are tested. `GET /core/backup-status/` reports the honest
  manual status + commands (no fake scheduler).

### Read-only board share links (68)

- `POST /relations/canvas/boards/{id}/shares/ {label?,
  expires_at?|expires_in_days?}` → 201 with raw `token`/`url` shown
  **once** (only its SHA-256 hash is stored). `GET .../shares/`
  lists without tokens. `DELETE .../shares/{share_id}/` (or
  `DELETE /relations/share-links/{id}/`, `POST .../revoke/`) revokes.
- `GET /relations/canvas/shared/{token}/` (alias
  `/relations/shared/boards/{token}/`) is public read-only live
  board payload (`{board,read_only:true,shared:true}`); writes → 405;
  revoked/expired/unknown → 404. Access count/last-access tracked.

### Hardening (69)

- **HttpOnly refresh cookie**: login/refresh set `refresh_token`
  cookie (`HttpOnly`, `SameSite=Lax`, path `/api/v1/`,
  `REFRESH_COOKIE_SECURE` env for HTTPS). Refresh accepts the cookie
  when the body is empty (`POST /identity/auth/token/refresh/` or
  `.../refresh-cookie/`); bearer body flow unchanged.
  `POST /identity/auth/logout/` (alias `auth/token/blacklist/`,
  `/api/v1/auth/token/blacklist/`) blacklists + clears the cookie.
- **Security headers** always on: `X-Content-Type-Options: nosniff`,
  `X-Frame-Options: DENY`, `Referrer-Policy: same-origin`, COOP
  same-origin; `SECURE_SSL_REDIRECT`/`SECURE_HSTS_SECONDS` env-driven
  for HTTPS. Session/CSRF cookies HttpOnly + SameSite=Lax.
- **Secrets check**: `python manage.py check_secrets [--strict]`
  warns (never prints values) on dev-default `SECRET_KEY`/
  `JWT_SECRET_KEY`, DEBUG, `ALLOWED_HOSTS=*`, CORS-all, MinIO
  defaults, missing email password, insecure cookie/SSL flags.
  `GET /core/security-status/` exposes the same posture + active
  sessions to the owner.

### Run / backup (local)

```bash
cd backend
python manage.py migrate
python manage.py check_secrets          # fix errors before exposing
python manage.py runserver 127.0.0.1:8000
# optional workers: celery -A config worker -l info ; celery -A config beat -l info
python manage.py backup_data --output backups/personal-os-$(date +%F).json
python manage.py restore_data --input backups/personal-os-YYYY-MM-DD.json
```

Keep the backup file and its `.manifest.json` together; test-restore
into a scratch database before trusting a backup. Set real
`SECRET_KEY`/`JWT_SECRET_KEY` in `.env`; behind HTTPS also
`DEBUG=false`, `REFRESH_COOKIE_SECURE=true`,
`SECURE_SSL_REDIRECT=true`, `SECURE_HSTS_SECONDS=31536000`, pinned
`ALLOWED_HOSTS`/`CORS_ALLOWED_ORIGINS`, then `check_secrets --strict`.

## Integration reconcile — frontend path aliases

Every `ApiPaths` path in the Flutter client's `env.dart` resolves to
a backend route (asserted by
`backend/modules/relations/tests/test_aliases.py`, which parses
env.dart when the frontend tree is present and also covers the older
spellings). Canonical routes are unchanged; aliases added:
`/relations/boards/...` = canvas boards, `/core/rules/{uuid-or-key}/`
(+toggle/run/run-log) = relations rules, `/habits/suggestions/
{habit_id}/accept|dismiss/` = shrink suggestions,
`/analytics/adherence/` + `/analytics/year-heatmap/` + `/analytics/`
root, `/planner/capacity/`, `/planner/ritual/morning|evening/`,
`/planner/schedule-proposal/` (GET proposal, POST accept/reject),
`/core/inbox/` (+`{id}/`, `{id}/triage/` with `action=classify`),
`/core/standing-kpis/`, `/core/settings/` root, `/identity/sessions/`
list, finance roots (slash + no-slash), `/finance/reports/` index,
`/finance/cashflow-series|net-worth|spend-by-category|
spend-by-project/` = analytics charts, `/finance/unassigned/`,
goals/habits roots, `/goals/key-results/{id}/check-ins/`.

### Migrations / tests (Phase 5+6)

New migrations: ai 0002 (approval execution fields, DayPlanProposal,
WeeklyReview), voice 0002 (linked entity fields), relations 0004
(BoardShareLink). `makemigrations --check --dry-run` clean.
Phase 5+6 add 16 tests (`ai/tests/test_phase5.py`,
`relations/tests/test_phase6.py`, `relations/tests/test_aliases.py`):
**430 passed** (414 + 16).
