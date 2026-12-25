"""Notifications API serializers."""
from django.utils import timezone
from rest_framework import serializers

from modules.notifications.application.services import derive_action
from modules.notifications.infrastructure.models import Notification


class NotificationSerializer(serializers.ModelSerializer):
    """Phase 4 (61): every notification carries context + a direct
    action; legacy rows (empty context/action) derive them on read."""

    is_read = serializers.BooleanField(read_only=True)
    context = serializers.SerializerMethodField()
    action = serializers.SerializerMethodField()
    is_deferred = serializers.SerializerMethodField()

    class Meta:
        model = Notification
        fields = [
            "id", "kind", "title", "body", "entity_type", "entity_id",
            "url", "data", "is_read", "read_at", "created_at",
            "updated_at", "priority", "deliver_after", "is_deferred",
            "bundled", "digest_date", "context", "action", "dedupe_key",
        ]
        read_only_fields = fields

    def get_context(self, obj):
        if obj.context:
            return obj.context
        return {"entity_type": obj.entity_type or "",
                "entity_id": str(obj.entity_id) if obj.entity_id else None,
                "url": obj.url or "", "kind": obj.kind}

    def get_action(self, obj):
        if obj.action:
            return obj.action
        return derive_action(obj.entity_type, obj.entity_id, obj.url)

    def get_is_deferred(self, obj):
        return bool(obj.deliver_after
                    and obj.deliver_after > timezone.now())
