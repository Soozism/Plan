# Personal OS — Radical UI/UX Redesign Specification

**Version:** 1.0 · 2026-12-24 · Research + design spec only (no code in this document's task)
**Product:** Personal OS — Flutter web, fa (RTL) + en (LTR), Jalali calendar in *all* locales, Rial (IRR) in *all* locales
**Modules in scope:** Dashboard/Today, Areas (user-created only, never hardcoded), Projects + Project Hub (9 tabs), Goals, Planner (tasks / calendar / Gantt / kanban / week board), Habits (heatmap), People, Finance, Notes, Canvas, Analytics, AI/Voice, Settings
**Design language name:** **دفترِ شب — Daftar-e Shab ("The Night Ledger")**

> **Why the previous pass felt negligible:** it almost certainly recolored Material defaults — same AppBar, same cards, same density, same hierarchy, new seed color. Premium products do not feel premium because of a palette swap. They feel premium because *the frame, the density, the typography, the motion, and the primary interaction* all changed at once. This spec therefore changes the shell first, the hero second, and the component grammar third — in that order — so the transformation is visible in the first screenshot, not the fiftieth.

---

## 0. Executive summary — the five moves that create the "wow"

1. **The Room, not the Admin Panel (Arc move).** The app window becomes a *room*: a dimmer sidebar wall, and the content floats on it as one large sheet with 10px outer margin, 20px radius, hairline border. No AppBar. No elevation shadows on data. This single move kills the "generic Material admin" read instantly.
2. **Editorial Today hero (Things/Sunsama move).** Dashboard opens like a journal page, not a KPI grid: huge Jalali date, one-line intention, a vertical "saffron thread" timeline of now → next → later. Numbers serve the day; the day is not a row of stat cards.
3. **One accent, jewel threads (Linear restraint, Persian identity).** Near-monochrome ink/paper surfaces; a single deep-teal accent for selection/primary/focus; saffron used *only* as a thread (today line, now-marker, streak flame-equivalent). Area colors are muted jewel tones used as 3px threads/dots, never as filled rainbow cards.
4. **Keyboard-first spine (Linear/Raycast/Things move).** `Ctrl/Cmd+K` command palette is the primary navigation and creation surface; `C` creates, `G then …` navigates, `J/K` moves in lists, every hover reveals its shortcut. Mouse remains fully supported; keyboard becomes faster.
5. **Motion with physics, feedback in <100ms (Raycast/Arc move).** Optimistic updates everywhere reversible, skeleton shapes instead of spinners, 120–240ms ease-out transitions, scale 0.98 on press, shared-element-ish fade/slide between list → hub. Nothing decorative; everything explains a state change.

Everything else in this document is the system that makes those five moves consistent across 13 modules, two directions, and two themes.

---

## 1. How top professional UX designers actually work — end-to-end workflow

The labels differ by team; the sequence does not. Mature processes run discovery → research → define → IA/flows → wireframes → visual design + design system → prototype → test → handoff/QA → measure/iterate, with a reviewable deliverable ending each stage [1][2][3]. Below is that workflow, translated into what each stage means *for Personal OS specifically* (single power user, sooz; builder = Muse; constraint = Flutter web, RTL/Jalali/Rial non-negotiables).

| # | Stage | Core question | Deliverable (reviewable) | Applied to Personal OS |
|---|-------|---------------|--------------------------|------------------------|
| 1 | **Discovery & alignment** | What are we solving, for whom, how will we know it worked? | Brief: problem, user, constraints, success metrics, out-of-scope list [1][3] | Problem: "modules exist but feel like undifferentiated lists; previous UX pass was invisible." Success = sooz opens Today every morning and plans the day in <2 min; visual verdict "mind-blowing", not "slightly nicer". Out of scope: backend schema, new modules. |
| 2 | **User research** | Who is the user and what do they actually do? | Interview/observation notes, competitor audit [1] | n=1 research is legitimate here: sooz's stated routine (work Sat–Wed 09:00–18:00, awake 08:00–01:00, German, university, gym, open source, projects), Persian-first, keyboard-capable developer. Competitor audit = §2 benchmark. |
| 3 | **Define — JTBD** | What progress is the user hiring this for? | Job statements, prioritized problems [1][4] | JTBD: people hire solutions to make progress in a situation, across functional/emotional/social dimensions; write it as "When [situation], I want [motivation], so I can [outcome]" [4][5]. See job statements below. |
| 4 | **Information architecture** | How is it organized and labeled? | Sitemap/app map, navigation model, content model [1][2] | Three-level IA: **Day** (Today/Planner) → **Life** (Areas → Projects/Goals/Habits/People/Finance) → **Mind** (Notes/Canvas/Analytics/AI). Areas are user-created containers, never a hardcoded taxonomy. |
| 5 | **User flows** | How does the user move through each key task, including branches? | Flow diagrams per top task, state inventory [2][3] | Top flows: morning plan, capture task, weekly review, project check-in, log expense, log habit, ask AI. Each flow drawn with empty/error/offline branches — the states nobody demos are where products break [6]. |
| 6 | **Wireframing (lo-fi)** | Does the structure work before styling distracts? | Grayscale wireframes of core screens [2] | Wireframe = this spec's layout sections (§7) as ASCII/structural descriptions. Review structure with sooz before pixels. |
| 7 | **Visual direction / art direction** | What should it *feel* like, distinctively? | Direction board + 2–3 sample screens [3] | Daftar-e Shab (§4). Sample screens to approve first: Today hero, Project Hub header, Kanban. If these three don't wow, stop and redirect — do not build 13 modules on a weak direction. |
| 8 | **Design system & tokens** | What are the reusable decisions? | Token set (color/type/spacing/radius/motion), component library with all states [1][2] | §5 tokens + §7 component grammar. A design system is "a complete set of standards for managing design at scale through reusable components and patterns" (NN/g, via [2]). Tokens are named design decisions stored as data and compiled into code [7] — in Flutter: one `ThemeExtension` + `ColorScheme`/`TextTheme` mapping (§10). |
| 9 | **High-fidelity UI design** | Is it clear, on-brand, buildable — in every state? | Hi-fi screens, all states, responsive variants [1] | Every screen spec'd in §7 with empty/loading/error/overflow variants. No screen is "done" with only its happy path [6]. |
| 10 | **Prototyping** | Can the flow be *felt* before it's built? | Clickable prototype of top flows [1][2] | For a Flutter build, the cheapest true prototype is a vertical slice: shell + Today + palette with real data. Motion and density cannot be judged from static frames. |
| 11 | **Heuristic evaluation** | What usability problems can experts find without users? | Findings list: location, heuristic, severity 0–4, fix [8][9] | Nielsen's 10 heuristics (1994): visibility of status; match real world; user control/freedom (undo); consistency; error prevention; recognition over recall; flexibility/efficiency; aesthetic minimalism; error recovery; help [8][9]. 3–5 evaluators find ~75% of problems; severity = frequency × impact × persistence [8]. Checklist in §9.1. |
| 12 | **Accessibility audit (WCAG 2.2 AA)** | Can everyone perceive/operate it? | Contrast table, focus order, target sizes, reduced-motion behavior [7][10] | AA floors: 4.5:1 normal text, 3:1 large text & UI components/focus; visible focus; ≥24×24px targets (44px comfortable); color never the only signal; respect reduced motion [7][10][11]. §9.2. |
| 13 | **Design QA & handoff** | Can engineering build it exactly, and who verifies? | Handoff pack: frames per state, component/token references, copy, motion specs, acceptance criteria, QA owner [6][12] | Handoff is a conversation, not a file drop: walk flows, states (empty/loading/error/offline), responsive, a11y, copy, analytics, edge cases; definition of done includes design review of the build [12]. §9.3 checklist is the gate. |
| 14 | **Metrics & iteration** | Did it work? What next? | Baseline → ship → compare, using HEART Goals–Signals–Metrics [12] | Google HEART: Happiness, Engagement, Adoption, Retention, Task success [12]. Single-user adaptation in §9.4. Iterate on evidence, not taste cycles. |

### 1.1 JTBD job statements for Personal OS (stage 3 output)

- **Morning:** "When I sit down at 08:00, I want to see today's commitments, my one intention, and what's next in one glance, so I can start without re-planning my life." *(Functional: plan; Emotional: calm control; Social: be someone who runs their day.)*
- **Capture:** "When something crosses my mind at work, I want to capture it in <5 seconds from anywhere, so it stops occupying my head." → command palette / quick capture is a first-class surface, not a FAB afterthought.
- **Project momentum:** "When I open a project in the evening block, I want its state, next action, and related everything in one hub, so I resume in seconds, not archaeology."
- **Weekly review:** "When the week ends, I want areas/goals/habits/finance rolled up honestly, so I can adjust next week instead of guessing."
- **Money:** "When I spend, I want logging in Rial to be faster than forgetting, and the month picture to be readable at a glance."
- **Germany trajectory (context job):** "When I doubt progress, I want evidence — streaks, shipped work, German sessions — so motivation is data, not mood."

### 1.2 Principles derived from the workflow (design constitution)

1. **Structure before style, style before screens, system before scale.** Never decorate an unvalidated flow; never build screen 13 on tokens screen 1 hasn't proven.
2. **Every state is a design deliverable.** Empty/loading/error/offline/overflow/permission are designed, not improvised by engineering [6][12].
3. **Speed is a design material.** <100ms perceived response, optimistic UI for reversible actions, skeletons matching real layout [13][14].
4. **Restraint is the premium signal.** One accent, hairlines over shadows, chrome recedes, content advances [13][15].
5. **Keyboard is a peer input, not an accessibility afterthought.** Every click action has a key equivalent; shortcuts are discoverable in tooltips/menus [13][15].
6. **Persian-first is a feature, not a localization.** RTL, Jalali, Rial, Saturday-start week, Vazirmatn typography are the *default* design conditions; en/LTR must survive them, not the reverse.

---

## 2. Benchmark pattern analysis — what makes the reference products feel premium

Sources: Linear design breakdowns [13][15][16], Things 3 keyboard/Type Travel analysis [17], planner/calendar comparisons [18][19], LifeOS design-research compilation with per-app hex/px observations [20], developer-tool UX synthesis [14][21], Notion design analyses [22][23][24].

| Product | Signature premium patterns (specific) | Density / type | Color discipline | Keyboard / palette | Steal for Personal OS | Do NOT copy |
|---|---|---|---|---|---|---|
| **Linear** | Sidebar dimmer than canvas, content brighter; 1px hairline borders instead of shadows; optimistic UI, no spinners; hover reveals actions + shortcuts; grouped lists with sticky group headers; in-place editing | ~13px UI text, ~32px rows, 4px spacing grid, Inter, tight tracking on headings [13][15][16] | Near-monochrome greys (text/icons at 40–60% for secondary), single indigo accent for selection/CTA/focus [13][16] | `Cmd+K` palette as spine; single-key `C` create; `G then …` navigation; `J/K` lists; Esc closes everything [13][15] | Dimmer sidebar + brighter sheet; hairlines; 32–36px rows in planner; palette spine; shortcut-in-tooltip; optimistic everything | Dark-only identity; purple accent (generic SaaS now); density so tight it hurts fa readability (Vazirmatn needs +1px vs Inter) |
| **Things 3** | Editorial calm: huge whitespace, one focal list, inline task expansion animation, Magic Plus creation, Areas→Projects→Tasks hierarchy, Today view that "makes sense" [17][18] | Spacious: ~44px rows, 15–17px body, content column ~720px max [20] | White/paper canvas, one blue accent, color only in project dots/tags | Full keyboard control incl. popovers; Type Travel = just start typing to search anywhere; natural-language date entry [17] | Today as editorial page; inline expand instead of modal for task edit; Areas hierarchy; type-to-search; generous reading column for Notes | Apple-only gestures; hiding power features so deep a web user can't discover them |
| **Notion** | Content *is* the interface; block model = one interaction language for everything; hover-only chrome (drag handle, `+`); `/` slash menu solves discoverability without toolbars; same data, many views (table/board/timeline/calendar) [22][23] | Document hierarchy: title 32, H1 24, H2 20, body 16; sidebar rows ~28px [22][24] | Warm neutrals (`#37352F` ink, `#F7F7F5` sidebar), muted pastel tints, almost no CTA color [22][23] | `/` command menu; `Cmd+K` search; sidebar tree with disclosure triangles [23] | Hover-reveal row actions; warm neutrals (our paper/ink); one entity → many views (planner!); slash menu in Notes; page icon/emoji as visual index for Areas/Projects | Infinite flexibility = no opinion; Personal OS must be opinionated (rituals > blank canvas) |
| **Arc** | Sidebar as a *room*: content sheet floats with margin + radius inside a colored frame; Spaces = context switching with color identity; Command Bar replaces address bar; animation discipline — most things don't animate [14][20][21] | Vertical sidebar ~200–240px, collapsible; chrome text small, content full-size | User-themable frame color; chrome muted so content carries color [20][21] | `Cmd+T` universal command bar [14] | **The Room shell** (§7.1); Area = Space-like context tint in sidebar frame (subtle); chromeless focus mode for Canvas/Notes | Browser metaphors; playful color morphing that would fight a finance screen |
| **Raycast** | The whole app *is* a command palette; search-as-you-type primary; bottom action bar with visible shortcuts; colored icon tiles per command; fast/simple/delightful as stated principles [14][20][21] | 36px rows, 14px primary / 11px secondary, 750px floating window [20] | Dark translucent surface, one coral accent, vibrant per-command tiles [20] | Everything keyboard; per-command hotkeys shown right-aligned in row [20] | Palette anatomy (§7.10): grouped results, right-aligned shortcut hints, action footer; AI inside the same bar, not a separate chat silo | Launcher-only model; Personal OS also needs persistent spatial views (calendar/Gantt) |
| **Sunsama** | Opinionated daily-planning *ritual*: guided morning flow, time-blocking, daily intention, evening shutdown; warm journal palette; day-column board with per-day time totals [18][20] | 14–15px Inter, day columns ~280px, cards 10px radius, soft shadow [20] | Warm whites `#FAF9F7`, teal + peach accents — journal, not dashboard [20] | Ritual flow keyboard-advanceable | **Morning ritual + intention + shutdown** on Today; warm paper palette direction; week board day totals (planned hours vs capacity) | Subscription-tool integrations; ritual so rigid it blocks a quick check |
| **Amie** | Calendar-first joy: todos live *on* the calendar as time commitments; contacts/people woven into the week; small delightful animations without losing function [18][19] | Calendar grid primary, tasks as event-like blocks | Friendly saturated event tints at low opacity | Quick scheduling from keyboard | Tasks-as-time-blocks in calendar; People surfaced contextually (birthdays, last-contact) inside Today/week, not only in a People module | Emoji-reaction playfulness in finance/goals contexts |
| **Cron / Notion Calendar** | Keyboard-first calendar: clean week grid, instant event creation, natural-language jump-to-date, today line in red, event cells as 8% tints of vibrant accents, tabular numerals [19][20] | 12–13px event titles, 11px hour labels, 220px calendar-toggle sidebar [20] | Dark `#1C1C1E` / white; accent tints at ~8% opacity [20] | `Cmd+K` jump to date with natural language [20] | Jalali week grid grammar (§7.6): tint-not-fill events, saffron now-line (our red-line equivalent), tabular time, mini-month + calendar toggles | Gregorian assumptions; red today-line (saffron thread is ours) |
| **Height** | (Team task manager) spreadsheet-grade density with consumer polish: grouped/filterable lists, custom fields without clutter, fast inline editing, chat-in-task context | Dense rows, small metadata chips | Neutral canvas, status colors semantic only | Palette + shortcuts for status/assign | Project Hub task table: group by status, inline edit, filter chips row; metadata as quiet chips, not colored badges | Team-collaboration chrome (assignees/mentions) a solo OS doesn't need |
| **Craft** | Document beauty: typographic confidence, large purposeful headings, cards/blocks with soft depth, color used as document identity, delightful page transitions | Editorial scale, generous line-height | Rich but harmonious document palettes; restraint in chrome | Standard + block shortcuts | Notes/Project Hub reading experience; cover/header treatment for Projects & Areas (identity band, not stock photo); typographic confidence on Today | Document-only model; over-soft shadows everywhere |

### 2.1 Cross-benchmark synthesis — the premium grammar (consensus)

1. **Near-monochrome canvas + single accent + hairline borders + ~32px dense rows / ~44px comfortable rows** is the convergent grammar of Linear/Vercel/Stripe/GitHub-class tools [21].
2. **Sidebar dimmer than canvas; content brighter than sidebar** — the single most reproducible cross-app pattern [21].
3. **Command palette as primary interface** replaces navigation chrome/toolbars and enables a calm resting state [14].
4. **Typography is the layout grid:** strict scale, hierarchy by weight/size, tabular numerals for data, tight tracking only on large headings [13][14].
5. **Physics/micro-motion + optimistic UI + skeletons** maintain the illusion of instantaneousness; premium = restraint + motion quality + typographic confidence + color discipline [14][25].
6. **Progressive disclosure:** hover reveals handles/actions; depth exists without visual debt [13][23].
7. **Empty states teach the ritual** (Things/Sunsama): an empty Today is an invitation with one action, not a grey void with an icon.
8. **Data-viz restraint:** tints at 8–12% opacity, one series emphasized, axes/labels muted, direct labels over legends where possible (Cron event tints [20]).


---

## 3. Prioritized design-change list — visible transformation first

Ordered by *perceived transformation per unit of work*. P0 items must ship together in the first slice; shipping P2 polish on the old shell is exactly how the previous pass became invisible.

### P0 — The transformation (first screenshot must look like a different product)

| # | Change | Before (generic Material admin) | After (Daftar-e Shab) | Why it reads as premium |
|---|--------|--------------------------------|------------------------|--------------------------|
| P0-1 | **Room shell** | Edge-to-edge Scaffold + AppBar + NavigationRail/Drawer | Dim sidebar wall; content sheet floats with 10px margin, 20px radius, hairline border; no AppBar — page header lives inside sheet | Arc room pattern [20][21]; instantly non-Material |
| P0-2 | **Warm ink/paper palette, dark-first-class** | Material seed-color surfaces (cool grey/purple tint) | Warm paper `#F7F3EC` / ink-night `#0E1210`, deep-teal accent, saffron thread (§5.1) | Warm neutrals = Notion/Sunsama journal feel [20][23]; identity, not seed |
| P0-3 | **Editorial Today hero** | Row of KPI/stat cards + list | Huge Jalali date (40px), intention line, saffron-thread timeline now→next, one primary action | Things/Sunsama ritual [17][18]; typographic confidence [25] |
| P0-4 | **Typography overhaul** | Default Roboto/Material scale, uniform weights | Vazirmatn (fa) / Inter (en), strict 8-step scale, tabular numerals, muted metadata (§5.2) | Typography as grid [14]; hierarchy without boxes |
| P0-5 | **Hairlines, not shadows; tint, not fill** | Elevated cards, filled chips/badges everywhere | 1px borders, flat surfaces; status/area color as dot/thread/8–12% tint | Linear grammar [13][16][21] |
| P0-6 | **Command palette `Ctrl+K`** | Search field in AppBar (or none) | Floating palette: navigate, create, jump-to-date, ask AI; grouped, shortcut hints, action footer | Raycast/Linear spine [13][14][20] |
| P0-7 | **Density system** | One comfortable density everywhere (airy lists, cramped tables) | Comfortable 44px (Today/Notes/People) vs Dense 34px (Planner/Projects/Finance tables), user-toggleable | Linear density without chaos [13][15] |
| P0-8 | **Sidebar redesign** | Icon rail + labels, module list | Grouped nav (Day/Life/Mind), user Areas with jewel dots + counts, pinned projects, footer: palette hint, theme, user | Notion tree + Linear grouping [15][23] |

### P1 — The system (makes P0 coherent across modules)

| # | Change | Specification pointer |
|---|--------|-----------------------|
| P1-1 | Project cards → identity cards (thread, progress ring, next action, health) + Hub header band with 9 tabs as quiet underline tabs | §7.4 |
| P1-2 | Kanban: tint columns, thread cards, drag physics + keyboard move alternative, WIP counts | §7.6 |
| P1-3 | Jalali calendar/week board: Saturday-start, tint events, saffron now-line, day capacity totals | §7.6 |
| P1-4 | Gantt: CustomPainter, weekend (Thu/Fri) shading, today thread, dependency arrows, zoom | §7.6 |
| P1-5 | Habits heatmap: CustomPainter, teal intensity scale, streak thread, year view | §7.7 |
| P1-6 | Finance: Rial tabular ledger, month hero number, category tint bars, no pie-chart default | §7.8 |
| P1-7 | Forms/dialogs: sheet-style dialogs, inline editing, natural-language date/amount parsing hints | §7.9 |
| P1-8 | Empty/loading/error system: ritual empty states, skeletons matching layout, undo toasts | §7.11 |
| P1-9 | Microinteractions + motion tokens applied globally (hover, press, check, drag, page transition) | §5.5, §7.12 |
| P1-10 | Keyboard map + shortcut discoverability (tooltips, `?` overlay) | §7.10 |

### P2 — The delight (only after P0+P1 are coherent)

| # | Change | Note |
|---|--------|------|
| P2-1 | Girih micro-motif: 8-point star watermark in hero/empty states, area icon set | Subtle, ≤4% opacity; identity without kitsch (§4) |
| P2-2 | Area context tint: sidebar frame shifts hue ±3% toward active Area jewel | Arc Spaces, restrained [20] |
| P2-3 | Focus mode: sidebar collapses, sheet expands, single column (Notes/Canvas/Today) | `Ctrl+.` toggle |
| P2-4 | Voice/AI presence: listening waveform thread, AI answers as blocks with accept/dismiss | §7.13 |
| P2-5 | Weekly review ritual flow + shutdown ritual | Sunsama lesson: rituals > features [20] |
| P2-6 | Sound-free haptic-equivalent: check animation, streak pulse (respect reduced motion) | §7.12 |

**Anti-goals (explicitly banned — these caused "negligible difference" or generic feel):** Material seed-color theming; purple/blue gradient hero; glassmorphism cards; filled rainbow stat cards; emoji as UI icons; drop shadows on data surfaces; spinner-in-content; modal for every edit; hardcoded Area names/icons/colors; Gregorian date anywhere (including en locale); `$`/USD formatting anywhere; left-aligned fa text; Latin digits forced into fa prose (see §8.3 for the number policy).

---

## 4. Design language / art direction — دفترِ شب (Daftar-e Shab, "The Night Ledger")

### 4.1 Concept

A private ledger kept at a desk at night: warm paper by day, ink-dark by night, entries bound by a **saffron thread**. The metaphor is functional, not decorative:

- **Ledger** → everything is an entry in one book: task, expense, habit, note, person. One interaction grammar (row → expand → edit inline), Notion's block lesson applied to a life [23].
- **Thread (نخ زعفرانی)** → the connective tissue sooz asked for (complex relationships, backlinks): relationships are drawn as a literal thread — timeline spine, link lines in Canvas, "connected to" trails in Project Hub. Saffron = the thread, today, now, streak. Nothing else is saffron.
- **Night** → dark theme is a designed first-class citizen (evening blocks 19:00–01:00 are core usage), not an inverted afterthought. Light theme is "paper", not "white admin".

### 4.2 Mood & references

Calm, exact, warm, quietly luxurious. References: Things 3 editorial calm [17]; Sunsama warm journal [20]; Notion warm paper/ink [23]; Linear restraint/density [13]; Arc room [20]; Persian miniature geometry *only* as micro-motif (girih 8-point star, ≤4% opacity watermark, area glyphs) — never as border ornament or clip-art. Craft's typographic confidence for reading surfaces.

**Mood words:** دفتر (ledger) · چراغ (lamp-light) · نخ (thread) · سکوت (quiet) · دقت (precision).
**Not:** corporate SaaS, gamified habit app, neon cyberpunk, pastel wellness, Material You playful.

### 4.3 Signature elements (recognizable in a thumbnail)

1. **Floating sheet in a dim room** (P0-1).
2. **Huge Jalali date + saffron thread** on Today.
3. **Jewel thread** on every Area/Project card edge (3px, start side — mirrors in RTL).
4. **Girih star** as the app mark / empty-state watermark / loading shimmer center.
5. **Tabular Rial figures** aligned on the decimal/unit column in Finance — ledger honesty.
6. **Quiet chrome, loud content:** sidebar/metadata at 55–65% contrast weight; titles/numbers at full ink.

### 4.4 Voice & copy

Persian-first microcopy, short, concrete, no exclamation inflation. Empty states invite one action ("امروز هنوز چیزی ثبت نشده — اولین کار را بنویس"). Errors state cause + fix in plain language (Nielsen H9 [8]). Numbers/dates always Jalali/Rial (§8). English locale mirrors tone, never transliterates idioms.

---

## 5. Design tokens (implementable values)

Token hierarchy: reference (raw hex) → system (semantic) → component [7]. In Flutter: semantic tokens live in one `ThemeExtension<PosTokens>`; `ColorScheme`/`TextTheme` are *derived* from them (§10). **No widget may hardcode a hex, radius, or duration.**

### 5.1 Color — light ("Paper") & dark ("Night")

Contrast targets: body text ≥7:1 where feasible, secondary ≥4.5:1, large/UI/focus ≥3:1 (WCAG 2.2 AA [7][10]). Verify final pairs with a checker during QA (§9.3) — values below are chosen to pass; do not lighten muted text for aesthetics.

**Light — Paper**

| Token | Hex | Role |
|---|---|---|
| `canvas` (room wall / sidebar) | `#EFE9DC` | Outer frame, sidebar — dimmer than sheet |
| `sheet` | `#F7F3EC` | Content sheet background |
| `surface` | `#FFFCF7` | Cards, rows, inputs |
| `surfaceRaised` | `#FFFFFF` | Popovers, palette, dialogs |
| `surfaceHover` | `#F1EBDF` | Row/button hover |
| `surfaceSelected` | `#E3EFEA` | Selected row/nav (teal tint) |
| `ink` | `#1B201D` | Primary text |
| `inkSecondary` | `#4C554F` | Secondary text (≥7:1 on sheet) |
| `inkMuted` | `#68716A` | Metadata, placeholders (≥4.5:1 on sheet) |
| `border` | `#E2DAC9` | Hairlines |
| `borderStrong` | `#C9BFA6` | Input borders, dividers that must read |
| `accent` (deep teal) | `#0C5F56` | Primary CTA, selection, focus ring, links |
| `accentHover` | `#0A4F47` | |
| `accentSoft` | `#DDEEE8` | Accent tint fills (8–12% equivalent) |
| `onAccent` | `#FFFFFF` | Text on accent |
| `thread` (saffron) | `#B45309` | Today/now/streak thread — text-safe saffron |
| `threadBright` | `#D97706` | Thread graphics only (lines, dots), never small text |
| `success` | `#177245` | Done, income |
| `warning` | `#9A6206` | Due soon, budget 80% |
| `danger` | `#B42318` | Overdue, expense-over, destructive |
| `info` | `#175CD3` | Neutral info (rare) |

**Dark — Night**

| Token | Hex | Role |
|---|---|---|
| `canvas` | `#0A0E0C` | Room wall / sidebar — dimmer than sheet |
| `sheet` | `#101613` | Content sheet |
| `surface` | `#171E1A` | Cards, rows, inputs |
| `surfaceRaised` | `#1E2621` | Popovers, palette, dialogs |
| `surfaceHover` | `#212B25` | Hover |
| `surfaceSelected` | `#17332C` | Selected (teal tint) |
| `ink` | `#F0ECE3` | Primary text (warm white, never pure #FFF for body) |
| `inkSecondary` | `#B9C0B9` | Secondary |
| `inkMuted` | `#98A199` | Metadata (≥4.5:1 on sheet) |
| `border` | `#28322C` | Hairlines |
| `borderStrong` | `#3A463F` | Input borders |
| `accent` | `#4CC2AE` | Primary/selection/focus (brightened teal for dark) |
| `accentHover` | `#6BD0BE` | |
| `accentSoft` | `#17332C` | Tint fills |
| `onAccent` | `#06231E` | Text on accent |
| `thread` | `#E8A33D` | Saffron thread (text-safe on dark) |
| `threadBright` | `#F2B95C` | Graphics only |
| `success` | `#4CC38A` | |
| `warning` | `#E8B33D` | |
| `danger` | `#F27D72` | |
| `info` | `#7FB3F0` | |

**Area jewel palette** (user picks per Area; also project default). Muted, harmonious on both themes; used as dot/thread/tint only, never full card fill. Each has a `soft` tint = jewel at 10% over surface (compute in code via `Color.alphaBlend`, don't hardcode 16 more hexes).

| Name | Light | Dark |
|---|---|---|
| Teal (default) | `#0C5F56` | `#4CC2AE` |
| Lapis | `#2456A6` | `#7FA8E0` |
| Turquoise | `#0E7C86` | `#4FC3CF` |
| Emerald | `#177245` | `#4CC38A` |
| Saffron | `#B45309` | `#E8A33D` |
| Pomegranate | `#A63A50` | `#E58AA0` |
| Plum | `#6D4A7A` | `#B79AC9` |
| Clay | `#9A5B3C` | `#D29B78` |
| Slate | `#55606E` | `#9FABB8` |
| Olive | `#5F7028` | `#A9BC6B` |

**Data-viz palette** (Analytics/Finance/Habits): single-hue emphasis first — teal series + grey context series; categorical only when needed: teal `#0C5F56/#4CC2AE`, saffron `#B45309/#E8A33D`, lapis `#2456A6/#7FA8E0`, pomegranate `#A63A50/#E58AA0`, olive `#5F7028/#A9BC6B`, plum `#6D4A7A/#B79AC9`. Heatmap intensity (5 steps, light): `#E7EFEA → #BFE0D2 → #7FBFA6 → #2E8B74 → #0C5F56`; dark: `#1B2A24 → #1F4638 → #256B54 → #2E9B7A → #4CC2AE`. Gridlines = `border`; axis labels = `inkMuted` 11px; direct-label series, legend only if >3 series.

**Color rules:** (1) One accent does selection/CTA/focus and nowhere else [21]. (2) Saffron = thread/today/now/streak only. (3) Semantic color always paired with icon/text — never color alone [10]. (4) Tints 8–12%, fills only for primary CTA + selected nav. (5) No gradients except: hero thread fade, chart area fade (accent 12%→0), cover band jewel fade (12%→0). No purple-blue gradient anywhere.

### 5.2 Typography

Fonts: **Vazirmatn** (fa, weights 400/500/600/700/800) + **Inter** (en, 400/500/600/700), tabular numerals via `FontFeature.tabularFigures()` for all money/time/counts. Bundle fonts in assets (web: subset + `font-display: swap` equivalent via Flutter font loading); fallback chain `Vazirmatn, Inter, sans-serif` in fa so Latin terms render in Inter, and reverse in en. Letter-spacing: **0 for fa always** (tracking breaks Persian joining); en display −0.02em, en body 0, en overline +0.08em uppercase. Line-height fa = en × ~1.12 (Persian ascenders/dots need air).

| Token | Size/Line (fa) | Size/Line (en) | Weight | Use |
|---|---|---|---|---|
| `display` | 40/52 | 40/46 | 800 fa / 700 en | Today Jalali date, Finance month hero |
| `h1` | 28/38 | 28/34 | 700 | Page title, Project Hub name |
| `h2` | 20/30 | 20/26 | 700 | Section titles |
| `h3` | 16/26 | 16/22 | 600 | Card titles, dialog titles |
| `body` | 15/26 | 14.5/22 | 400 | Reading text, Notes |
| `bodyStrong` | 15/26 | 14.5/22 | 600 | Emphasis inline |
| `ui` | 14/22 | 13.5/19 | 500 | Rows, buttons, nav (dense UI) |
| `uiSmall` | 13/20 | 12.5/17 | 500 | Chips, table cells, metadata-primary |
| `caption` | 12/18 | 11.5/16 | 500 | Metadata, timestamps (never <11.5px) |
| `overline` | 12/18 | 11/14 | 700 | Group headers (fa: no tracking, no uppercase transform) |
| `mono` | 13/20 | 13/19 | 500 | IDs, shortcuts, code (JetBrains Mono or Inter tabular) |

Rules: one dominant heading per view, no competing weights [15]; hierarchy by size/weight/color-tier (ink → secondary → muted), not by boxes; truncate single-line with ellipsis + tooltip, never wrap row titles to 2 lines in dense lists; numbers always tabular + bidi-isolated (§8.3).

### 5.3 Spacing, radius, borders, elevation

- **Spacing:** 4px grid [13]. Scale: `2,4,8,12,16,20,24,32,40,48,64`. Page padding: 32 desktop / 20 tablet / 16 mobile. Section gap 32; card padding 16–20; row padding-inline 12–16.
- **Radius:** `xs 6` (chips, kbd), `sm 8` (inputs, buttons), `md 12` (cards, rows-hover), `lg 16` (dialogs, palette), `xl 20` (content sheet), `full` (dots, pills, avatar). Data panels flush inside sheet keep `md`; only floating overlays get large radius + shadow [15].
- **Borders:** 1px `border` hairline is the default separator; `borderStrong` for inputs/focus-adjacent. Selected row = `surfaceSelected` fill + 2px accent start-thread, not a full accent border.
- **Elevation:** flat in-plane (hairlines); shadow only for floating layers:
  - `shadowPopover`: `0 8px 28px rgba(16,24,20,.14), 0 2px 6px rgba(16,24,20,.08)` (dark: black .45/.30)
  - `shadowDialog`: `0 24px 64px rgba(16,24,20,.22), 0 4px 12px rgba(16,24,20,.10)`
  - `shadowSheet`: `0 1px 2px rgba(16,24,20,.06)` + hairline (the room sheet barely lifts)
  - Dragging card: `shadowPopover` + scale 1.02 + rotate 0 (no playful tilt).

### 5.4 Iconography

Outline icons, 1.5px visual stroke, rounded caps/joins, sizes 16 (inline/meta), 18 (nav/rows), 20 (primary actions), 24 (empty states only). Flutter: curated `Icons.*_outlined` set mapped through one `PosIcons` constants file (no scattered icon choices); if a glyph is missing, draw with `CustomPainter`/SVG-path icon — do not mix filled + outlined in one view. Filled variant reserved for: selected nav indicator dot, completed check, recording state. Area/Project identity = jewel dot + optional user-chosen glyph from a curated 24-glyph set (girih star, book, code, heart, coin, people, target, leaf…) — never emoji as system icon; user emoji allowed only as *their* Area/Project icon choice (Notion lesson [23]).

### 5.5 Motion

Material 3 motion tokens run short 50–200ms, medium 250–400ms, long 450–600ms with emphasized/standard easing families [26]; premium tools cluster at the fast end: hover ~80–150ms, transitions ≤200ms, no overshoot [13][16]. Daftar-e Shab tokens:

| Token | Duration | Curve (Flutter) | Use |
|---|---|---|---|
| `instant` | 0–80ms | linear | Press feedback start, hover color |
| `fast` | 120ms | `Curves.easeOutCubic` | Hover, chip toggle, check draw |
| `base` | 180ms | `Curves.easeOutCubic` | Row expand, tab underline slide, popover in |
| `slow` | 240ms | `Cubic(0.22,0.7,0.2,1)` | Dialog/palette in, sheet/sidebar collapse |
| `page` | 220ms | easeOutCubic, fade + 8px slide (direction-aware RTL) | Route change inside sheet |
| `exit` | 140ms | `Curves.easeInCubic` | Dismissals (faster out than in) |
| `stagger` | 24ms/item, max 8 items | — | List first-load cascade (once, not on scroll) |

Rules: animate transform/opacity only; press = scale 0.98; check = stroke-draw 160ms + row title color fade; drag = lift shadow + placeholder gap animates; skeleton shimmer 1200ms, subtle (border→hover), stops under reduced motion; **reduced motion** (`MediaQuery.disableAnimations` / platform setting) → all durations 0 except opacity ≤80ms [10][11]. Nothing loops decoratively. Nothing animates on hover except color/opacity/action-reveal.


---

## 6. Information architecture & navigation model

```
Day        Today (dashboard/hero) · Planner (tasks/calendar/week/Gantt/kanban views of same data)
Life       Areas (user-created) → Projects → Project Hub (9 tabs) · Goals · Habits · People · Finance
Mind       Notes · Canvas · Analytics · AI/Voice
System     Settings (profile, appearance, language, shortcuts, data, AI/voice providers)
```

- **One entity, many views** (Notion database lesson [23]): Planner views, Project Hub tabs, and Analytics are projections of the same typed-link graph — never duplicated lists with divergent state.
- **Areas are containers the user creates** (name + jewel + glyph). Zero hardcoded areas; first-run empty state teaches creation with 3 *suggested* templates the user may accept/edit/ignore (suggestions ≠ seeded data). Deleting an Area never deletes children — they become unfiled with undo.
- **Depth limit:** Sidebar shows Day/Life/Mind + Areas + pinned Projects. Everything deeper is reached via Hub tabs, backlinks, or palette — sidebar never becomes a file tree of doom.
- **Recognition over recall** (H6 [8]): recent items in palette, pinned projects, breadcrumbs in Hub (`Area / Project / Tab`), counts on nav.

---

## 7. Screen & component specifications

### 7.1 App shell / layout (P0-1, P0-8)

- **Frame:** full viewport = `canvas` (room). Inside: sidebar (start side; right in fa, left in en) width **264px** expanded / **64px** collapsed (icon + tooltip), then content sheet with **10px margin** on top/end/bottom, radius `xl 20`, fill `sheet`, hairline border, `shadowSheet`. Sidebar has no border — the sheet edge is the separator.
- **Sidebar anatomy (top→bottom):** app mark (girih star + «دفترِ شب»/Personal OS, 32px row) → **palette trigger** (search-shaped button: «جستجو یا فرمان…» + `Ctrl K` kbd, 36px, `surface` fill) → nav groups with overline headers (روز / زندگی / ذهن) → Areas list (jewel dot, name, count; `+` on group hover) → Pinned projects → spacer → footer: density toggle, theme toggle, language, user row (avatar initial, name, settings gear).
- **Nav item:** 34px height, radius `sm`, icon 18 + `ui` label + count caption at end. Hover `surfaceHover`; selected `surfaceSelected` + ink label 600 + 2px accent thread at start edge. Shortcut hint appears on hover at end (caption, muted).
- **Sheet header (per page, inside sheet):** breadcrumb caption (if nested) → `h1` title + optional jewel thread → actions at end (secondary buttons, one primary max). Header is sticky within sheet scroll; on scroll >24px it compacts (title 28→18, hairline appears) over `base` motion.
- **Collapse:** `Ctrl+\` or chevron; animates width `slow`; state persisted. Focus mode (`Ctrl+.`) collapses sidebar + centers content column (max 880px) for Notes/Canvas/Today.
- **Responsive:** §8.4 breakpoints; <840px sidebar becomes bottom nav (Today, Planner, Capture-center, Areas, More) + sheet margin 0/radius 0.

### 7.2 Dashboard / Today (P0-3) — the hero screen

Layout (desktop, content max-width 1180px, 12-col mental grid):

1. **Hero band (full width, no card):** overline «امروز · [weekday]» → `display` Jalali date «پنجشنبه ۳ دی ۱۴۰۵» (+ small Gregorian caption only if user enables it in Settings; default off — Jalali is the calendar, not a conversion) → intention line (editable inline, `h3`, muted placeholder «نیت امروزت چیه؟») → right/end column: day progress ring (CustomPainter, teal arc, saffron dot at now-position) + «۳ از ۷ انجام شده» + focus timer entry.
2. **Thread timeline (start column, ~58%):** vertical saffron thread with time nodes: done (filled teal check node, title muted + strikethrough fade), now (saffron pulsing-ring node, card raised), next (hollow node), later (hollow, muted). Each entry = task/event row (44px comfortable) with project jewel dot, time caption tabular, hover actions (done, snooze, open). Empty slots show capacity («۲ ساعت خالی») as dashed thread segment — Sunsama capacity honesty [20].
3. **Side column (~42%, stacked quiet panels, hairline-separated, no heavy cards):** (a) **Next actions** by Area (top 5, jewel dots); (b) **Habits today** (check circles + streak thread count); (c) **Money today** (spent today Rial tabular, month remaining bar); (d) **People** (birthdays/follow-ups due); (e) **AI brief** (2–3 lines, accept/dismiss, voice button). Panels collapse when empty into one-line invitations — never five empty boxes.
4. **Morning ritual entry:** if day not planned, hero CTA «برنامه‌ریزی روز» opens ritual flow (review yesterday → pick 3 priorities → time-block → intention) as sheet-internal stepped panel, skippable, <2 min. Evening: «بستن روز» shutdown (done list, gratitude/one-line log, tomorrow top-3).
5. **Girih watermark:** 320px star at 3% opacity behind hero end side. That's the only decoration on the screen.

### 7.3 Areas

- **Areas home:** grid of Area identity cards (min 260px, radius `md`, surface fill, hairline, 3px jewel thread start edge): glyph in jewel-soft tile (40px, radius 10), name `h3`, one-line description caption, rollup row (active projects · open tasks · habit streak · month spend — tabular, muted labels), mini sparkline/heatmap strip (CustomPainter) of last 28 days activity. Hover: lift shadowPopover + «باز کردن» affordance. `+ ساخت حوزه` dashed-border card always last.
- **Area page:** header band with jewel-soft fade (12%→0), name `h1`, description editable inline; tabs/segments: Projects · Goals · Habits · Notes · People · Finance (filtered projections) + activity timeline. Same components as global views, pre-filtered — no bespoke Area widgets.
- **Create/edit:** dialog sheet (§7.9): name, jewel picker (10 swatches), glyph picker (24), description. Live preview card inside dialog.

### 7.4 Projects & Project Hub (9 tabs)

- **Project cards** (grid/list toggle; list = dense 40px rows): jewel thread, name `h3/uiStrong`, Area caption with dot, **next action** line (the single most important field — «قدم بعدی: …», accent-ink), progress bar (4px, teal fill on border track) + % tabular, health dot (on-track teal / at-risk warning / stalled danger + label text, never color alone), due Jalali caption, counts (tasks done/total, notes, people). Stalled projects (>14d no activity) get muted treatment + «احیا» quick action — honesty over decoration.
- **Hub header:** breadcrumb `Area / Project`, `h1` name, status pill (tint), jewel thread, meta row (due, progress ring small, health, linked goal chip), actions (add task primary, palette-scoped actions, overflow). Cover = jewel fade band 72px with girih watermark — no stock photos.
- **9 tabs** (quiet underline tabs, 40px, `ui` 600 selected ink + 2px accent underline sliding `base`; counts in caption): **Overview** (next action hero, milestones, recent activity, backlinks panel) · **Tasks** (grouped dense list + kanban toggle) · **Timeline/Gantt** · **Notes** · **People** · **Finance** (project budget Rial) · **Files/Links** · **Canvas** (project graph) · **Activity** (typed-link timeline). *(If existing 9 tab names differ, keep names, apply this grammar.)*
- **Backlinks/relations panel** (Overview + every entity detail): «متصل به» list grouped by type with jewel dots and thread line connecting — the relationship system made visible, per sooz's core requirement. Click navigates; hover previews; `+ اتصال` opens link picker (palette-style search).

### 7.5 Goals

Goal cards: outcome statement `h3`, Area thread, target Jalali date + days-remaining tabular, progress (manual % or auto from linked projects/habits — show source caption «از ۳ پروژه»), milestone checklist inline-expandable, confidence selector (low/med/high segmented, honest tracking). Goals home groups by horizon (این فصل / امسال / بلندمدت) with hairline group headers. No fake gamification; progress ring only in card corner, small.

### 7.6 Planner — tasks / calendar / week board / kanban / Gantt

One data set, five projections; view switcher = segmented control in header (`فهرست · تقویم · هفته · کانبان · گانت`), persisted per user, keyboard `1–5` when Planner focused.

- **Task row (dense 34px / comfortable 44px):** check circle 18px (hover: accent ring; done: teal fill + white check draw), title `ui` (truncate), project/Area jewel dot + caption, due chip (tint: overdue danger-soft, today saffron-soft, future neutral), priority flag (only high shown, warning icon + label in tooltip), estimate caption tabular («۴۵د»), hover actions (schedule, link, overflow) + shortcut hints. Inline expand (Things pattern [17]): click title/Enter expands editor in place (notes, date, estimate, links, checklist) with `base` height animation — modal only for complex create.
- **Calendar (month):** Jalali month grid, week rows Saturday→Friday (§8.2), day cell min 108px desktop: date number tabular (today = saffron filled circle, white numeral), up to 3 event/task tint chips (jewel/accent 10% fill, 2px start thread, 12px text) + «+۲» overflow. Outside-month days muted 45%. Month title `h2` Jalali; nav arrows direction-aware (RTL: previous = right chevron).
- **Week board:** 7 day columns (Sat–Fri), each 260–300px, header: weekday + Jalali date + planned-hours/capacity caption («۵٫۵ از ۸ ساعت») with capacity bar; today column header saffron thread + surface tint. Cards = task/event blocks (radius `sm`, surface, hairline, jewel thread). Drag between days/times with lift shadow + placeholder; keyboard alternative: select card, `Ctrl+←/→` move day (direction-aware), `Enter` edit (WCAG dragging alternative [11]).
- **Hourly calendar (day/week time grid):** 06:00–01:00 visible range (sooz awake window), hour hairlines, 11px tabular hour labels at start gutter, events as 10% tint blocks with 2px thread, **saffron now-line** with node dot (Cron red-line, our thread [20]), overlapping events side-by-side columns, click-drag to create (with keyboard create via palette/`C`).
- **Kanban:** columns = statuses (user-orderable), column header: name + count + WIP limit caption; column background `canvas`-tint panel radius `md`, cards surface radius `sm` hairline jewel thread, title 2-line clamp, meta row (due chip, project dot, estimate). Drag physics §5.5; column drop highlight = accentSoft; empty column = dashed invitation «کاری اینجا نیست — بکش یا بساز».
- **Gantt:** CustomPainter timeline: task bars (jewel/accent fill, radius 6, progress darker overlay), milestone diamonds (saffron), dependency arrows (1px muted, elbow connectors), today saffron vertical thread, Thursday/Friday weekend shading (Iran weekend; configurable), month/week zoom segmented, left label column 240px sticky with task names, hover bar tooltip (dates Jalali, duration). Horizontal scroll with sticky labels; keyboard: arrows move selected bar by day with `Ctrl`.

### 7.7 Habits

- **Today strip:** check circles with habit glyph, streak count with saffron thread icon, one-tap log (optimistic, undo toast).
- **Heatmap (CustomPainter):** GitHub-style year grid, cell 11px radius 3, gap 3, 5-step teal scale (§5.1), month labels Jalali caption, weekday labels Sat–Fri, hover cell tooltip «۳ دی — انجام شد · زنجیره ۱۲ روز», today cell saffron ring. Per-habit and all-habits aggregate views.
- **Habit card:** name, Area dot, current/best streak tabular, 28-day mini heatstrip, schedule caption (روزهای هفته), freeze/skip honesty (skipped ≠ broken: hollow cell, streak preserved with caption).

### 7.8 Finance

- **Hero:** month net `display` tabular Rial («۱۲٬۴۵۰٬۰۰۰ ریال» fa numerals per §8.3; en: `12,450,000 IRR`), income/expense split bar (teal vs pomegranate, direct labels), vs last month delta caption with arrow icon + %.
- **Ledger:** dense table rows 36px: date Jalali caption tabular, title `ui`, category chip (tint + icon), Area/project dot, amount tabular aligned end (income teal `+`, expense ink `−`; danger only if over-budget context), running balance caption optional toggle. Group by day with sticky hairline headers + day total.
- **Categories:** horizontal tint bars sorted desc, amount + % tabular, click filters ledger. No default pie chart (bars compare better); donut only in Analytics if user chooses.
- **Budgets:** per-category progress bar, 80% warning / 100% danger + text label, remaining Rial caption.
- **Quick add:** palette + `C` flow with amount-first parsing («۲۵۰۰۰۰ ناهار» → amount/title/category suggestion chips to confirm — error prevention H5 [8]).

### 7.9 Forms, dialogs, sheets

- **Dialog = floating sheet:** radius `lg 16`, surfaceRaised, shadowDialog, width 520 (form) / 640 (rich) / 420 (confirm), header `h3` + close, body padding 24, footer actions end-aligned (secondary ghost + primary accent; destructive = danger fill). Enter = primary (when safe), Esc = close + focus returns to invoker [10].
- **Inputs:** 40px height, radius `sm`, surface fill, 1px borderStrong, label above (`uiSmall` 600, never placeholder-as-label [7]), helper/error caption below (error = danger icon + text), focus = 2px accent ring + border accent. fa inputs RTL text, numbers tabular with bidi isolation.
- **Date input:** Jalali mini-calendar popover (Saturday-start) + typed entry `۱۴۰۵/۱۰/۰۳` with live validation + natural shortcuts chips (امروز · فردا · شنبه · هفته بعد). Amount input: live thousand-separators, «ریال» suffix caption, تومان helper conversion caption if user types تومان (store Rial always).
- **Inline editing** preferred for rename/status/date on rows (Linear/Height); dialog reserved for create-with-many-fields and destructive confirms (confirm states consequence + undo where possible — undo beats confirm, H3 [8]).

### 7.10 Command palette & keyboard system (P0-6)

- **Palette anatomy:** overlay scrim `rgba(10,14,12,.45)` + blur 2px (web: backdrop filter via Flutter `BackdropFilter`, fallback plain scrim), panel width 640 max, top offset 12vh, radius `lg`, shadowDialog, search input 52px `body` with magnifier + «فرمان، جستجو، یا بپرس…», results grouped (اقدام‌ها · رفتن به · پروژه‌ها · کارها · آدم‌ها · یادداشت‌ها) with overline headers, row 40px: icon tile 28px jewel/accent-soft, title `ui`, subtitle caption, shortcut kbd at end. Footer action bar: `↑↓ انتخاب · Enter اجرا · Ctrl+Enter اقدام دوم · Esc بستن` (Raycast action bar [20]). Fuzzy match fa+en (normalize ی/ي, ک/ك, ZWNJ-insensitive), recent items first when empty query, AI ask as last group («از هوش مصنوعی بپرس: …»).
- **Global shortcuts** (discoverable via tooltips + `?` overlay; single-key only when not typing in input):
  `Ctrl+K` palette · `C` create (contextual) · `T` new task · `G then T/P/A/G/H/F/N` go Today/Planner/Areas/Goals/Habits/Finance/Notes · `J/K` list move · `Enter` open/expand · `Space` toggle done (selected) · `E` edit · `Ctrl+\` sidebar · `Ctrl+.` focus mode · `Ctrl+Shift+L` theme · `?` shortcuts · `Esc` close/back.
- **Focus visible:** 2px accent ring offset 2px on every interactive element via keyboard focus; never removed [10][11].

### 7.11 Empty / loading / error / offline states

- **Empty (ritual invitation):** girih watermark 96px 6% opacity, one-line `h3` statement, one-line caption why it matters, exactly one primary action + optional secondary link. Examples: Areas «هنوز حوزه‌ای نساختی» + ساخت حوزه; Today done «روزت خالیه — یا تمومش کردی یا هنوز شروع نکردی» + برنامه‌ریزی. Filter-empty ≠ data-empty (different copy + «پاک کردن فیلتر»).
- **Loading:** skeleton shapes matching real layout (row bars, card blocks) with subtle shimmer; never spinner in content [13][15]; spinner only inside buttons during submit (16px, replaces label icon, button width locked).
- **Error:** inline panel (danger-soft tint, icon, plain-language cause, retry action, technical detail collapsed) — never raw exception text (H2/H9 [8]). Form errors inline per field + summary focus move.
- **Offline/failed save:** optimistic UI with rollback + undo toast («ذخیره نشد — تلاش دوباره»); persistent offline banner = slim thread-colored bar under sheet header, not a modal.
- **Toasts:** bottom-start (RTL-aware), surfaceRaised, hairline, icon + text + action (واگرد/Undo 6s), auto-dismiss, max 1 visible + queue.

### 7.12 Microinteractions catalog

Hover row → actions fade in 120ms + surfaceHover · Press → scale .98 · Check task → stroke-draw + title mute + thread node fill (Today) · Drag card → lift + placeholder · Tab switch → underline slide + content fade/slide 8px · Palette open → fade + scale .98→1 + translateY −4→0, 180ms · Dialog → fade + translateY 8→0, 240ms · Sidebar collapse → width + label fade · Streak milestone → saffron ring pulse once (reduced-motion: static badge) · Number change (finance/progress) → count tween 300ms tabular (no layout shift) · Copy/link → check morph + toast. All respect §5.5 + reduced motion.

### 7.13 Notes, Canvas, Analytics, AI/Voice, People, Settings (grammar application)

- **Notes:** reading column max 720px centered (Things/Notion [20][23]), title `h1` borderless, body `body` 15/26 fa, `/` slash menu for blocks, hover block handles, backlinks panel at end, linked-entity chips inline. List view = dense rows with excerpt caption.
- **Canvas:** infinite sheet surface with dot grid (border color, 24px), nodes = entity cards (surface, hairline, jewel thread), edges = 1px muted curves with saffron highlight on selected path, minimap bottom-end, zoom controls + `Ctrl+scroll`, keyboard node navigation. CustomPainter for edges/grid.
- **Analytics:** quiet dashboard: 2–3 hero metrics max (not 12 KPI cards), teal-emphasis charts, direct labels, Jalali axes, range segmented (هفته/ماه/فصل/سال), insight sentences above charts («این ماه ۱۸٪ بیشتر روی پروژه‌های حوزهٔ … وقت گذاشتی») — words first, chart as evidence.
- **AI/Voice:** AI lives in palette + Today brief + contextual «بپرس» on entities (Raycast inline AI [20]); answers render as blocks with accept/edit/dismiss, sources = linked entities chips; voice: hold/press mic → saffron waveform thread animation + live transcript, confirm-before-save sheet. Never a separate chatbot silo page as the only entry.
- **People:** card/row with initial avatar (jewel-soft tile), name, relation caption, last-contact + follow-up due chip, linked projects/goals dots; person page = header + timeline of interactions + connected entities (thread panel). Birthdays/follow-ups surface on Today (§7.2).
- **Settings:** two-column (section nav 220px + content max 720px), grouped rows with label+caption start, control end; appearance preview mini-shell (live theme/density/language preview); shortcut list editable-view; data export/import with consequence copy.


---

## 8. RTL, Jalali, Rial, responsive rules

### 8.1 RTL/LTR

- Direction from locale (fa=RTL, en=LTR); **all layout uses start/end semantics** (`EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`) — zero hardcoded left/right except: charts' time axis direction decision (below), Canvas coordinates, phone/URL/ID strings (force LTR isolate).
- Mirror: sidebar side, thread edge, chevrons (back/forward, expand), progress fill origin, tab order, page-slide direction, toast corner, drag placeholder. Do **not** mirror: clock/now-line direction logic, media play icon, checkmark, girih motif, logos, charts' value axis.
- **Time axis in Gantt/calendar:** time flows start→end in reading direction (fa: right→left). This is a deliberate, testable decision: Jalali calendar grids already read right-to-left; Gantt must match the calendar mental model. Provide Settings toggle «جهت نمودار گانت» for users who prefer LTR time; default = reading direction.
- Mixed-direction text: wrap Latin terms/numbers/IDs in bidi isolates (`\u2066…\u2069` / Flutter `Directionality` spans) so «پروژه Veytron — ۳ کار» never scrambles. English technical terms inside fa UI stay English (sooz preference), set in Inter via font fallback.

### 8.2 Jalali calendar (all locales)

- Every date in every locale is Jalali: fa «پنجشنبه ۳ دی ۱۴۰۵», en «Thursday, 3 Dey 1405» (transliterated month names: Farvardin, Ordibehesht, Khordad, Tir, Mordad, Shahrivar, Mehr, Aban, Azar, Dey, Bahman, Esfand). Gregorian appears nowhere by default; optional Settings caption only.
- Week starts **Saturday**, ends Friday; weekend shading = Thursday+Friday (configurable: Fri only / Thu+Fri). Week board columns Sat→Fri (fa right→left).
- Relative dates: امروز، فردا، دیروز، «۳ روز دیگر»، «۲ هفته پیش» (en equivalents with Jalali base). Date pickers, Gantt axes, heatmap months, analytics ranges: all Jalali.
- Implementation: single `JalaliDate` formatter service; no widget formats dates ad hoc. Test edge cases: Esfand 29/30 leap, month lengths 31/31/31/31/31/31/30/30/30/30/30/29-30, Nowruz boundary.

### 8.3 Rial & numbers (all locales)

- Currency always IRR/Rial: fa «۱۲٬۴۵۰٬۰۰۰ ریال», en «12,450,000 IRR». Never `$`, never USD conversion. Toman shown only as secondary helper caption where space allows («≈ ۱٬۲۴۵٬۰۰۰ تومان»), stored/computed in Rial.
- Numerals: fa UI uses Persian digits (۰۱۲۳…) in prose/dates/money; en uses Latin digits. **Exception:** IDs, shortcuts, code, URLs, phone — Latin always. Tabular figures everywhere numbers align. Thousand separator fa «٬» / en `,`; decimal fa «٫» / en `.`.
- Money alignment: end-aligned column, sign + unit consistent; negative = `−` prefix + ink (danger only for over-budget/alert context, with label).

### 8.4 Responsive breakpoints

| Breakpoint | Width | Shell | Layout changes |
|---|---|---|---|
| `compact` | <600 | Bottom nav, sheet full-bleed (margin 0, radius 0) | Single column; Today timeline first, side panels stacked; kanban/week = horizontal snap scroll columns 85vw; tables → row cards |
| `medium` | 600–839 | Collapsed sidebar 64px | Two-col where fits; Hub tabs scrollable |
| `expanded` | 840–1199 | Sidebar 264 (collapsible) | Today 58/42 split; Areas grid 2-col |
| `large` | 1200–1599 | Sidebar 264 | Content max 1180 centered in sheet; Areas 3-col |
| `xlarge` | ≥1600 | Sidebar 280 | Content max 1280; Canvas/analytics use full width |

Touch targets ≥44px on compact (comfortable), ≥24px absolute floor everywhere (WCAG 2.5.8 [7]); hover-only actions must have tap equivalents (overflow menu) on touch.

---

## 9. Evaluation: heuristics, accessibility, QA gate, metrics

### 9.1 Nielsen heuristic checklist (run per screen before "done") [8][9]

1. **Visibility of status:** save/sync/loading state visible <100ms; optimistic + toast/undo. 2. **Real-world match:** Persian plain language, Jalali/Rial, no schema terms. 3. **Control/freedom:** undo for delete/complete/move; Esc exits; no dead ends. 4. **Consistency:** one row grammar, one chip grammar, same word = same action. 5. **Error prevention:** parsing confirmation chips, constraints, defaults, destructive separation. 6. **Recognition:** recents, pins, breadcrumbs, visible options. 7. **Efficiency:** palette, shortcuts, bulk select (`Shift+click`, `Ctrl+click` [15]). 8. **Minimalism:** every element earns its pixels; chrome muted. 9. **Error recovery:** plain cause + fix + retry. 10. **Help:** `?` overlay, empty-state teaching, tooltips with shortcuts.
Severity-rate findings 0–4 (frequency × impact × persistence); fix ≥3 before release [8].

### 9.2 WCAG 2.2 AA requirements [7][10][11]

Contrast 4.5:1 text / 3:1 large+UI+focus (verify token pairs, both themes) · focus visible 2px ring + not obscured by sticky headers (2.4.11) · full keyboard operability incl. drag alternatives (2.1.1, 2.5.7) · targets ≥24px, 44px comfortable (2.5.8) · color never sole signal (icons/labels paired) · labels on all inputs, accessible names on icon buttons (`Semantics`/`Tooltip`) · reduced-motion honored · reflow at 320px / 200% text without 2D scroll (except Gantt/canvas data regions) · heading order + landmarks via `Semantics` header flags · error identification in text, not color alone.

### 9.3 Design QA / handoff gate (definition of done per screen) [6][12]

☐ All states built: default/hover/focus/selected/disabled/empty/loading/error/offline/overflow-long-text · ☐ fa RTL + en LTR screenshots · ☐ light + dark screenshots · ☐ compact + large breakpoints · ☐ keyboard-only walkthrough of top flow · ☐ contrast pairs verified · ☐ Jalali/Rial edge cases (Esfand leap, big Rial, negative) · ☐ motion + reduced-motion check · ☐ no hardcoded hex/radius/duration (token lint/grep) · ☐ copy final fa+en · ☐ acceptance criteria per state written and testable [6]. Design review of the *build* (not the mock) closes the screen [12].

### 9.4 Metrics & iteration (HEART, single-user adaptation) [12]

Baseline first, then compare [12]. Happiness: weekly 1-tap «این هفته سیستم چقدر کمکت کرد؟» 1–5 in review ritual. Engagement: mornings planned / week; captures via palette %. Adoption: modules used weekly (dead modules = IA signal). Retention: consecutive days Today opened. Task success: time-to-capture (<5s), time-to-plan (<2min), error/undo rate. Guardrails: a11y issue count, failed-save count. Review monthly; change one P-level variable at a time.

---

## 10. Flutter implementation map (no exotic packages)

- **Theme:** `ThemeData(useMaterial3: true)` with `ColorScheme` derived from §5.1 (primary=accent, surface=sheet/surface, onSurface=ink, outline=border, error=danger…), `TextTheme` from §5.2 (fontFamily per locale), component themes: `CardTheme` (elevation 0, hairline border, radius md), `InputDecorationTheme`, `ChipTheme`, `DialogTheme`, `NavigationRail` *not* used (custom sidebar), `TooltipTheme`, `SnackBarTheme`. Custom tokens via `ThemeExtension<PosTokens>` (thread, jewels, shadows, motion durations, density) with `lerp` for theme animation.
- **Density:** `VisualDensity` + own `PosDensity` (comfortable/dense) token switching row heights 44/34 — one setting, persisted.
- **CustomPainter surfaces:** girih motif, progress ring, thread timeline spine, habit heatmap, Gantt (bars/arrows/today-line), sparklines/area charts, capacity bars, canvas dot-grid + edges, waveform. Each painter reads tokens, respects direction + reduced motion, provides `Semantics` summary.
- **Keyboard:** `Shortcuts`/`Actions` + `Focus`/`FocusNode` management; palette as overlay route with its own focus scope + focus-return; `CallbackShortcuts` for single-key (guarded by text-field focus check).
- **Motion:** `AnimatedContainer/Opacity/Switcher`, `TweenAnimationBuilder`, implicit animations preferred; `Hero` only for project card→hub thread/name if jank-free on web; page transitions custom `PageRouteBuilder` fade+slide direction-aware.
- **Lists/tables:** `ListView.builder` + sticky group headers (own sliver or `CustomScrollView`); dense tables as custom rows (not `DataTable` — its Material styling fights the grammar).
- **Drag:** `Draggable`/`DragTarget` + `LongPressDraggable` on touch; keyboard move actions as parallel path (§7.6).
- **Fonts/assets:** bundle Vazirmatn + Inter (+ mono) subsets; girih as vector path painter, not raster.
- **State/optimism:** UI assumes optimistic mutations with rollback callbacks + undo toasts; skeletons from same row widgets with placeholder data (shape-identical [13]).

### 10.1 Suggested build order (vertical slices, visible-first)

1. **Slice A (transformation proof):** tokens + shell (room/sidebar/sheet) + Today hero + palette skeleton + theme/density/language toggles. *Gate: sooz visual verdict on screenshots fa+en, light+dark.*
2. **Slice B:** Planner task list + inline expand + kanban + week board; Areas home + create; Project cards + Hub header/tabs shell.
3. **Slice C:** Calendar month/hourly + Gantt painter; Habits heatmap; Finance ledger/hero; Goals; People.
4. **Slice D:** Notes slash menu, Canvas, Analytics charts, AI/voice surfaces, Settings preview, rituals, P2 delight.
Each slice passes §9.3 gate before the next begins. Do not restyle module-by-module inside the old shell — shell first, or the transformation stays invisible again.

---

## 11. Sources

[1] UI/UX Design Process: 7 Steps — https://www.wolfpixel.agency/blogs/ui-ux-design-process
[2] The UI/UX Design Process, Step by Step — https://vynix.digital/blog/ui-ux-design-process/
[3] UI/UX Design: Complete Guide for Product Teams — https://www.capiproduct.com/post/ui-ux-design-complete-guide
[4] Jobs to Be Done (JTBD) — https://www.decikit.com/en/frameworks/jobs-to-be-done-jtbd
[5] Jobs To Be Done framework — https://shubhamsharan.co/frameworks/jobs-to-be-done/
[6] Product Design & Development handoff — https://figr.design/blog/product-design-development
[7] Accessibility and Design Systems at Scale (WCAG 2.2, tokens) — https://app.skillstechtalk.com/lessons/fe-accessibility-and-design-systems/read
[8] Nielsen's 10 Usability Heuristics / heuristic evaluation — https://ux.detroit3d.com/foundations/usability-heuristics.html
[9] Heuristic Evaluation guide — https://lensux.com/heuristic-evaluation/
[10] WCAG 2.2 accessibility in design systems — https://mohin.uxatom.com/blog/design-system-guide/accessibility-in-design-systems/
[11] Davis Design System accessibility (WCAG 2.2 AA) — https://davis.libretexts.org/docs/guides/accessibility
[12] HEART metrics + design handoff checklist — https://pm-master-handbook-varun.netlify.app/m05.html
[13] Linear Design Breakdown — https://www.925studios.co/blog/linear-design-breakdown-saas-ui-2026
[14] Premium developer-tool UX blueprint (Linear/Arc/Raycast) — https://github.com/yashrao2607/fileviewer.dev/blob/HEAD/pi-research-uiux-design-trends-for-developer-tools-2024-2025-s7.md
[15] Linear Design system patterns — https://skillmd.com/skills/blink-new/linear-design
[16] Linear Design Patterns — https://skillmd.com/skills/marcus/linear-design-patterns
[17] Things 3.6 keyboard control / Type Travel — https://app.notion.com/p/Things-3-6-Reimagines-External-Keyboard-Control-on-iPad-MacStories-9ada09d8d24d497891c40f1d87cad65a
[18] Best Planner & Organizer Apps (Things/Sunsama/Amie) — https://choosemystack.com/guides/planner-apps
[19] Best Calendar Apps (Notion Calendar/Amie) — https://choosemystack.com/guides/calendar-apps
[20] LifeOS design research (Linear/Arc/Cron/Raycast/Sunsama hex & px) — https://github.com/michielmanalytics/lifeos/blob/HEAD/design-research-inspiration.md
[21] Reference SPAs: premium grammar (Linear/Arc/Raycast) — https://github.com/CasualOffice/doc-hub/blob/HEAD/docs/ui-research/01-reference-spas.md
[22] Notion design system inspiration — https://github.com/meliwat/awesome-ios-design-md/blob/HEAD/design-md/productivity/notion/DESIGN.md
[23] Notion Design Breakdown — https://www.925studios.co/blog/notion-design-breakdown
[24] Notion design system: colors, fonts — https://brands.nickharty.com/notion
[25] Premium UI research (restraint/motion/typography/color) — https://github.com/christophevanengelen/unfold/blob/HEAD/research/premium-ui-research-2025.md
[26] Material Design 3 motion tokens (Flutter) — https://pub.dev/packages/material_design/versions/0.27.0

*Benchmark hex/px values cited from secondary analyses [20][21][22][24] are directional pattern evidence, not copied brand assets; Daftar-e Shab tokens in §5 are original to Personal OS.*

---

## 11. Orbit interaction model (v2, 2026-12-24) — implemented

User verdict on v1: "UX is still the same — sidebar and the way of
working in each section are the same. More creative, more professional,
least complexity, not like ordinary websites." Correct: v1 changed
the frame and palette, not the interaction model. v2 changes the model.

### 11.1 Research synthesis (steal / don't steal)

- **Arc Spaces** — context switching with color identity; steal
  Area-as-room, don't steal the permanent sidebar.
  https://supasidebar.com/blog/what-is-arc-browser-sidebar-2026
- **Raycast** — one gesture: hotkey, type, Enter; steal command-first
  creation/search, don't go command-only (clickable path always exists).
  https://builtux.com/raycast-command-bar-ux-keyboard-first-navigation-2026/
- **Things 3 Magic Plus / Type Travel** — metadata from place, not
  forms; steal drag-to-place + type-anywhere.
  https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/
- **Sunsama** — drag tasks onto the day, capacity honesty, ritual;
  steal capacity + next-action, don't force the ritual.
  https://help.sunsama.com/docs/usage-guides/timeboxing/
- **Amie** — calendar as life canvas, color = organization; steal
  per-Area jewel identity, don't steal playful clutter.
  https://blakecrosley.com/guides/design/amie
- **Linear** — C create anywhere, G+key navigate, Space peek, Cmd+K
  escape hatch; steal ~10 shortcuts, not 100+.
  https://showkeypress.com/linear-keyboard-shortcuts-mac
- **Heptabase/tldraw/Milanote** — spatial cards, board = view not
  container, line = real relation; steal for Canvas/constellation,
  don't make infinite canvas the home (daily tasks/money/habits get lost).
  https://www.workflowpicks.com/reviews/heptabase-review/
- **Orbit/radial dock** — 3–6 actions around an anchor; steal floating
  dock with center composer orb.
  https://someuiux.ventrarocket.vn/docs/orbit-menu
- **Inspector / master-detail drawer** — detail without page-hopping.
  https://sokolinski.com/skille/en/s/apple-hig-inspectors-5a1968
- **Todoist Quick Add** — one natural line parsed into structure, with
  visible parse chips and undo; steal for the universal composer.
  https://www.mattering.io/automations/mcp/todoist/

### 11.2 The model: one stage + one composer + one dock

```
┌ Thread bar: orb · trail (Today › Room › Project) · area dots · [Create anything… /] · search · bell · account
│
│   STAGE (the room/lens you are in — Today / Week / Area room /
│          Project workspace / Goals / Money river / Habits …)
│
└ Orbit dock (floating): Today Week Rooms Projects [ + ] Goals Money Habits All
```

- **No sidebar, no rail, no drawer, no bottom nav.** Primary
  navigation is the floating orbit dock (lenses, not modules); the
  raised center orb is the universal composer — creation is the
  center of the system. Every route remains reachable via the All
  sheet (grouped index) and the Ctrl+K palette; deep links unchanged.
- **Universal composer** (`/`, Ctrl+J, orb, pill): one line creates
  task / expense / income / note / event / project / goal / habit /
  person / area. A number in the line means money (fa/en digits,
  تومان×10, هزار/میلیون parsed, shown as a chip before Enter).
  Context is prefilled from place: opened inside an Area room or
  Project workspace, the item belongs there — metadata from place,
  not dropdowns. Advanced fields collapsed behind "More"; full form
  remains one tap away in its section.
- **Today Room**: editorial Jalali hero + Next Action strip (one
  action, one tap done, inbox triage count) + Area Constellation
  (rooms as orbiting bodies sized by content; click to enter) +
  saffron-thread timeline. No KPI card grid.
- **Area = room**: aggregate of everything + direct-add composer
  scoped to the room; area dots in the thread bar switch rooms.
- **Project = living workspace**: identity header + "add to this
  project" composer strip (task/expense/income/note/goal/person,
  scoped) + lenses (overview/tasks/milestones/finance/goals/people/
  notes-files/timeline/related) on one surface.
- **Finance = money river**: In → Kept → Out nodes with direct
  labels; both banks are quick-add (income/expense composer).
  Envelopes/budgets remain as lenses below.
- **Goals/Habits/People/Projects/Areas**: primary create = composer;
  goal tree, habit heatmap (one-tap check), people rhythm, week
  board drag and Jalali calendar remain as their lenses.
- **Focus mode** (Ctrl+.): dock and thread bar vanish, column
  narrows. **Shortcuts**: `/` composer, Ctrl+K palette, Ctrl+J
  composer, Ctrl+. focus, `?` help, Esc close. Every action also
  clickable; keyboard is an accelerator, never a requirement.

### 11.3 Complexity budget (clicks, typing excluded)

| Task | Before (sidebar+page+dialog) | After (orbit) |
|---|---|---|
| Capture task | ~5–7 + page change | 1 (orb/pill → type → Enter); 0 with `/` |
| Log expense | ~5–6 | 1 ("۲۵۰هزار قهوه" → Enter) |
| Task inside project | ~6–8 | 1 (composer in project strip) |
| Expense inside project/area | ~6–8 | 1 (scoped composer) |
| Check habit | ~3 | 1 (today strip / habits lens) |
| Find anything | ~4–6 | 1 (Ctrl+K → type → Enter) |
| Enter an Area room | sidebar hunt | 1 (constellation body or thread-bar dot) |
| Plan the day | ~10–20 | Next Action + week-board drag |

Acceptance: no daily task over 2 clicks or 1 drag; no creation
requires a form dialog; no detail requires leaving the room to
create its children.

### 11.4 Honest limits

Inspector drawer for every entity (detail without navigation) and
drag-to-place Magic Plus are designed above but not yet built;
detail pages remain, now framed as rooms/lenses with scoped
composer strips. Canvas/Notes/People/AI inherit shell + composer;
their inner interaction is unchanged this pass.

### 11.5 Vertical customizable dock with semicircle sub-options (2026-12-25)

Per sooz: the dock moves to the side, vertical on computer
(logical start by default — right in fa RTL, left in en; switchable
to end), compact bottom dock on phone (five lenses). Hovering a
dock item on desktop (140ms intent, 320ms grace) or tapping it on
mobile fans its sub-options out in a semicircle beside the item:
Today (next step/rituals/inbox/capture), Week (board/calendar/
hourly/Gantt/tasks), Rooms (user areas + new), Projects (recent +
new), + orb (all composer kinds), Goals, Money (river/expense/
income/envelopes/budgets), Habits, All (notes/people/canvas/AI/
settings/customize). Desktop click still navigates; mobile first
tap opens the arc, first arc option is the main lens; Esc/tap-away
closes; focus opens for keyboard users; reduced motion respected.

Customization (long-press/right-click dock, All arc, account menu):
drag reorder, show/hide (orb and All locked), side start/end, size
comfortable/compact, labels on/off, reset. Persisted locally and
synced per user via `UserSettings.dock_config` (core migration
0009, guarded).

## 11.6 Dock semicircle format — research & fix (2026-12-25)

User screenshots showed the + orb arc (10 labelled pills on a fixed
108px radius) stacking/clipping labels, and a 2-item Rooms arc
scattered to the extremes. Root cause: neighbouring pill centres
were ~30px apart on the chord while pills are 44px tall, and wide
pills centred on an arc converge horizontally near its ends.

Research: pie/marking menus are ~15% faster than linear menus with
fewer errors (Callahan/Hopkins/Weiser/Shneiderman, CHI 1988), but
Kurtenbach & Buxton found errors climb past 8 items / 2 levels;
Blender caps pie menus at 8 directions (PIE_MAX_ITEMS); Material
speed dials hold 3–6 actions and labels must stay visible on touch.
Sources: https://oceanbreeze.io/blog/what-is-a-radial-menu/ ·
https://m2.material.io/design/components/buttons-floating-action-button.html ·
https://mui.com/material-ui/react-speed-dial/ ·
https://superhivemarket.com/products/octopie/docs

Candidates compared:
1. **Pills centred on a bigger arc** — still converges at the ends;
   labels overlap unless radius is huge. Rejected (tried, screenshot
   proof).
2. **Sector wedge wheel** — labels inside 19° wedges are too narrow
   for fa/en words; icon-only hurts discoverability. Rejected.
3. **Two concentric rings (5+5)** — doubles scanning, breaks the
   one-direction-one-action muscle memory. Rejected.
4. **Arc-rail fan (chosen, desktop)** — pill inner edges follow a
   semicircle curve (bulge max in the middle), rows keep a fixed
   54px pitch so overlap is geometrically impossible; 2 items form
   a compact pair; fan centre shifts to fit top/bottom dock items.
   **Mobile:** round 58px icon+label buttons centred on a true
   semicircle, radius derived from a 57px minimum chord, clamped
   to fit 390px.
5. The + orb drops from 10 to 8 entries (7 frequent kinds + More…,
   which opens the composer where habit/person/area live), matching
   the 8-direction cap.
