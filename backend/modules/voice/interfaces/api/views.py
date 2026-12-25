"""Voice API views (BR-09). Mounted at /api/v1/voice/.

  POST   /voice/transcriptions/        multipart file (+language?,
                                       duration_seconds?) -> 201
                                       {id,status,text,status_reason,...}
                                       status is "pending" until an STT
                                       provider is configured.
  GET    /voice/transcriptions/        P1 envelope
  GET    /voice/transcriptions/{id}/
  DELETE /voice/transcriptions/{id}/   removes audio + soft-deletes row
  POST   /voice/commands/interpret/    {text} -> structured intent
                                       (local en/fa parsing; preview
                                       only, creates nothing)
"""
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema
from rest_framework.views import APIView

from modules.voice.application import services
from modules.voice.application.intents import parse_intent
from modules.voice.infrastructure.models import Transcription
from modules.voice.interfaces.api.serializers import TranscriptionSerializer
from shared import storage
from shared.pagination import (
    build_paginated_response,
    paginate_queryset,
    parse_pagination_params,
)


class TranscriptionViewSet(viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = TranscriptionSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_queryset(self):
        return Transcription.objects.for_owner(self.request.user)

    def list(self, request):
        qs = self.get_queryset().order_by("-created_at")
        status_filter = request.query_params.get("status")
        if status_filter:
            if status_filter not in Transcription.Status.values:
                raise ValidationError(
                    {"status": ["Unknown transcription status."]}
                )
            qs = qs.filter(status=status_filter)
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    def create(self, request):
        duration = request.data.get("duration_seconds") or None
        if duration is not None:
            try:
                duration = int(duration)
            except (TypeError, ValueError):
                raise ValidationError(
                    {"duration_seconds": ["A valid integer is required."]}
                )
        try:
            transcription = services.create_transcription(
                request.user,
                request.FILES.get("file"),
                language=request.data.get("language", ""),
                duration_seconds=duration,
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
            self.get_serializer(transcription).data,
            status=status.HTTP_201_CREATED,
        )

    def retrieve(self, request, pk=None):
        return Response(self.get_serializer(self.get_object()).data)

    def partial_update(self, request, pk=None):
        """Manual transcript correction (until an STT provider lands):
        PATCH {text?, language?}."""
        transcription = self.get_object()
        data = request.data if isinstance(request.data, dict) else {}
        changed = []
        for field in ("text", "language"):
            if field in data:
                setattr(transcription, field, str(data[field] or ""))
                changed.append(field)
        if changed:
            transcription.save(update_fields=changed + ["updated_at"])
        return Response(self.get_serializer(transcription).data)

    @action(detail=True, methods=["post"], url_path="link")
    def link(self, request, pk=None):
        """Link to an existing entity {entity_type, entity_id}, or
        create one when no entity_id is given ({kind?, text?})."""
        transcription = self.get_object()
        data = request.data if isinstance(request.data, dict) else {}
        if data.get("entity_id"):
            result = services.link_transcription_to_entity(
                request.user, transcription, data.get("entity_type"),
                data.get("entity_id"))
            return Response(
                {**result,
                 "transcription": self.get_serializer(transcription).data})
        result = services.create_entity_from_transcription(
            request.user, transcription, data)
        return Response(
            {**result,
             "transcription": self.get_serializer(transcription).data},
            status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"], url_path="create-entity")
    def create_entity(self, request, pk=None):
        """Phase 5 (64): create the note/task this transcription
        describes and link it (FK + relations Link). Body may carry
        {kind?, text?} -- text is required while STT is pending."""
        transcription = self.get_object()
        data = request.data if isinstance(request.data, dict) else {}
        result = services.create_entity_from_transcription(
            request.user, transcription, data)
        return Response(
            {**result,
             "transcription": self.get_serializer(transcription).data},
            status=status.HTTP_201_CREATED)

    def destroy(self, request, pk=None):
        transcription = self.get_object()
        storage.delete_file(
            transcription.storage_key, transcription.storage_backend
        )
        transcription.delete()  # soft delete
        return Response(status=status.HTTP_204_NO_CONTENT)


@extend_schema(request=OpenApiTypes.OBJECT, responses=OpenApiTypes.OBJECT)
class InterpretCommandView(APIView):
    permission_classes = [IsAuthenticated]
    execute_by_default = False
    parser_classes = [JSONParser, FormParser, MultiPartParser]

    def post(self, request):
        """Preview by default (creates nothing). With
        ``{execute: true, kind?, transcription_id?}`` the interpreted
        command creates its note/task for real and, given a
        transcription, links it to that entity (64)."""
        data = request.data if isinstance(request.data, dict) else {}
        text = data.get("text", "")
        if not str(text).strip():
            raise ValidationError({"text": ["Text is required."]})
        if not data.get("execute") and not self.execute_by_default:
            return Response(parse_intent(str(text)))
        transcription = None
        if data.get("transcription_id"):
            transcription = Transcription.objects.for_owner(
                request.user).filter(id=data["transcription_id"]).first()
            if transcription is None:
                raise ValidationError(
                    {"transcription_id": ["Transcription not found."]})
            if transcription.created_note_id or \
                    transcription.created_task_id:
                raise ValidationError({"transcription_id": [
                    "Transcription already created an entity."]})
            if not transcription.text:
                transcription.text = str(text)
                transcription.save(update_fields=["text", "updated_at"])
        result = services.create_entity_from_text(
            request.user, str(text), kind=data.get("kind"),
            transcription=transcription,
            intent_override=data.get("intent"),
            entities_override=data.get("entities")
            if isinstance(data.get("entities"), dict) else None)
        return Response(result, status=status.HTTP_201_CREATED)


class ConfirmCommandView(InterpretCommandView):
    """POST /voice/commands/confirm/ -- interpret + create + link."""

    execute_by_default = True
