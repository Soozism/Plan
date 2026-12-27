# Architecture

## Overview

```
Flutter (web/Android/Windows) ──HTTPS──► Django API ──► PostgreSQL
AI agent ──MCP (Bearer PAT)──► MCP server ──loopback──► Django API
Celery worker + beat ──► Valkey (broker/cache), U3 (attachments)
```

In production all server roles run in **one Altare app**
(`APP_ROLE=all`): a single uvicorn process serves Django and mounts MCP
at `/mcp` (+ `/healthz`) via `deploy/altare/combined_asgi.py`; Celery
worker and beat run as sibling processes from the entrypoint. The MCP
server talks back to the same process over loopback
(`PERSONAL_OS_API_URL=http://127.0.0.1:$PORT`), which imposes two rules
learned the hard way:

1. Token validation must run in a thread (`asyncio.to_thread`); a
   blocking loopback call deadlocks the single-worker event loop.
2. ASGI lifespan must reach the MCP app so the SDK session manager
   starts; otherwise every authenticated request fails with
   “Task group is not initialized”.

## Backend — modular monolith

Django 5 + DRF, one module per domain under `backend/modules/`:
`identity, core, planner, projects, goals, habits, finance, people,
notes, notifications, attachments, analytics, relations, search, ai,
voice`. Shared infrastructure (events, database guards, Jalali
utilities, middleware) lives in `backend/shared/`.

Rules:

- **Owner isolation everywhere.** Every query is scoped to the owner;
  cross-owner access returns 404, tested.
- **Areas are the thread.** Tasks, projects, goals, habits, events,
  notes, people and finance can carry one optional primary Area;
  `GET /api/v1/core/areas/{id}/aggregate/` powers the Area dashboard
  room (pulse score, attention list, KPIs, money/life/work lenses).
- **Typed links** (`relations`) connect entities (`belongs_to`,
  `blocks`, `waiting_on`, `funds`, `serves`, `involves`, `mentions`);
  rollups are computed on read, never stored counters.
- **Money** is decimal, currency IRR by default; amounts serialize as
  strings where precision matters.
- **Dates:** backend ISO Gregorian; Jalali conversion is a
  presentation concern (`frontend/lib/core/utils/jalali.dart`,
  `backend/shared/utilities/jalali.py`). Anchor: 2026-12-23 = 1405-10-02.
- **Migration guards** (`backend/shared/database/migration_guards.py`)
  make historical migrations idempotent against drifted databases.
  Never delete this file; never `--fake` these migrations.
- **Auth:** JWT sessions for humans; Personal Access Tokens (SHA-256
  hash stored, shown once, read/write scopes, expiry, revocation) for
  MCP. PATs cannot mint credentials or change passwords.

## Frontend — Orbit model

Flutter + Riverpod + go_router. No sidebar: a floating **Orbit dock**
(vertical on desktop, customizable order/visibility/side/size/labels,
persisted per user in `UserSettings.dock_config`; compact bottom dock
on mobile) with arc-rail fan sub-options. A universal one-line composer
(`/`, Ctrl+J, + orb) creates any entity, parses Persian amounts
(«۲۵۰هزار قهوه» → expense), and scopes to the current Area/project.
Today room, Area rooms, project hub, money river. See
[DESIGN-SYSTEM.md](DESIGN-SYSTEM.md).

## MCP

`mcp_server/` uses the official Python SDK. Streamable HTTP at
`POST /mcp` with mandatory Bearer PAT; stdio for local clients. 582
tools = 560 registry tools generated from the API surface + 22
convenience tools; 655/678 operations covered (96.6%). The 23 excluded
operations are credential/security only. Delete tools require
`confirm=true`; read-only tokens cannot write; every write is
audit-logged. See [MCP.md](MCP.md) and [MCP-COVERAGE.md](MCP-COVERAGE.md).
