"""Voice API serializers."""
from rest_framework import serializers

from modules.voice.infrastructure.models import Transcription


class TranscriptionSerializer(serializers.ModelSerializer):
    # Phase 5 (64): linked entity the transcription created.
    linked_entity = serializers.SerializerMethodField()
    created_note_id = serializers.UUIDField(read_only=True, allow_null=True)
    created_task_id = serializers.UUIDField(read_only=True, allow_null=True)

    class Meta:
        model = Transcription
        fields = [
            "id", "filename", "content_type", "size", "duration_seconds",
            "language", "status", "status_reason", "text", "provider",
            "created_note_id", "created_task_id", "linked_entity",
            "interpreted", "linked_at", "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_linked_entity(self, obj):
        from modules.voice.application.services import entity_payload
        return entity_payload(obj)
