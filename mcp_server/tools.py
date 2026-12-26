"""Tool handlers: one method per MCP tool, pure API composition.

Kept independent of the MCP SDK so handlers are unit-testable with a
mocked client. Full human parity: every app capability has a tool,
including deletes (confirm=true required). Only credential/security
self-escalation is excluded (see docs/MCP-COVERAGE.md).
"""
import base64
import re
from datetime import date, datetime, time, timedelta, timezone

from .client import ApiError, rows

_FA_DIGITS = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789")
_AMOUNT_RE = re.compile(
    r"(\d[\d,٬]*)\s*(هزار|میلیون|میلیارد|تومان|ریال)?"
)
_EXPENSE_WORDS = ("خرید", "هزینه", "پرداخت", "خرج", "expense", "paid", "bought")
_INCOME_WORDS = ("حقوق", "درآمد", "دریافت", "income", "salary", "received")


def parse_amount_rial(text: str):
    """Parse a Persian/English amount into Rial (Toman x10)."""
    normalized = text.translate(_FA_DIGITS)
    match = _AMOUNT_RE.search(normalized)
    if not match:
        return None
    value = int(match.group(1).replace(",", "").replace("٬", ""))
    unit = match.group(2) or ""
    multiplier = {"هزار": 1_000, "میلیون": 1_000_000, "میلیارد": 1_000_000_000}.get(unit, 1)
    amount = value * multiplier
    if "تومان" in normalized and unit != "ریال":
        amount *= 10
    return amount


class Tools:
    def __init__(self, client, read_only: bool = False):
        self.client = client
        self.read_only = read_only

    def _require_write(self):
        if self.read_only:
            raise ApiError(403, "MCP server is in read-only mode")

    def _audit(self, tool, kind, entity, status="ok", detail=""):
        try:
            self.client.post("/identity/mcp-audit/", {
                "tool": tool, "kind": kind, "entity": str(entity)[:255],
                "status": status, "detail": str(detail)[:255]})
        except Exception:
            pass  # audit must never break the operation itself

    def execute_operation(self, entry, args):
        """Run one registry tool with scope/confirm/audit enforcement."""
        args = dict(args or {})
        kind = entry["kind"]
        if kind in ("write", "delete"):
            self._require_write()
        if kind == "delete" and args.pop("confirm", False) is not True:
            raise ApiError(400, "delete requires confirm=true")
        path = entry["path"]
        entity = ""
        for param in entry["path_params"]:
            value = args.pop(param, None)
            if value is None:
                raise ApiError(400, f"missing path parameter: {param}")
            entity = str(value)
            path = path.replace("{" + param + "}", str(value))
        rel = path[len("/api/v1"):] if path.startswith("/api/v1") else path
        query = {q["name"]: args.pop(q["name"]) for q in entry["query"]
                 if args.get(q["name"]) is not None}
        # common pagination/filter params the schema may not declare
        for extra in ("page", "page_size", "ordering", "search", "area", "status"):
            if entry["method"] == "GET" and args.get(extra) is not None:
                query[extra] = args.pop(extra)
        body = {}
        for field in entry["body"]:
            if args.get(field["name"]) is not None:
                body[field["name"]] = args.pop(field["name"])
        if entry["name"] == "upload_attachment":
            for key in ("filename", "content_base64", "content_type",
                        "entity_type", "entity_id", "description"):
                if args.get(key) is not None:
                    body[key] = args.pop(key)
        data = args.pop("data", None)
        if isinstance(data, dict):
            body.update(data)
        if args:
            raise ApiError(400, f"unknown arguments: {sorted(args)}")
        try:
            if entry["name"] == "upload_attachment":
                result = self._upload_attachment(body)
            elif entry["name"] == "download_attachment":
                result = self._download_attachment(entity)
            elif entry["method"] == "GET":
                result = self.client.get(rel, query or None)
            elif entry["method"] == "DELETE":
                result = self.client.delete(rel)
            elif entry["method"] == "POST":
                result = self.client.post(rel, body)
            elif entry["method"] == "PATCH":
                result = self.client.patch(rel, body)
            else:
                result = self.client.put(rel, body)
        except ApiError as error:
            if kind in ("write", "delete") and entry["name"] != "record_mcp_audit_log":
                self._audit(entry["name"], kind, entity, "error", error.status)
            raise
        if isinstance(result, list):
            result = {"results": result, "count": len(result)}
        if kind in ("write", "delete") and entry["name"] != "record_mcp_audit_log":
            if not entity and isinstance(result, dict):
                entity = str(result.get("id") or "")
            self._audit(entry["name"], kind, entity)
        return result

    def _upload_attachment(self, body):
        content_b64 = body.pop("content_base64", None)
        if not content_b64:
            raise ApiError(400, "content_base64 is required")
        return self.client.post_multipart(
            "/attachments/", body,
            body.pop("filename", "upload.bin") if "filename" in body else "upload.bin",
            base64.b64decode(content_b64),
            body.pop("content_type", "application/octet-stream")
            if "content_type" in body else "application/octet-stream")

    def _download_attachment(self, attachment_id):
        meta = self.client.get(f"/attachments/{attachment_id}/")
        raw, content_type = self.client.get_raw(
            f"/attachments/{attachment_id}/download/")
        result = {"metadata": meta, "content_type": content_type,
                  "size_bytes": len(raw)}
        if len(raw) <= 2_000_000:
            result["content_base64"] = base64.b64encode(raw).decode()
        else:
            result["note"] = "file larger than 2MB; download it in the app"
        return result

    # -- read ---------------------------------------------------------
    def get_today_summary(self):
        today = date.today()
        tasks = rows(self.client.get("/planner/tasks/", {"page_size": 100}))
        open_tasks = [t for t in tasks if t.get("status") not in ("done", "completed", "cancelled")]
        due_today = [t for t in open_tasks if str(t.get("due_date") or "")[:10] == today.isoformat()]
        overdue = [
            t for t in open_tasks
            if t.get("due_date") and str(t["due_date"])[:10] < today.isoformat()
        ]
        start = datetime.combine(today, time.min, tzinfo=timezone.utc)
        events = rows(self.client.get("/planner/calendar/", {
            "start": start.isoformat(),
            "end": (start + timedelta(days=1)).isoformat(),
        }))
        habits = self.client.get("/habits/habits/summary/")
        month_start = today.replace(day=1)
        finance = self.client.get("/finance/transactions/summary/", {
            "start_date": month_start.isoformat(), "end_date": today.isoformat(),
        })
        areas = rows(self.client.get("/core/areas/", {"page_size": 100}))
        return {
            "date": today.isoformat(),
            "tasks_due_today": due_today,
            "tasks_overdue": overdue,
            "open_task_count": len(open_tasks),
            "events_today": events,
            "habits": habits,
            "finance_month_to_date_rial": finance,
            "areas": [{"id": a.get("id"), "name": a.get("name")} for a in areas],
        }

    def list_areas(self):
        return rows(self.client.get("/core/areas/", {"page_size": 100}))

    def get_area_dashboard(self, area_id: str):
        return self.client.get(f"/core/areas/{area_id}/aggregate/")

    def list_projects(self, area_id: str = None, status: str = None):
        return rows(self.client.get("/projects/projects/", {
            "page_size": 100, "area": area_id, "status": status,
            "ordering": "-created_at",
        }))

    def get_project(self, project_id: str):
        return self.client.get(f"/projects/projects/{project_id}/")

    def list_tasks(self, status: str = None, project_id: str = None,
                   area_id: str = None, search: str = None, limit: int = 50):
        return rows(self.client.get("/planner/tasks/", {
            "page_size": min(max(limit, 1), 100), "status": status,
            "project_id": project_id, "area": area_id, "search": search,
        }))

    def list_goals(self, area_id: str = None, status: str = None):
        return rows(self.client.get("/goals/goals/", {
            "page_size": 100, "area": area_id, "status": status,
        }))

    def list_habits(self):
        return rows(self.client.get("/habits/habits/", {"page_size": 100}))

    def finance_summary(self, start_date: str = None, end_date: str = None):
        today = date.today()
        return self.client.get("/finance/transactions/summary/", {
            "start_date": start_date or today.replace(day=1).isoformat(),
            "end_date": end_date or today.isoformat(),
        })

    def list_transactions(self, limit: int = 50):
        return rows(self.client.get("/finance/transactions/", {
            "page_size": min(max(limit, 1), 100), "ordering": "-date",
        }))

    def list_people(self, search: str = None):
        return rows(self.client.get("/people/contacts/", {
            "page_size": 100, "search": search,
        }))

    def list_events(self, start: str = None, end: str = None):
        today = datetime.combine(date.today(), time.min, tzinfo=timezone.utc)
        return rows(self.client.get("/planner/calendar/", {
            "start": start or today.isoformat(),
            "end": end or (today + timedelta(days=7)).isoformat(),
        }))

    def search(self, query: str, types: str = None):
        return self.client.get("/search/", {"q": query, "types": types, "page_size": 20})

    # -- write --------------------------------------------------------
    def create_task(self, title: str, description: str = "", due_date: str = None,
                    priority: str = None, project_id: str = None, area_id: str = None):
        self._require_write()
        body = {"title": title, "description": description}
        if due_date:
            body["due_date"] = due_date
        if priority:
            body["priority"] = priority
        if project_id:
            body["project_id"] = project_id
        if area_id:
            body["area_id"] = area_id
        return self.client.post("/planner/tasks/", body)

    def complete_task(self, task_id: str):
        self._require_write()
        return self.client.post(f"/planner/tasks/{task_id}/complete/", {})

    def update_task(self, task_id: str, title: str = None, description: str = None,
                    due_date: str = None, priority: str = None, status: str = None):
        self._require_write()
        body = {k: v for k, v in {
            "title": title, "description": description, "due_date": due_date,
            "priority": priority, "status": status,
        }.items() if v is not None}
        if not body:
            raise ApiError(400, "nothing to update")
        return self.client.patch(f"/planner/tasks/{task_id}/", body)

    def create_goal(self, title: str, description: str = "", target_date: str = None):
        self._require_write()
        body = {"title": title, "description": description}
        if target_date:
            body["target_date"] = target_date
        return self.client.post("/goals/goals/", body)

    def check_habit(self, habit_id: str, completion_date: str = None, notes: str = ""):
        self._require_write()
        body = {"notes": notes}
        if completion_date:
            body["completion_date"] = completion_date
        return self.client.post(f"/habits/habits/{habit_id}/complete/", body)

    def _default_account_id(self):
        accounts = rows(self.client.get("/finance/accounts/", {"page_size": 20}))
        if not accounts:
            raise ApiError(400, "no finance account exists; create one in Personal OS first")
        return accounts[0]["id"]

    def add_transaction(self, kind: str, amount_rial: int, description: str = "",
                        account_id: str = None, date_: str = None, area_id: str = None):
        self._require_write()
        if kind not in ("income", "expense"):
            raise ApiError(400, "kind must be 'income' or 'expense'")
        if amount_rial <= 0:
            raise ApiError(400, "amount_rial must be positive")
        body = {
            "account_id": account_id or self._default_account_id(),
            "amount": str(amount_rial),
            "currency_code": "IRR",
            "date": date_ or date.today().isoformat(),
            "description": description,
        }
        return self.client.post(f"/finance/transactions/{kind}/", body)

    def create_note(self, title: str, content: str = "", area_id: str = None):
        self._require_write()
        body = {"title": title, "content": content}
        if area_id:
            body["area_id"] = area_id
        return self.client.post("/notes/", body)

    def create_event(self, title: str, start: str, end: str, description: str = "",
                     location: str = "", area_id: str = None):
        self._require_write()
        body = {"title": title, "start": start, "end": end,
                "description": description, "location": location}
        if area_id:
            body["area_id"] = area_id
        return self.client.post("/planner/calendar/", body)

    def quick_capture(self, text: str, area_id: str = None):
        """One-line capture like the Orbit composer.

        '۲۵۰هزار تومان قهوه خریدم' -> expense; '۵میلیون حقوق' -> income;
        'یادداشت: ...' -> note; anything else -> task.
        """
        self._require_write()
        stripped = text.strip()
        lowered = stripped.lower()
        if lowered.startswith(("یادداشت:", "note:")):
            title = stripped.split(":", 1)[1].strip()
            return {"kind": "note", "result": self.create_note(title, area_id=area_id)}
        amount = parse_amount_rial(stripped)
        if amount and any(word in lowered for word in _INCOME_WORDS):
            return {"kind": "income", "amount_rial": amount,
                    "result": self.add_transaction("income", amount, stripped)}
        if amount and any(word in lowered for word in _EXPENSE_WORDS):
            return {"kind": "expense", "amount_rial": amount,
                    "result": self.add_transaction("expense", amount, stripped)}
        return {"kind": "task", "result": self.create_task(stripped, area_id=area_id)}
