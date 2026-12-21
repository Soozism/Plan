# Resume Guide

Read this first when continuing in a new session. It tells you the minimum it takes
to pick up without re-discovering anything.

## 1. Fixed facts

| Thing | Where |
|---|---|
| Repo root | `C:\Users\soozism\Projects\Plan` (not a git repo at time of writing) |
| Backend | Django app under `backend/`; API base `/api/v1/` |
| Flutter project root | `frontend/` |
| Flutter SDK | `C:\Users\soozism\flutter\bin\flutter.bat` — Flutter 3.50.3 / Dart 3.14.3 (NOT on PATH) |
| Docs | `docs/frontend/` |
| Toolchains (last check 2026-12-19) | Web: Chrome/Edge ready. Android SDK and Visual Studio **not installed** on this host → no APK/Windows build. iOS/macOS/Linux untested. |
| Flutter 3.50 API | `package:flutter/material.dart` is deprecated; Material widgets come from `package:material_ui/material_ui.dart`, Cupertino from `package:cupertino_ui/cupertino_ui.dart`. All app code imports `material_ui`. Riverpod 3: use `AsyncValue.value` (no `valueOrNull`), `Override` from `flutter_riverpod/misc.dart`. |

Environment quirks:
- Flutter is not on `PATH`; call the full path or set
  `$env:Path = "C:\Users\soozism\flutter\bin;" + $env:Path`.
- Shell is PowerShell on Windows.
- No git repository: before large edits, copy or init version control yourself; do
  not run `git` commands that assume a repo.
- Prefer the temp dir `C:\Users\soozism\AppData\Local\Temp\opencode` for scratch files.

## 2. Resume procedure (do this every session, in order)

1. `Get-ChildItem docs/frontend` and read, in this order:
   `IMPLEMENTATION_STATUS.md` → `KNOWN_ISSUES.md` → `API_INTEGRATION.md` →
   `ARCHITECTURE.md` (only § changed since last time) → `CHANGELOG.md` (tail).
2. Inspect `frontend/` for what actually exists. Compare against
   `IMPLEMENTATION_STATUS.md` — **code is truth, not docs**. If the doc says
   "done" and the code disagrees, fix the status first.
3. Run verification before writing anything new:
   ```
   $env:Path = "C:\Users\soozism\flutter\bin;" + $env:Path
   cd frontend
   flutter pub get
   flutter analyze
   flutter test
   ```
   Record failures verbatim in `IMPLEMENTATION_STATUS.md` before fixing.
4. Open `IMPLEMENTATION_STATUS.md` § "Next task" and continue from the first
   unchecked item. If the section is missing, derive it from `MASTER_PLAN.md` §2
   by comparing phases against the status table.
5. After each completed unit: update `IMPLEMENTATION_STATUS.md` (evidence row),
   append to `CHANGELOG.md` if files added/renamed or a dependency changed, update
   `KNOWN_ISSUES.md` if a limitation was added/removed, and rewrite "Next task".
   Leave the repo in a compiling state (`flutter analyze` clean) before stopping.

## 3. Verification commands

| Purpose | Command (cwd `frontend`) |
|---|---|
| Dependencies | `flutter pub get` |
| Analyze | `flutter analyze` |
| Tests | `flutter test` |
| Web build | `flutter build web --release` |
| Integration tests (web) | `flutter test integration_test -d chrome` |
| Windows build | `flutter build windows` |
| Android build | `flutter build apk --debug` (requires Android SDK) |
| iOS/macOS/Linux | require those toolchains; check with `flutter doctor` and record absence in KNOWN_ISSUES |

Never write "build passes" unless the command ran and exited 0 in this
environment. If a toolchain is missing, record it as unverified.

## 4. What to never redo

- Do not re-create `docs/frontend/*` from scratch; edit in place.
- Do not re-fetch the Flutter SDK if `C:\Users\soozism\flutter\bin\flutter.bat`
  responds to `--version`.
- Do not re-run a bare `flutter create .` over `frontend/` without a backup: the
  Dart sources and `pubspec.yaml` were hand-written before the first SDK run and
  `flutter create` may overwrite `pubspec.yaml`, `lib/main.dart` and platform
  runner files. Generate only the missing platform folders, e.g.
  `flutter create --platforms=web,android,windows,ios --project-name personal_os --org com.personalos .`
  and diff/restore `pubspec.yaml` and `lib/` afterwards.
- L10n is generated (`l10n.yaml`, `lib/app/localization/app_{en,fa}.arb` → `lib/app/localization/generated/`).
  The `generated/` folder is produced by `flutter pub get`/`flutter gen-l10n`; do not hand-edit it.
- Do not introduce mock data into `lib/`. Test doubles live in `test/`.
- Localization is mixed (KI-031): screens added from Session 2 onward use ARB keys
  in both `en` and `fa` (parity 776/776 at session 8); older screens (task
  editor/detail dialogs, quick capture kinds, overview notes/messages) still have
  hard-coded English. Every new string goes into both `app_en.arb` and
  `app_fa.arb`, then run `flutter gen-l10n`.
- `TaskRow` currently lives in `lib/features/overview/presentation/overview_page.dart`
  and is imported by planner pages; move it to a shared widget before it grows more
  callers.
- Backend double-prefix defect: finance/goals/habits live under
  `/api/v1/{module}/api/v1/{module}/...` — use `ApiPaths.financeRoot/goalsRoot/habitsRoot`,
  never the clean `/api/v1/{module}/` path.
- Backend stub modules (notes, attachments, ai, voice, analytics, notifications,
  search) return 404; they must render backend-dependency states, never fake data.
- Settings/profile routes need a `{pk}` segment that the backend ignores
  (`/identity/me/{nil UUID}/`, `/core/settings/{nil UUID}/`; KI-022/BR-02).
- Backend BR-17: JWT access tokens carry no `session_key`, so `is_current` is
  always false and session revocation is not enforced on JWT requests. Do not
  write UI copy claiming immediate sign-out or that revoke-all spares this device.
- Current verified baseline (2026-12-21): `flutter analyze` 0 issues,
  `flutter test` 131 passed, `flutter build web --release` built. No live backend
  run (KI-024); no Android/Windows/iOS/macOS/Linux builds on this host (KI-002).
