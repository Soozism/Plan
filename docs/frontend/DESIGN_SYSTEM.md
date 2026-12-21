# Personal OS — Frontend Design System

Status: **v1 specification, implementation in progress**
Owner: Frontend
Source of truth for: color, type, spacing, elevation, motion, component anatomy.

Every value below is implemented as a Dart constant in
`lib/core/design_system/`. Feature widgets must reference tokens, never literals.

---

## 1. Visual direction

**Name:** Ink & Slate.

Personal OS is a workspace the owner lives in for hours a day. The design goal is
*calm density*: a great deal of information, arranged so the eye is never fighting
the interface. That rules out heavy color, gradients, floating cards on gradients,
and decoration that competes with content.

Three rules drive every screen:

1. **One accent, used as a signal.** Color marks *state and action*, not structure.
   Structure is expressed by hairlines, spacing and type weight.
2. **Edges, not boxes.** Separation comes from 1px rules and background steps, not
   from nested bordered containers. A card is a surface change plus one hairline,
   never a bordered box inside another bordered box.
3. **Numbers are first-class.** Finance, time and progress get tabular figures,
   fixed-width alignment and a dedicated numeric type scale.

Deliberate anti-patterns we do **not** ship: gradient hero panels, glassmorphism,
colored left border on every card, drop shadows above 1 level, icon-only primary
actions without tooltip+label on desktop, more than two font families.

---

## 2. Color

### 2.1 Neutral ramp (light)

| Token | Hex | Use |
|---|---|---|
| `canvas` | `#F7F7F5` | App background |
| `surface` | `#FFFFFF` | Content panels, sidebar |
| `surfaceSunken` | `#F1F1EE` | Wells, table headers, inactive tabs |
| `surfaceRaised` | `#FFFFFF` + shadow-1 | Popovers, dialogs, menus |
| `border` | `#E4E4DF` | Default hairline |
| `borderStrong` | `#CFCFC8` | Input borders, focus-adjacent |
| `divider` | `#EDEDE9` | Row separators inside a panel |
| `textPrimary` | `#16181A` | Headings, values |
| `textSecondary` | `#5B6066` | Labels, metadata |
| `textTertiary` | `#8A9096` | Hints, timestamps, disabled labels |

### 2.2 Neutral ramp (dark)

| Token | Hex |
|---|---|
| `canvas` | `#101113` |
| `surface` | `#17191C` |
| `surfaceSunken` | `#1D2024` |
| `surfaceRaised` | `#22262B` |
| `border` | `#2A2F35` |
| `borderStrong` | `#3A4048` |
| `divider` | `#24292E` |
| `textPrimary` | `#F2F3F4` |
| `textSecondary` | `#A3AAB2` |
| `textTertiary` | `#767D86` |

### 2.3 Accent and semantics

| Token | Light | Dark | Meaning |
|---|---|---|---|
| `accent` | `#2F6F62` | `#4E9C8B` | Primary action, current selection, focus ring |
| `accentHover` | `#28605228` overlay | `#5CAB9A` | Hover of accent surfaces |
| `accentSubtle` | `#E7F0ED` | `#1C2C29` | Selected row, active nav item |
| `accentText` | `#22564B` | `#8FCDBE` | Accent-colored text on subtle bg |
| `success` | `#2C7A4B` | `#5BB37D` | Completed, positive delta |
| `warning` | `#9A6516` | `#D8A council` | Due soon, budget 80% |
| `error` | `#B3261E` | `#F2857C` | Failed, over budget, destructive |
| `info` | `#2A5C8A` | `#7FB2DC` | Neutral notice |
| `focusRing` | `#2F6F62` @ 40% | `#4E9C8B` @ 55% | 2px outer ring |

Accent is **teal-green**, chosen over the default SaaS indigo so the product does not
read as a template, and because it pairs cleanly with the finance palette without
competing with red/green gain-loss semantics.

### 2.4 Data visualization palette

Ordered categorical, accessible in both themes, max 8 series:

`#2F6F62` `#2A5C8A` `#9A6516` `#6B4E8F` `#B3261E` `#3E6B2C` `#8A4B2A` `#4F5B66`

Rules:
- Financial deltas use `success`/`error` only; never a categorical hue.
- Charts never rely on hue alone: series get distinct dash patterns or direct labels.
- Gridlines use `divider`; axes labels use `textTertiary` at 11/12px.

### 2.5 Usage limits

- Accent may cover at most ~5% of a screen's pixels.
- Never more than one accent-filled button per view region.
- Semantic colors are never used decoratively.

---

## 3. Typography

### 3.1 Families

| Role | Family | Notes |
|---|---|---|
| Latin UI + prose | **Inter** (variable, bundled) | `ss01` on, tabular figures available |
| Persian UI + prose | **Vazirmatn** (bundled) | Correct Persian shaping, `locl` for Farsi digits |
| Numeric/finance | Inter with `fontFeatures: [tnum]` | All monetary and duration values |
| Code / agent output | **JetBrains Mono** (bundled) | Code blocks in AI answers and notes |

Fonts are shipped as assets under `assets/fonts/`. We never depend on
browser-installed fonts. The Persian family is applied automatically when
`Locale.languageCode == 'fa'` via the theme's `fontFamilyFallback` and an explicit
per-script `TextTheme` swap.

### 3.2 Scale

| Token | Size / line / weight | Use |
|---|---|---|
| `display` | 32 / 38 / 600, -0.02em | Overview hero metric, empty-state titles |
| `pageTitle` | 22 / 28 / 600, -0.01em | Screen title |
| `sectionTitle` | 15 / 22 / 600 | Panel headers |
| `heading` | 14 / 20 / 600 | Card titles, dialog titles |
| `body` | 14 / 21 / 400 | Default content |
| `bodySecondary` | 13 / 19 / 400 | Descriptions, table cells |
| `caption` | 12 / 16 / 400 | Metadata, helper text |
| `label` | 12 / 16 / 500, 0.01em | Field labels, nav group titles, table headers (uppercase optional) |
| `numericLarge` | 28 / 34 / 600, tnum | Balance, totals |
| `numeric` | 14 / 20 / 500, tnum | Table amounts, durations |

Persian scale is the same sizes with 1.08× line-height to accommodate diacritics
and descenders.

### 3.3 Rules

- Two weights per screen region maximum (400 + 600). Medium 500 only for labels.
- No text below 12px anywhere; 11px reserved for chart axis labels only.
- Numerals: Latin digits in `en`, Persian digits in `fa`; both always tabular in
  numeric contexts. Currency symbol placement follows the locale
  (`$1,200.00` / `۱٬۲۰۰٫۰۰ $`).
- Line length for prose (notes, AI answers) capped at 72ch.

---

## 4. Spacing, radius, elevation

### 4.1 Spacing scale (4px base)

`2, 4, 6, 8, 12, 16, 20, 24, 32, 40, 48, 64`

Named: `xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`, `xxl=32`, `xxxl=48`.

Layout constants:
- Sidebar width: `264` expanded, `72` rail.
- Header height: `56`.
- Content gutter: `24` desktop, `16` tablet, `12` mobile.
- Panel padding: `16` (compact lists `12`, dashboard panels `20`).
- Form row gap: `16`; label-to-field gap `6`.
- Table row height: `44` comfortable, `36` dense.
- Max content width: `1440`, centered beyond that.

### 4.2 Radius

`sm=6` (inputs, badges), `md=8` (buttons, cards), `lg=12` (dialogs, sheets),
`full=999` (avatars, pills). One radius per component class — never mixed inside a
single surface.

### 4.3 Elevation

| Level | Shadow | Use |
|---|---|---|
| 0 | none | Panels, sidebar, page content |
| 1 | `0 1px 2px rgba(16,18,26,.06), 0 1px 3px rgba(16,18,26,.04)` | Popover, dropdown, sticky header on scroll |
| 2 | `0 8px 24px rgba(16,18,26,.10)` | Dialog, command palette |
| 3 | `0 16px 48px rgba(16,18,26,.16)` | Modal sheet (mobile) |

Dark theme replaces shadows with a 1px `borderStrong` outline plus a lighter
surface step; shadows are invisible on dark backgrounds.

---

## 5. Motion

| Token | Duration | Curve | Use |
|---|---|---|---|
| `instant` | 90ms | linear | Hover, focus |
| `fast` | 140ms | `easeOutCubic` | Button press, toggle |
| `base` | 200ms | `easeOutCubic` | Panel open, nav expand, tab switch |
| `slow` | 320ms | `easeInOutCubic` | Sheet, dialog, route transition |
| `emphasized` | 480ms | `easeOutQuint` | Dashboard metric count-up (once) |

Rules: motion only for spatial continuity (something appearing, moving, or
dismissing). No entrance animation on lists the user sees every day. All motion
respects `MediaQuery.disableAnimations`; when reduced motion is on, durations
collapse to `Duration.zero` and only opacity changes remain.

---

## 6. Components

Each component is a single reusable widget in `lib/core/design_system/components/`
with a documented API. Feature code composes these; it does not restyle them.

### 6.1 Buttons

| Variant | Height | Padding | Use |
|---|---|---|---|
| `primary` | 36 | 14 h | The one action that advances the flow |
| `secondary` | 36 | 14 h | Alternate action, bordered `border` |
| `ghost` | 36 | 10 h | Inline actions, toolbar |
| `danger` | 36 | 14 h | Destructive confirm only |
| `link` | 20 | 0 | Tertiary navigation |

States: default, hover (`surfaceSunken` fill for secondary/ghost), pressed
(2% darken), focus (2px `focusRing` offset 2), disabled (40% opacity, no hover),
loading (spinner replaces label, width locked, input blocked).
Minimum touch target `44×44` on touch platforms; visual height may stay 36.

### 6.2 Inputs

Height `36`, radius `sm`, `border` default, `borderStrong` hover, accent ring on
focus, `error` border + 12px message below. Label above, helper below. No floating
labels. Text fields support prefix icon, suffix action, and character counter.
Search fields add a `⌘K`-style keycap hint on desktop and a clear button when
non-empty.

### 6.3 Selection controls

Checkbox `16`, radio `16`, switch `32×18`, segmented control height `32` with a
sliding `surface` pill. Multi-select uses a checkbox list inside a popover with
"Select all" and an applied-count footer.

### 6.4 Date and time

- Date picker: month grid, 32px cells, week starts per locale (Sat for `fa`),
  Persian calendar in `fa` locale.
- Time picker: 15-minute snapping with a typed-input fallback.
- Date range: two-month popover on desktop, single-month sheet on mobile, with
  preset chips (Today, Last 7 days, This month, Last month, This year, Custom).

### 6.5 Overlays

| Component | Desktop | Mobile |
|---|---|---|
| Dialog | centered, max 480 wide, radius `lg` | full-screen sheet |
| Drawer / side panel | right-side (LTR) 420 wide, edge-to-edge scroll | bottom sheet, 92% height |
| Menu / context menu | anchor-aligned popover, elevation 1 | bottom action sheet |
| Tooltip | 400ms delay, 12px, `surfaceRaised` | long-press |

RTL mirroring: side panels and drawers open from the **start** edge in both
directions; chevrons and "back" icons mirror; media/play icons do not.

### 6.6 Data display

- **Table**: header `label` on `surfaceSunken`, sticky header, row hover
  `surfaceSunken` @ 50%, zebra off, right-aligned numerics, per-column sort
  indicator, column visibility menu, sticky first column on wide tables.
  Below `md` breakpoint tables become stacked record cards.
- **Badge / status**: 20px pill, dot + label, semantic tint at 12% background.
- **Avatar**: 24/32/40, initials fallback derived from name, deterministic hue
  from id.
- **Progress**: linear 4px track for budgets/goals; circular 20px ring for compact
  metrics. Over-100% states turn `error`.
- **Charts**: no chart junk. Axis lines only where needed, direct labels preferred
  over legends for ≤3 series, tooltip on hover/long-press, empty state with the
  reason, and a skeleton at the chart's exact height while loading.

### 6.7 States

Every data-bound region ships four states, implemented by one shared
`AsyncRegion<T>` widget:

| State | Rendering |
|---|---|
| loading | skeleton matching final geometry (never a centered spinner in a panel) |
| empty | icon-less headline + one sentence + primary action; distinguishes "nothing yet" from "no matches for filters" |
| error | plain-language message, error code, Retry button, "Copy details" |
| data | content |

### 6.8 Feedback

- Toast: bottom-start desktop, above nav on mobile, 4s, max one action.
- Inline save state (notes): `Saving…` → `Saved 12:04` → `Couldn't save — Retry`.
- Confirmation: destructive actions require typed confirmation only when the action
  is irreversible and affects money or >10 records; otherwise a dialog with the
  exact entity name and count.

---

## 7. Accessibility

- Contrast: body text ≥ 4.5:1, large text ≥ 3:1, UI borders ≥ 3:1 against adjacent fill.
- Focus is always visible and never removed; logical traversal order follows visual order.
- Every icon-only control has a semantic label; every chart has a text summary in semantics.
- Keyboard: `Tab` traversal, `Esc` closes overlays, `Enter`/`Space` activates,
  arrow keys move within lists/menus/tabs, `⌘/Ctrl+K` search, `⌘/Ctrl+J` quick capture,
  `?` shortcut help.
- Touch targets ≥ 44×44; nothing critical is hover-only.
- Text scaling up to 200% must not clip: layouts use wrapping, not fixed heights,
  for anything containing text.

---

## 8. Theming contract

`AppTheme.light()` / `AppTheme.dark()` return a `ThemeData` built from
`DesignTokens` + a `ThemeExtension<AppColors>` so widgets read
`context.colors.accentSubtle`, never a hex literal. Adding a token means adding it
to the extension, both themes, and the contrast test.

## 9. Change log

| Date | Change |
|---|---|
| 2026-12-19 | Initial system specified (v1). |
