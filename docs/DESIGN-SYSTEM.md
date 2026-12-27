# Design system — «دفتر شب» + Liquid Glass

## Identity

Warm paper by day, ink-night by dark. One deep-teal accent; saffron is
**only** the thread (today/now, streaks, relations). No widget hardcodes
hex; everything reads tokens from
`frontend/lib/core/design_system/tokens.dart`.

| Token | Light | Dark |
|---|---|---|
| canvas | `#EFE9DC` | `#0A0E0C` |
| sheet | `#F7F3EC` | `#101613` |
| surface | `#FFFCF7` | `#171E1A` |
| textPrimary | `#1B201D` | `#F0ECE3` |
| accent | `#0C5F56` | `#4CC2AE` |
| thread (saffron) | `#B45309` | `#E8A33D` |

Logo: a straight, tidy **P** drawn as one thick teal trace
(dark→light gradient) with four connected orbs, flat with soft shadow,
transparent background (`frontend/assets/logo.png`, generated
programmatically; launcher icons on dark `#0A0E0C`).

## Liquid Glass layer

`frontend/lib/core/design_system/components/glass.dart`:

- `GlassSurface` — backdrop blur, translucency, specular edge highlight.
- `GlassPressable` — springy press/hover compression.
- `GlassReveal` — soft entrance motion.
- `AmbientBackground` — ambient glow behind rooms.

Applied through the base surfaces, buttons and fields, the Orbit dock,
the shell, auth pages, and the theme (dialogs, bottom sheets and
snackbars are glass-styled, so all ~79 dialog/sheet call sites inherit
it). Motion is fluid and spring-based, never decorative-only: press
feedback, fan opening, room transitions.

## Locale rules (non-negotiable)

- **Jalali calendar in all locales**, Saturday-first, Persian month
  names even in English UI.
- **Rial (IRR)** in all locales; no dollars, no Toman conversion in UI
  (composer accepts Toman input ×10 and stores Rial).
- fa is RTL; dock sits at the start side (right in fa, left in en).
- Fonts: Vazirmatn (fa) + Inter (en). Real font files are fetched by
  `tool/fetch_fonts.py` before builds — placeholder fonts once shipped
  and rendered Persian as boxes; never commit placeholder fonts.
- Password fields always have a show/hide eye toggle
  (`AppTextField` adds it automatically for `obscureText`).
- Copy actions go through `copyText` with a textarea/`execCommand`
  fallback, because the Clipboard API fails on insecure (HTTP) origins.
