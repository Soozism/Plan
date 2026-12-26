"""Full-parity operation registry.

Generated from the backend OpenAPI schema (see docs/MCP-COVERAGE.md in
the repo): every user-facing API operation maps to one curated, typed
MCP tool here, except credential/security self-escalation operations
which are explicitly excluded. This is not a generic passthrough: the
tool set is fixed, each tool has its own name/typed parameters, delete
tools require confirm=true, and PAT scopes are enforced by the backend.
"""
import json
from pathlib import Path

_DATA = json.loads((Path(__file__).parent / "operations.json").read_text(encoding="utf-8"))
TOOLS = _DATA["tools"]
OPERATIONS = _DATA["operations"]
BY_NAME = {t["name"]: t for t in TOOLS}
