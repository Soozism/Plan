"""AI API serializers."""
from rest_framework import serializers

from modules.ai.infrastructure.models import Approval, Conversation, Message


class ConversationSerializer(serializers.ModelSerializer):
    message_count = serializers.SerializerMethodField()

    class Meta:
        model = Conversation
        fields = [
            "id", "title", "message_count", "last_message_at",
            "created_at", "updated_at",
        ]
        read_only_fields = [
            "id", "message_count", "last_message_at",
            "created_at", "updated_at",
        ]

    def get_message_count(self, obj) -> int:
        count = getattr(obj, "message_count_annotated", None)
        if count is not None:
            return count
        return obj.messages.filter(is_deleted=False).count()


class MessageSerializer(serializers.ModelSerializer):
    conversation_id = serializers.UUIDField(
        source="conversation.id", read_only=True
    )

    class Meta:
        model = Message
        fields = [
            "id", "conversation_id", "role", "content", "provider",
            "model", "data", "created_at", "updated_at",
        ]
        read_only_fields = fields


class ApprovalSerializer(serializers.ModelSerializer):
    conversation_id = serializers.UUIDField(
        source="conversation.id", read_only=True, allow_null=True
    )

    class Meta:
        model = Approval
        fields = [
            "id", "conversation_id", "action_type", "title", "description",
            "payload", "status", "decided_at", "expires_at",
            "executed_at", "execution_result", "execution_error",
            "created_at", "updated_at",
        ]
        read_only_fields = fields
