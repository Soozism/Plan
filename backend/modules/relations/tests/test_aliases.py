"""Integration reconcile: every frontend ApiPaths path resolves.

Parses the Flutter client's env.dart when the frontend tree is present
(sibling of backend-root) and asserts each ApiPaths constant/function
resolves to a backend route; the embedded list covers the older
frontend spellings (phases 2-4) so both spellings keep working even
when the frontend tree is absent.
"""
import re
import uuid
from pathlib import Path

import pytest
from django.urls import Resolver404, resolve

from modules.core.infrastructure.models import CaptureItem, UserSettings
from modules.habits.infrastructure.models import Habit
from modules.planner.infrastructure.models import Task

# Older frontend-assumed spellings (pre-reconcile env.dart).
LEGACY_PATHS = [
    "/relations/boards/", "/relations/boards/{id}/",
    "/relations/boards/{id}/cards/",
    "/relations/boards/{id}/cards/{id2}/",
    "/relations/boards/{id}/edges/",
    "/relations/boards/{id}/edges/{id2}/convert/",
    "/core/rules/", "/core/rules/{id}/", "/core/rules/{id}/toggle/",
    "/core/rules/{id}/run/", "/core/rules/{id}/run-log/",
    "/habits/suggestions/", "/habits/suggestions/{id}/accept/",
    "/habits/suggestions/{id}/dismiss/",
    "/analytics/correlation/", "/analytics/year-heatmap/",
    "/analytics/adherence/", "/analytics/",
    "/planner/ritual/morning/", "/planner/ritual/evening/",
    "/planner/schedule-proposal/", "/planner/capacity/",
    "/core/capture/", "/core/inbox/", "/core/inbox/{id}/",
    "/core/inbox/{id}/triage/", "/core/standing-kpis/",
    "/core/settings/", "/identity/sessions/",
    "/finance", "/finance/", "/finance/reports/",
    "/finance/cashflow-series/", "/finance/net-worth/",
    "/finance/spend-by-category/", "/finance/spend-by-project/",
    "/finance/unassigned/", "/finance/envelopes/",
    "/finance/envelopes/{id}/allocate/",
    "/finance/envelopes/{id}/cover/",
    "/goals", "/goals/", "/goals/tree/",
    "/goals/key-results/{id}/check-ins/",
    "/habits", "/habits/",
    # Phase 5/6 frontend spellings.
    "/ai/day-plan/", "/ai/day-plan/accept/", "/ai/weekly-review/",
    "/ai/ask/", "/voice/commands/confirm/",
    "/voice/transcriptions/{id}/link/",
    "/core/export/", "/core/backup-status/", "/core/security-status/",
    "/relations/canvas/boards/{id}/shares/",
    "/relations/canvas/boards/{id}/shares/{id2}/",
    "/relations/canvas/shared/some-token/",
]


def _frontend_paths():
    env_dart = (Path(__file__).resolve().parents[5] / "frontend" / "lib"
                / "core" / "config" / "env.dart")
    if not env_dart.exists():
        return []
    src = env_dart.read_text()
    consts = {}
    for match in re.finditer(
            r"static const String (\w+) =\s*'([^']*)'\s*;", src, re.S):
        consts[match.group(1)] = match.group(2)
    funcs = {}
    for match in re.finditer(
            r"static String (\w+)\([^)]*\)\s*=>\s*'([^']*)'\s*;", src, re.S):
        funcs[match.group(1)] = match.group(2)

    def expand(value, seen=()):
        def repl(match):
            name = match.group(1)
            if name in consts and name not in seen:
                return expand(consts[name], seen + (name,))
            return "{id}"  # function parameter
        return re.sub(r"\$\{?(\w+)\}?", repl, value)

    paths = [expand(v) for v in consts.values()]
    paths += [expand(v) for v in funcs.values()]
    return [p for p in paths if p.startswith("/")]


def _resolve(path):
    concrete = path.replace("{id}", str(uuid.uuid4())).replace(
        "{id2}", str(uuid.uuid4()))
    full = concrete if concrete.startswith("/api/") \
        else f"/api/v1{concrete}"
    return resolve(full)


def test_every_frontend_api_path_resolves():
    paths = sorted(set(_frontend_paths()) | set(LEGACY_PATHS))
    missing = []
    for path in paths:
        try:
            _resolve(path)
        except Resolver404:
            missing.append(path)
    assert not missing, f"unresolved frontend paths: {missing}"


@pytest.fixture
def client(authenticated_client, user):
    UserSettings.objects.update_or_create(
        owner=user, defaults={"timezone": "Asia/Tehran"})
    return authenticated_client


@pytest.mark.django_db
def test_alias_endpoints_actually_work(client, user):
    # Boards alias == canvas boards.
    resp = client.post("/api/v1/relations/boards/",
                       {"name": "برد تست"}, format="json")
    assert resp.status_code == 201, resp.content
    board_id = resp.json()["id"]
    assert client.get(
        f"/api/v1/relations/canvas/boards/{board_id}/").status_code == 200

    # Core rules by UUID (frontend id) + toggle.
    rules = client.get("/api/v1/core/rules/").json()["rules"]
    assert rules
    rule = rules[0]
    resp = client.post(f"/api/v1/core/rules/{rule['id']}/toggle/",
                       {"enabled": False}, format="json")
    assert resp.status_code == 200, resp.content
    assert resp.json()["enabled"] is False
    assert client.get(
        f"/api/v1/core/rules/{rule['id']}/run-log/").status_code == 200

    # Habit suggestions alias.
    Habit.objects.create(owner=user, title="عادت", status="active")
    assert client.get("/api/v1/habits/suggestions/").status_code == 200

    # Analytics aliases.
    assert client.get("/api/v1/analytics/adherence/").status_code == 200
    assert client.get(
        "/api/v1/analytics/year-heatmap/").status_code == 200
    assert client.get("/api/v1/analytics/").status_code == 200

    # Planner capacity / ritual / schedule-proposal aliases.
    assert client.get("/api/v1/planner/capacity/").status_code == 200
    assert client.get(
        "/api/v1/planner/ritual/morning/").status_code == 200
    assert client.get(
        "/api/v1/planner/ritual/evening/").status_code == 200
    Task.objects.create(owner=user, title="کار پروپوزال", status="todo")
    proposal = client.get("/api/v1/planner/schedule-proposal/")
    assert proposal.status_code == 200
    assert "capacity_minutes" in proposal.json()

    # Core inbox + classify triage alias.
    item = CaptureItem.objects.create(
        owner=user, text="تسک از اینباکس", kind="task", status="inbox")
    assert client.get("/api/v1/core/inbox/").status_code == 200
    resp = client.post(f"/api/v1/core/inbox/{item.id}/triage/",
                       {"kind": "task", "action": "classify"},
                       format="json")
    assert resp.status_code == 200, resp.content
    assert Task.objects.filter(owner=user,
                               title__contains="اینباکس").exists()

    # Finance aliases + settings root + sessions list.
    assert client.get("/api/v1/finance/unassigned/").status_code == 200
    assert client.get(
        "/api/v1/finance/cashflow-series/").status_code == 200
    assert client.get("/api/v1/finance/net-worth/").status_code == 200
    assert client.get("/api/v1/core/settings/").status_code == 200
    assert client.get("/api/v1/identity/sessions/").status_code == 200
    assert client.get("/api/v1/core/standing-kpis/").status_code == 200
