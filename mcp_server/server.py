"""Personal OS MCP server (official MCP Python SDK, pinned in pyproject).

Transports:
  stdio            local clients; token from PERSONAL_OS_TOKEN env.
  streamable-http  remote clients (Muse); every request must carry
                   ``Authorization: Bearer pos_pat_...``. The token is
                   validated against the backend and forwarded on each
                   tool call, so scopes/owner isolation are enforced
                   by Personal OS itself. No unauthenticated access.

Env:
  PERSONAL_OS_API_URL   backend base URL (default http://127.0.0.1:8000)
  PERSONAL_OS_TOKEN     PAT for stdio mode
  PERSONAL_OS_READ_ONLY "1" disables all write tools
  MCP_HOST / MCP_PORT   HTTP bind (default 127.0.0.1:8765)
  MCP_RATE_LIMIT        HTTP requests/minute per token (default 120)
"""
import argparse
import asyncio
import contextvars
import json
import os
import time
from collections import defaultdict, deque

from mcp.server import MCPServer
from mcp.types import ToolAnnotations

from .client import ApiError, PersonalOsClient
from .operations import TOOLS as REGISTRY_TOOLS
from .tools import Tools

API_URL = os.environ.get("PERSONAL_OS_API_URL", "http://127.0.0.1:8000")
READ_ONLY = os.environ.get("PERSONAL_OS_READ_ONLY", "") in ("1", "true", "yes")

_current_token: contextvars.ContextVar = contextvars.ContextVar(
    "personal_os_token", default=None
)
_current_scopes: contextvars.ContextVar = contextvars.ContextVar(
    "personal_os_scopes", default=None
)


def _tools() -> Tools:
    token = _current_token.get() or os.environ.get("PERSONAL_OS_TOKEN", "")
    if not token:
        raise ApiError(401, "no personal access token provided")
    scopes = _current_scopes.get()
    read_only = READ_ONLY or (scopes is not None and "write" not in scopes)
    return Tools(PersonalOsClient(API_URL, token), read_only=read_only)


def build_server() -> MCPServer:
    mcp = MCPServer(
        name="personal-os",
        title="Personal OS",
        description="Areas, projects, tasks, goals, habits, finance (Rial), "
        "people, notes and calendar of the token owner's Personal OS. "
        "Dates are ISO Gregorian in the API; display Jalali to the user. "
        "Money amounts are Rial (IRR). Full human parity: every app "
        "capability is a tool, including deletes (confirm=true). Only "
        "credential/security self-escalation is excluded.",
        version="2.0.0",
    )
    read = ToolAnnotations(readOnlyHint=True, destructiveHint=False)
    write = ToolAnnotations(readOnlyHint=False, destructiveHint=False)

    @mcp.tool(annotations=read)
    def get_today_summary() -> dict:
        """Today at a glance: tasks due/overdue, events, habits, month finance (Rial), areas."""
        return _tools().get_today_summary()

    @mcp.tool(annotations=read)
    def list_areas() -> list:
        """List the user's life Areas (rooms)."""
        return _tools().list_areas()

    @mcp.tool(annotations=read)
    def get_area_dashboard(area_id: str) -> dict:
        """Full dashboard for one Area: pulse, KPIs, projects, goals, finance, habits."""
        return _tools().get_area_dashboard(area_id)

    @mcp.tool(annotations=read)
    def list_projects(area_id: str = None, status: str = None) -> list:
        """List projects, optionally filtered by area_id or status."""
        return _tools().list_projects(area_id, status)

    @mcp.tool(annotations=read)
    def get_project(project_id: str) -> dict:
        """Get one project with its progress and relations."""
        return _tools().get_project(project_id)

    @mcp.tool(annotations=read)
    def list_tasks(status: str = None, project_id: str = None,
                   area_id: str = None, search: str = None, limit: int = 50) -> list:
        """List tasks with optional status/project/area/search filters."""
        return _tools().list_tasks(status, project_id, area_id, search, limit)

    @mcp.tool(annotations=write)
    def create_task(title: str, description: str = "", due_date: str = None,
                    priority: str = None, project_id: str = None,
                    area_id: str = None) -> dict:
        """Create a task. due_date is ISO date (YYYY-MM-DD)."""
        return _tools().create_task(title, description, due_date, priority,
                                    project_id, area_id)

    @mcp.tool(annotations=write)
    def complete_task(task_id: str) -> dict:
        """Mark a task as done."""
        return _tools().complete_task(task_id)

    @mcp.tool(annotations=write)
    def update_task(task_id: str, title: str = None, description: str = None,
                    due_date: str = None, priority: str = None,
                    status: str = None) -> dict:
        """Update fields of an existing task (only provided fields change)."""
        return _tools().update_task(task_id, title, description, due_date,
                                    priority, status)

    @mcp.tool(annotations=read)
    def list_goals(area_id: str = None, status: str = None) -> list:
        """List goals with progress, optionally by area/status."""
        return _tools().list_goals(area_id, status)

    @mcp.tool(annotations=write)
    def create_goal(title: str, description: str = "", target_date: str = None) -> dict:
        """Create a goal. target_date is ISO date."""
        return _tools().create_goal(title, description, target_date)

    @mcp.tool(annotations=read)
    def list_habits() -> list:
        """List habits with streaks and today's state."""
        return _tools().list_habits()

    @mcp.tool(annotations=write)
    def check_habit(habit_id: str, completion_date: str = None, notes: str = "") -> dict:
        """Check a habit as done (today by default)."""
        return _tools().check_habit(habit_id, completion_date, notes)

    @mcp.tool(annotations=read)
    def finance_summary(start_date: str = None, end_date: str = None) -> dict:
        """Income/expense/net in Rial for a period (default: current month)."""
        return _tools().finance_summary(start_date, end_date)

    @mcp.tool(annotations=write)
    def add_transaction(kind: str, amount_rial: int, description: str = "",
                        account_id: str = None, date: str = None) -> dict:
        """Add an income or expense transaction. amount_rial is in Rial (IRR)."""
        return _tools().add_transaction(kind, amount_rial, description, account_id, date)

    @mcp.tool(annotations=read)
    def list_transactions(limit: int = 50) -> list:
        """List recent finance transactions (Rial)."""
        return _tools().list_transactions(limit)

    @mcp.tool(annotations=read)
    def list_people(search: str = None) -> list:
        """List people/contacts, optionally searching by name."""
        return _tools().list_people(search)

    @mcp.tool(annotations=read)
    def list_events(start: str = None, end: str = None) -> list:
        """List calendar events in an ISO datetime range (default: next 7 days)."""
        return _tools().list_events(start, end)

    @mcp.tool(annotations=write)
    def create_event(title: str, start: str, end: str, description: str = "",
                     location: str = "", area_id: str = None) -> dict:
        """Create a calendar event. start/end are ISO datetimes."""
        return _tools().create_event(title, start, end, description, location, area_id)

    @mcp.tool(annotations=write)
    def create_note(title: str, content: str = "", area_id: str = None) -> dict:
        """Create a note, optionally inside an Area."""
        return _tools().create_note(title, content, area_id)

    @mcp.tool(annotations=read)
    def search(query: str, types: str = None) -> dict:
        """Search across tasks, projects, goals, notes, people and habits."""
        return _tools().search(query, types)

    @mcp.tool(annotations=write)
    def quick_capture(text: str, area_id: str = None) -> dict:
        """One-line capture: Persian expense/income ('۲۵۰هزار تومان قهوه خریدم'),
        'یادداشت: ...' for a note, anything else becomes a task."""
        return _tools().quick_capture(text, area_id)


    # -- full-parity registry tools (docs/MCP-COVERAGE.md) -----------
    import inspect as _inspect

    _types = {"string": str, "integer": int, "number": float,
              "boolean": bool, "array": list, "object": dict}

    def _register(entry):
        params = []
        for name in entry["path_params"]:
            params.append(_inspect.Parameter(
                name, _inspect.Parameter.POSITIONAL_OR_KEYWORD, annotation=str))
        optional = []
        for q in entry["query"]:
            optional.append((q["name"], _types.get(q["type"], str)))
        for f in entry["body"]:
            optional.append((f["name"], _types.get(f["type"], str)))
        if entry["name"] == "upload_attachment":
            optional += [("filename", str), ("content_base64", str),
                         ("content_type", str)]
        if entry["method"] in ("POST", "PATCH") and not entry["body"]:
            optional.append(("data", dict))
        if entry["method"] == "GET":
            optional += [("page", int), ("page_size", int),
                         ("ordering", str), ("search", str),
                         ("area", str), ("status", str)]
        seen_names = {p.name for p in params}
        for name, typ in optional:
            if name in seen_names or not name.isidentifier():
                continue
            seen_names.add(name)
            params.append(_inspect.Parameter(
                name, _inspect.Parameter.POSITIONAL_OR_KEYWORD,
                default=None, annotation=typ))
        if entry["kind"] == "delete":
            params.append(_inspect.Parameter(
                "confirm", _inspect.Parameter.POSITIONAL_OR_KEYWORD,
                default=False, annotation=bool))

        def handler(**kwargs):
            return _tools().execute_operation(
                entry, {k: v for k, v in kwargs.items() if v is not None})

        handler.__name__ = entry["name"]
        handler.__signature__ = _inspect.Signature(params)
        handler.__annotations__ = {p.name: p.annotation for p in params}
        handler.__doc__ = (
            f"{entry['method']} {entry['path']} — full-parity tool. "
            + ("DELETE: requires confirm=true. " if entry["kind"] == "delete" else "")
            + ("Body fields not in the schema go in `data`. "
               if entry["method"] in ("POST", "PATCH") and not entry["body"] else "")
            + "Dates ISO Gregorian (display Jalali); money Rial (IRR).")
        annotations = ToolAnnotations(
            readOnlyHint=entry["kind"] == "read",
            destructiveHint=entry["kind"] == "delete")
        mcp.tool(name=entry["name"], annotations=annotations)(handler)

    for _entry in REGISTRY_TOOLS:
        _register(_entry)

    @mcp.resource("personalos://today", mime_type="application/json")
    def today_resource() -> str:
        """Today's summary as a resource."""
        return json.dumps(_tools().get_today_summary(), ensure_ascii=False, default=str)

    @mcp.resource("personalos://areas", mime_type="application/json")
    def areas_resource() -> str:
        """All Areas as a resource."""
        return json.dumps(_tools().list_areas(), ensure_ascii=False, default=str)

    @mcp.prompt()
    def today_brief() -> str:
        """Ask for a concise brief of today."""
        return (
            "Use get_today_summary and give me a short brief in Persian: "
            "overdue and due tasks first, then today's events, habits not "
            "done yet, and this month's finance in Rial. Suggest the single "
            "most important next action."
        )

    return mcp


class _RateLimiter:
    def __init__(self, per_minute: int):
        self.per_minute = per_minute
        self.hits = defaultdict(deque)

    def allow(self, key: str) -> bool:
        now = time.monotonic()
        bucket = self.hits[key]
        while bucket and bucket[0] < now - 60:
            bucket.popleft()
        if len(bucket) >= self.per_minute:
            return False
        bucket.append(now)
        return True


def http_app():
    """Streamable HTTP ASGI app guarded by PAT bearer auth + rate limit."""
    from starlette.responses import JSONResponse

    from mcp.server.transport_security import TransportSecuritySettings

    server = build_server()
    allowed_hosts = [
        h.strip() for h in os.environ.get(
            "MCP_ALLOWED_HOSTS",
            "plan-api.go.altare.global,plan-api.go.altare.global:*"
            ",nl-ams05.altare.global:*,localhost,localhost:*"
            ",127.0.0.1,127.0.0.1:*",
        ).split(",") if h.strip()
    ]
    app = server.streamable_http_app(
        streamable_http_path="/mcp", stateless_http=True, json_response=True,
        transport_security=TransportSecuritySettings(
            allowed_hosts=allowed_hosts,
            # Non-browser MCP clients may send an Origin we cannot
            # enumerate (e.g. a credential proxy); PAT bearer auth is
            # the real gate here, so origin validation is off.
            validate_origin=False,
        ),
    )
    limiter = _RateLimiter(int(os.environ.get("MCP_RATE_LIMIT", "120")))

    async def guarded(scope, receive, send):
        if scope["type"] == "lifespan":
            # Run the SDK session manager for the app's lifetime;
            # without this every authenticated request fails with
            # "Task group is not initialized".
            async with app.router.lifespan_context(app):
                while True:
                    message = await receive()
                    if message["type"] == "lifespan.startup":
                        await send({"type": "lifespan.startup.complete"})
                    elif message["type"] == "lifespan.shutdown":
                        await send({"type": "lifespan.shutdown.complete"})
                        return
        if scope["type"] == "http" and scope.get("path") == "/healthz":
            await JSONResponse({"status": "ok"})(scope, receive, send)
            return
        if scope["type"] != "http" or not scope.get("path", "").startswith("/mcp"):
            await app(scope, receive, send)
            return
        headers = {k.decode().lower(): v.decode() for k, v in scope.get("headers", [])}
        auth = headers.get("authorization", "")
        token = auth[7:].strip() if auth.lower().startswith("bearer ") else ""
        if not token.startswith("pos_pat_"):
            response = JSONResponse(
                {"error": "unauthorized: Bearer personal access token required"},
                status_code=401,
                headers={"WWW-Authenticate": 'Bearer realm="personal-os-mcp"'},
            )
            await response(scope, receive, send)
            return
        if not limiter.allow(token.split(".", 1)[0]):
            response = JSONResponse({"error": "rate limit exceeded"}, status_code=429)
            await response(scope, receive, send)
            return
        # Validate against the backend and learn scopes before serving.
        # In a thread: the client is synchronous, and in the single-app
        # deployment the API is this same process — blocking the event
        # loop here deadlocks the validation request against itself.
        try:
            info = await asyncio.to_thread(
                PersonalOsClient(API_URL, token).get, "/identity/tokens/me/") 
        except ApiError as error:
            status = 401 if error.status in (401, 403) else 502
            response = JSONResponse(
                {"error": "token validation failed"}, status_code=status,
                headers={"WWW-Authenticate": 'Bearer realm="personal-os-mcp"'},
            )
            await response(scope, receive, send)
            return
        token_ctx = _current_token.set(token)
        scopes_ctx = _current_scopes.set(info.get("scopes") or ["read"])
        try:
            await app(scope, receive, send)
        finally:
            _current_token.reset(token_ctx)
            _current_scopes.reset(scopes_ctx)

    return guarded


def main():
    parser = argparse.ArgumentParser(description="Personal OS MCP server")
    parser.add_argument("--http", action="store_true",
                        help="serve Streamable HTTP instead of stdio")
    parser.add_argument("--host", default=os.environ.get("MCP_HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int,
                        default=int(os.environ.get("MCP_PORT", "8765")))
    args = parser.parse_args()
    if args.http:
        import uvicorn

        uvicorn.run(http_app(), host=args.host, port=args.port, log_level="info")
    else:
        if not os.environ.get("PERSONAL_OS_TOKEN"):
            raise SystemExit(
                "PERSONAL_OS_TOKEN is required for stdio mode "
                "(create one in Personal OS Settings > Security)."
            )
        build_server().run(transport="stdio")


if __name__ == "__main__":
    main()
