"""Attachments API serializers.

Union of the livefix shape (filename/content_type/checksum_sha256/
download_url) and the phase-1 contract aliases (name/url/file/
size_bytes/mime_type/checksum); both spellings are always emitted.
"""
from rest_framework import serializers

from modules.attachments.infrastructure.models import Attachment


class AttachmentSerializer(serializers.ModelSerializer):
    name = serializers.CharField(source="filename", read_only=True)
    download_url = serializers.SerializerMethodField()
    url = serializers.SerializerMethodField()
    file = serializers.SerializerMethodField()
    size_bytes = serializers.IntegerField(source="size", read_only=True)
    mime_type = serializers.CharField(source="content_type", read_only=True)
    checksum = serializers.CharField(
        source="checksum_sha256", read_only=True)

    class Meta:
        model = Attachment
        fields = [
            "id", "filename", "name", "content_type", "mime_type",
            "size", "size_bytes", "checksum_sha256", "checksum",
            "entity_type", "entity_id", "description",
            "download_url", "url", "file", "created_at", "updated_at",
        ]
        read_only_fields = fields

    def get_download_url(self, obj) -> str:
        return f"/api/v1/attachments/{obj.id}/download/"

    def get_url(self, obj) -> str:
        return self.get_download_url(obj)

    def get_file(self, obj) -> str:
        return self.get_download_url(obj)
