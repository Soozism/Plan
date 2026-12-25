"""Phase 6 (68): full data export (JSON + per-module CSV).

Exports every owner-scoped row the user owns, across all modules,
with secrets stripped (password hashes, token/session material never
leave). This is the publishability/portability format; the
``backup_data`` management command is the DB-level fixture backup.
"""
from __future__ import annotations

import csv
import io
import json
from datetime import date, datetime
from decimal import Decimal

from django.apps import apps
from django.utils import timezone

# Apps whose rows are the user's data. Identity contributes only the
# profile (handled separately, password stripped); sessions/tokens and
# framework tables are never exported.
EXPORT_APPS = [
    "core", "planner", "projects", "people", "finance", "goals",
    "habits", "notes", "attachments", "ai", "voice", "analytics",
    "notifications", "search", "relations",
]
_SECRET_FIELDS = {"password", "token_hash", "refresh_jti", "session_key"}


def _jsonable(value):
    if value is None or isinstance(value, (str, int, float, bool)):
        return value
    if isinstance(value, (datetime, date)):
        return value.isoformat()
    if isinstance(value, Decimal):
        return str(value)
    if isinstance(value, (list, dict)):
        return json.loads(json.dumps(value, default=str))
    return str(value)


def serialize_row(obj) -> dict:
    row = {}
    for field in obj._meta.concrete_fields:
        if field.name in _SECRET_FIELDS:
            continue
        value = getattr(obj, field.attname)
        row[field.name if not field.is_relation else f"{field.name}_id"] = \
            _jsonable(value)
    for field in obj._meta.many_to_many:
        row[field.name] = [str(pk) for pk in
                           getattr(obj, field.name).values_list(
                               "pk", flat=True)]
    return row


def owner_models(app_label=None):
    """[(app_label, model)] with an owner FK, exportable apps only."""
    out = []
    for model in apps.get_models():
        label = model._meta.app_label
        if label not in EXPORT_APPS:
            continue
        if app_label and label != app_label:
            continue
        if not any(f.name == "owner" for f in model._meta.concrete_fields):
            continue
        out.append((label, model))
    return sorted(out, key=lambda pair: (pair[0], pair[1]._meta.model_name))


def export_user_data(owner) -> dict:
    modules: dict[str, dict[str, list]] = {}
    counts = {}
    for label, model in owner_models():
        rows = [serialize_row(obj) for obj in
                model.objects.filter(owner=owner).order_by("pk")
                if not getattr(obj, "is_deleted", False)]
        modules.setdefault(label, {})[model._meta.model_name] = rows
        counts[f"{label}.{model._meta.model_name}"] = len(rows)
    profile = {
        "id": str(owner.id), "email": owner.email,
        "first_name": owner.first_name, "last_name": owner.last_name,
        "date_joined": owner.date_joined.isoformat()
        if owner.date_joined else None,
    }
    return {
        "format": "personal-os-export-v1",
        "exported_at": timezone.now().isoformat(),
        "owner": profile,
        "counts": counts,
        "total_rows": sum(counts.values()),
        "modules": modules,
    }


def export_module_csv(owner, app_label, model_name=None) -> str:
    """CSV for one module. With ``model_name``: that model's rows.
    Without: every model in the module, union of columns plus a
    ``__model`` discriminator column (sparse but valid CSV)."""
    models = [(label, model) for label, model in owner_models(app_label)
              if model_name is None
              or model._meta.model_name == model_name]
    if not models:
        raise ValueError(f"unknown export module/model: "
                         f"{app_label}/{model_name}")
    rows = []
    columns: list[str] = []
    for _label, model in models:
        for obj in model.objects.filter(owner=owner).order_by("pk"):
            if getattr(obj, "is_deleted", False):
                continue
            row = {"__model": model._meta.model_name,
                   **serialize_row(obj)}
            rows.append(row)
            for key in row:
                if key not in columns:
                    columns.append(key)
    if "__model" in columns:
        columns.remove("__model")
        columns.insert(0, "__model")
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=columns or ["__model"],
                            extrasaction="ignore")
    writer.writeheader()
    for row in rows:
        writer.writerow({
            key: (json.dumps(value, ensure_ascii=False)
                  if isinstance(value, (list, dict)) else value)
            for key, value in row.items()})
    return buffer.getvalue()


def export_all_csv(owner) -> str:
    """One CSV across all modules (__module/__model + union columns)."""
    rows, columns = [], []
    for label, model in owner_models():
        for obj in model.objects.filter(owner=owner).order_by("pk"):
            if getattr(obj, "is_deleted", False):
                continue
            row = {"__module": label, "__model": model._meta.model_name,
                   **serialize_row(obj)}
            rows.append(row)
            for key in row:
                if key not in columns:
                    columns.append(key)
    for key in ("__model", "__module"):
        if key in columns:
            columns.remove(key)
            columns.insert(0, key)
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=columns or ["__module"],
                            extrasaction="ignore")
    writer.writeheader()
    for row in rows:
        writer.writerow({
            key: (json.dumps(value, ensure_ascii=False)
                  if isinstance(value, (list, dict)) else value)
            for key, value in row.items()})
    return buffer.getvalue()
