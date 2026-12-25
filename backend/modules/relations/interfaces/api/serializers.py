"""Shared assignment serializer mixins (area/tags/category + rollup)."""
from rest_framework import serializers


class AssignmentInputMixin(serializers.Serializer):
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)
    category = serializers.UUIDField(required=False, allow_null=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    tags = serializers.ListField(child=serializers.UUIDField(),
                                 required=False, allow_null=True)
    tag_ids = serializers.ListField(child=serializers.UUIDField(),
                                    required=False, allow_null=True)

    def validate(self, attrs):
        for bare, canonical in (("area", "area_id"),
                                ("category", "category_id"),
                                ("tags", "tag_ids")):
            if bare in attrs:
                attrs.setdefault(canonical, attrs.pop(bare))
        return attrs


class AssignmentReadMixin(serializers.Serializer):
    """Read fields for DTOs (area_id/tag_ids attrs) and model instances."""
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    category = serializers.SerializerMethodField()
    category_id = serializers.SerializerMethodField()
    tags = serializers.SerializerMethodField()
    tag_ids = serializers.SerializerMethodField()
    rollup = serializers.SerializerMethodField()

    rollup_entity_type = None

    def _assignments(self, obj):
        if hasattr(obj, "_meta"):
            from modules.relations.application.assignments import (
                assignment_fields)
            return assignment_fields(obj)
        return {
            "area": str(obj.area_id) if getattr(obj, "area_id", None) else None,
            "area_id": str(obj.area_id) if getattr(obj, "area_id", None) else None,
            "area_name": getattr(obj, "area_name", None),
            "area_color": getattr(obj, "area_color", None),
            "category": str(obj.category_id) if getattr(
                obj, "category_id", None) else None,
            "category_id": str(obj.category_id) if getattr(
                obj, "category_id", None) else None,
            "tags": [str(t) for t in getattr(obj, "tag_ids", []) or []],
            "tag_ids": [str(t) for t in getattr(obj, "tag_ids", []) or []],
        }

    def get_area(self, obj): return self._assignments(obj)["area"]
    def get_area_id(self, obj): return self._assignments(obj)["area_id"]
    def get_area_name(self, obj): return self._assignments(obj)["area_name"]
    def get_area_color(self, obj): return self._assignments(obj)["area_color"]
    def get_category(self, obj): return self._assignments(obj)["category"]
    def get_category_id(self, obj): return self._assignments(obj)["category_id"]
    def get_tags(self, obj): return self._assignments(obj)["tags"]
    def get_tag_ids(self, obj): return self._assignments(obj)["tag_ids"]

    def get_rollup(self, obj):
        rollup = getattr(obj, "rollup", None)
        if rollup:
            return rollup
        if hasattr(obj, "_meta") and self.rollup_entity_type:
            from modules.relations.application.rollups import rollup_for
            return rollup_for(obj.owner, self.rollup_entity_type, obj)
        return {}
