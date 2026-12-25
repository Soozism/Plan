"""Attachments API views. Mounted at /api/v1/attachments/.

  POST   /attachments/                 multipart: file, entity_type?,
                                       entity_id?, description? -> 201
                                       When entity_type names a known
                                       relations entity type and
                                       entity_id is given, the
                                       destination must exist and be
                                       owned by the caller (404
                                       otherwise, phase-1 feature 13);
                                       the type is stored normalized.
  GET    /attachments/?entity_type=&entity_id=   P1 envelope
  GET    /attachments/{id}/
  GET    /attachments/{id}/download/   file bytes (owner only)
  DELETE /attachments/{id}/            removes object + soft-deletes row
"""
import uuid

from django.http import FileResponse
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from modules.attachments.application import services
from modules.attachments.infrastructure.models import Attachment
from modules.attachments.interfaces.api.serializers import AttachmentSerializer
from shared import storage
from shared.pagination import (
    build_paginated_response,
    paginate_queryset,
    parse_pagination_params,
)


def _validate_destination(owner, entity_type, entity_id):
    """Phase-1 entity validation via the relations registry.

    Known entity types must resolve to an owned, non-deleted entity
    (NotFoundError -> 404). Unknown/loose types keep the livefix
    behaviour (stored as given) so non-registry pointers still work.
    Returns (normalized_type, entity_id).
    """
    from modules.relations.application import registry

    normalized = registry.normalize_type(entity_type)
    if normalized not in registry.ENTITY_TYPES:
        return entity_type, entity_id
    entity = registry.resolve(owner, normalized, entity_id)
    return normalized, entity.id


class AttachmentViewSet(viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = AttachmentSerializer
    parser_classes = [MultiPartParser, FormParser]

    def get_queryset(self):
        return Attachment.objects.for_owner(self.request.user)

    def list(self, request):
        qs = self.get_queryset()
        entity_type = request.query_params.get("entity_type")
        entity_id = request.query_params.get("entity_id")
        if entity_type and entity_id:
            entity_type, entity_id = _validate_destination(
                request.user, entity_type, entity_id)
        if entity_type:
            qs = qs.filter(entity_type=entity_type)
        if entity_id:
            try:
                entity_id = uuid.UUID(str(entity_id))
            except ValueError:
                raise ValidationError(
                    {"entity_id": ["A valid UUID is required."]}
                )
            qs = qs.filter(entity_id=entity_id)
        qs = qs.order_by("-created_at")
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    def create(self, request):
        entity_id = request.data.get("entity_id") or None
        if entity_id:
            try:
                entity_id = uuid.UUID(str(entity_id))
            except ValueError:
                raise ValidationError(
                    {"entity_id": ["A valid UUID is required."]}
                )
        entity_type = request.data.get("entity_type", "") or ""
        if entity_type and entity_id:
            entity_type, entity_id = _validate_destination(
                request.user, entity_type, entity_id)
        uploaded = request.FILES.get("file")
        if uploaded is None and request.data.get("filename"):
            # Phase-1 metadata-only create (no bytes uploaded).
            attachment = Attachment.objects.create(
                owner=request.user,
                filename=request.data["filename"],
                content_type=request.data.get("mime_type", "") or "",
                size=int(request.data.get("size") or 0),
                checksum_sha256="",
                storage_key="",
                storage_backend="local",
                entity_type=entity_type,
                entity_id=entity_id,
                description=request.data.get("description", "") or "",
            )
            return Response(
                self.get_serializer(attachment).data,
                status=status.HTTP_201_CREATED,
            )
        try:
            attachment = services.create_attachment(
                request.user,
                uploaded,
                entity_type=entity_type,
                entity_id=entity_id,
                description=request.data.get("description", ""),
            )
        except storage.StorageUnavailable as exc:
            return Response(
                {"error": {
                    "code": "STORAGE_UNAVAILABLE",
                    "message": str(exc),
                    "details": {},
                }},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        return Response(
            self.get_serializer(attachment).data,
            status=status.HTTP_201_CREATED,
        )

    def retrieve(self, request, pk=None):
        return Response(self.get_serializer(self.get_object()).data)

    def destroy(self, request, pk=None):
        services.delete_attachment(self.get_object())
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=True, methods=["get"])
    def download(self, request, pk=None):
        attachment = self.get_object()
        try:
            handle = storage.open_file(
                attachment.storage_key, attachment.storage_backend
            )
        except (FileNotFoundError, OSError):
            return Response(
                {"error": {
                    "code": "FILE_MISSING",
                    "message": "Stored file is missing.",
                    "details": {},
                }},
                status=status.HTTP_404_NOT_FOUND,
            )
        return FileResponse(
            handle,
            as_attachment=True,
            filename=attachment.filename,
            content_type=attachment.content_type or "application/octet-stream",
        )
