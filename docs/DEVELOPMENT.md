# Development guide

## Branch flow

- `master` is production: every push builds images. Do not push
  experiments there.
- Work on `dev` (or feature branches), verify, then merge to `master`
  in one deliberate push and watch Actions go green.
- File deletion is sensitive in this project: leave dead code in place
  and note it unless deletion is explicitly approved. `.bak-*` files
  are local backups; never commit them.

## Local run

Backend (PostgreSQL required for honest migration tests — SQLite has
hidden Postgres-only deferred-SQL failures before):

```bash
cd backend && python -m pytest        # 453 tests
python manage.py migrate && python manage.py runserver
```

Frontend:

```bash
cd frontend
python ../tool/fetch_fonts.py         # real Vazirmatn/Inter, see below
flutter pub get --enforce-lockfile
flutter analyze && flutter test       # 440 tests
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

MCP locally: stdio transport with the PAT in env, or
`docker-compose.mcp.yml` (localhost:8765). `PERSONAL_OS_READ_ONLY=1`
forces read-only.

## Fonts

`tool/fetch_fonts.py` downloads the real Vazirmatn and Inter files.
Run it before any build; CI and `Dockerfile.web` already do. The repo
once contained identical placeholder font files that rendered all
Persian text as boxes on web — if Persian shows as ▯, fonts are wrong.

## Verification standard

Before calling anything done:

1. `flutter analyze` clean, `flutter test` green, backend pytest green.
2. Migrations on real PostgreSQL: fresh migrate + second run no-op,
   `makemigrations --check` clean.
3. Web build `--no-web-resources-cdn` succeeds.
4. Drive the real UI (headless browser against a locally served build
   + local backend): register, login, create/edit in each module,
   settings/token copy, search. API-only tests have missed UI bugs
   (global search 400, placeholder fonts) — click the buttons.
5. State plainly what remains unverified (real device, production
   data, hardware).

## Conventions

- Define the finished system first, phase it, implement phases exactly.
- Tests from real-world duties/operations/events; TDD/DDD/Clean
  Architecture where they pay.
- No hardcoded personal content or seeded Areas/goals.
- Jalali + Rial in UI always; see DESIGN-SYSTEM.md.
- Secrets never in git or chat; PATs only via secure entry.
