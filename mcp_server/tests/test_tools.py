import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import pytest

from mcp_server.client import ApiError
from mcp_server.tools import Tools, parse_amount_rial


class FakeClient:
    def __init__(self):
        self.calls = []

    def get(self, path, params=None):
        self.calls.append(("GET", path, params))
        if path == "/finance/accounts/":
            return [{"id": "acc-1"}]
        if path == "/planner/tasks/":
            return {"results": [
                {"id": "t1", "title": "old", "status": "todo", "due_date": "2000-01-01"},
                {"id": "t2", "title": "done", "status": "done", "due_date": "2000-01-01"},
            ]}
        return {"results": []} if "summary" not in path else {"net_amount": "0"}

    def post(self, path, body=None):
        self.calls.append(("POST", path, body))
        return {"id": "new", **(body or {})}

    def delete(self, path):
        self.calls.append(("DELETE", path, None))
        return {"status": 204}

    def patch(self, path, body):
        self.calls.append(("PATCH", path, body))
        return {"id": "x", **body}


def test_parse_amount_rial():
    assert parse_amount_rial("۲۵۰هزار تومان قهوه") == 2_500_000
    assert parse_amount_rial("۵میلیون حقوق") == 5_000_000
    assert parse_amount_rial("100000 ریال") == 100_000
    assert parse_amount_rial("بدون عدد") is None


def test_quick_capture_expense_income_note_task():
    client = FakeClient()
    tools = Tools(client)
    assert tools.quick_capture("۲۵۰هزار تومان قهوه خریدم")["kind"] == "expense"
    assert tools.quick_capture("۵میلیون حقوق گرفتم")["kind"] == "income"
    assert tools.quick_capture("یادداشت: ایده")["kind"] == "note"
    assert tools.quick_capture("تماس با علی")["kind"] == "task"
    posts = [c for c in client.calls if c[0] == "POST"]
    assert posts[0][1] == "/finance/transactions/expense/"
    assert posts[0][2]["amount"] == "2500000"
    assert posts[0][2]["currency_code"] == "IRR"


def test_read_only_blocks_writes():
    tools = Tools(FakeClient(), read_only=True)
    with pytest.raises(ApiError):
        tools.create_task("x")
    with pytest.raises(ApiError):
        tools.add_transaction("expense", 1000)


def test_today_summary_overdue_excludes_done():
    summary = Tools(FakeClient()).get_today_summary()
    assert [t["id"] for t in summary["tasks_overdue"]] == ["t1"]
    assert summary["open_task_count"] == 1


def test_delete_requires_confirm_and_write_scope():
    from mcp_server.operations import BY_NAME
    entry = BY_NAME["delete_planner_tasks_by_id"]
    with pytest.raises(ApiError):
        Tools(FakeClient()).execute_operation(entry, {"id": "t1"})
    with pytest.raises(ApiError):
        Tools(FakeClient(), read_only=True).execute_operation(
            entry, {"id": "t1", "confirm": True})
