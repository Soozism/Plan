import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from mcp_server.operations import BY_NAME, OPERATIONS, TOOLS


def test_every_operation_mapped_or_excluded():
    assert OPERATIONS, "registry snapshot missing"
    for op in OPERATIONS:
        assert op["tool"] or op["exclusion"], op
        if op["tool"]:
            assert op["tool"] in BY_NAME, op


def test_only_credential_exclusions():
    for op in OPERATIONS:
        if op["exclusion"]:
            assert "credential" in op["exclusion"]
            assert any(x in op["path"] for x in
                       ("/auth/", "tokens", "password", "sessions",
                        "deactivate", "change_password")), op


def test_all_modules_covered():
    prefixes = {t["path"].split("/")[3] for t in TOOLS
                if t["path"].startswith("/api/v1/")}
    assert {"core", "planner", "projects", "goals", "habits", "finance",
            "people", "notes", "attachments", "notifications", "search",
            "analytics", "ai", "voice", "relations", "identity"} <= prefixes


def test_delete_tools_exist_and_are_destructive_kind():
    deletes = [t for t in TOOLS if t["kind"] == "delete"]
    assert len(deletes) >= 40
    assert all(t["method"] == "DELETE" for t in deletes)


def test_tool_names_valid_and_unique():
    import re
    names = [t["name"] for t in TOOLS]
    assert len(names) == len(set(names))
    assert all(re.fullmatch(r"[A-Za-z0-9_.-]+", n) for n in names)
