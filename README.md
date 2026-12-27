# Personal OS

A personal operating system: tasks, projects, goals, habits, finance,
people, notes, calendar and Areas in one place, with an MCP server so an
AI agent can operate it on the owner's behalf.

- **Backend:** Django/DRF modular monolith (`backend/`), PostgreSQL,
  Redis/Valkey, Celery.
- **Frontend:** Flutter (`frontend/`), web + Android + Windows, fa/en,
  Jalali calendar and Rial (IRR) in every locale.
- **MCP:** `mcp_server/` — 582 tools, full API parity minus credential
  operations. See [docs/MCP.md](docs/MCP.md).

## Documentation

| Doc | Contents |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | System shape, modules, data rules |
| [docs/DESIGN-SYSTEM.md](docs/DESIGN-SYSTEM.md) | «دفتر شب» + Liquid Glass, tokens, motion |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | Altare single-app runbook, VPS frontend, app builds |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | Local run, branch flow, tests, fonts |
| [docs/MCP.md](docs/MCP.md) | Tokens, scopes, exclusions, client notes |
| [docs/MCP-COVERAGE.md](docs/MCP-COVERAGE.md) | Operation-by-operation coverage matrix |
| [docs/LIMITATIONS.md](docs/LIMITATIONS.md) | Known limitations and open items |

## Production shape (summary)

One Altare app (`APP_ROLE=all`: API + Celery worker/beat + MCP on one
port) behind `https://plan-api.go.altare.global`, managed PostgreSQL,
Valkey and U3 storage, and the Flutter web build in Docker on a VPS.
Details and hard-won operational notes: [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

## Ground rules

- No hardcoded personal content; Areas/goals/etc. are user-created.
- Jalali dates and Rial amounts in the UI in both locales; backend
  stores ISO Gregorian dates and decimal money.
- Deletes through MCP require explicit confirmation; credential
  operations are never exposed to MCP.
