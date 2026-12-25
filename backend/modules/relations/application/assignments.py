"""Shared area/tag/category assignment validation (features 1 and 3).

Every module accepts ``area_id``/``area``, ``tag_ids``/``tags`` and
``category_id``/``category`` in write payloads; values must belong to
the owner. ``apply_assignments`` honours explicit-null clearing when
the key was present in the payload (``fields_set``).
"""
from __future__ import annotations

from shared.domain.exceptions import NotFoundError


def _core_models():
    from modules.core.infrastructure.models import Area, Category, Tag
    return Area, Category, Tag


def validate_assignments(owner, area_id=None, tag_ids=None, category_id=None):
    Area, Category, Tag = _core_models()
    if area_id and not Area.objects.filter(
            id=area_id, owner=owner, is_deleted=False).exists():
        raise NotFoundError("Area not found")
    if category_id and not Category.objects.filter(
            id=category_id, owner=owner, is_deleted=False).exists():
        raise NotFoundError("Category not found")
    if tag_ids:
        found = Tag.objects.filter(
            id__in=list(tag_ids), owner=owner, is_deleted=False).count()
        if found != len({str(t) for t in tag_ids}):
            raise NotFoundError("Tag not found")


def apply_assignments(owner, instance, data: dict, fields_set=None):
    """Apply area/category/tags from a validated payload dict to a model.

    ``data`` keys: area_id, category_id, tag_ids. A key present in
    ``fields_set`` (or in data when fields_set is None) is applied,
    including explicit None/[] clearing.
    """
    present = fields_set if fields_set is not None else set(data.keys())
    validate_assignments(
        owner,
        area_id=data.get("area_id") if "area_id" in present else None,
        tag_ids=data.get("tag_ids") if "tag_ids" in present else None,
        category_id=data.get("category_id") if "category_id" in present else None,
    )
    changed = []
    if "area_id" in present and hasattr(instance, "area_id"):
        instance.area_id = data.get("area_id")
        changed.append("area")
    if "category_id" in present and hasattr(instance, "category_id"):
        instance.category_id = data.get("category_id")
        changed.append("category")
    if changed:
        instance.save(update_fields=changed + ["updated_at"])
    if "tag_ids" in present and hasattr(instance, "tags"):
        instance.tags.set(data.get("tag_ids") or [])
    return instance


def assignment_fields(instance) -> dict:
    """Read-side area/tags/category fields for serializers/DTOs."""
    area = getattr(instance, "area", None) if getattr(
        instance, "area_id", None) else None
    tags = getattr(instance, "tags", None)
    tag_ids = []
    if tags is not None and hasattr(tags, "all"):
        try:
            tag_ids = [str(t.id) for t in tags.all()]
        except ValueError:
            tag_ids = []
    elif tags:
        tag_ids = [str(getattr(t, "id", t)) for t in tags]
    return {
        "area": str(instance.area_id) if getattr(instance, "area_id", None) else None,
        "area_id": str(instance.area_id) if getattr(instance, "area_id", None) else None,
        "area_name": getattr(area, "name", None),
        "area_color": getattr(area, "color", None),
        "tags": tag_ids,
        "tag_ids": tag_ids,
        "category": str(instance.category_id) if getattr(
            instance, "category_id", None) else None,
        "category_id": str(instance.category_id) if getattr(
            instance, "category_id", None) else None,
    }
