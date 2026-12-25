"""Notes API views (BR-05).

Routes (mounted at /api/v1/notes/):
  GET/POST            /notes/                 list (P1 envelope) / create
  GET/PATCH/PUT/DELETE /notes/{id}/
  POST                /notes/{id}/pin|unpin|archive|unarchive/
  GET                 /notes/{id}/versions/   P1 envelope, newest first
  CRUD                /notes/folders/

List filters: ?pinned=&archived=&folder_id=&tag_ids=&tag_id=&area_id=&category_id=&search=&ordering=
Phase-1 aliases: also mounted at /notes/notes/; write accepts
body/tags/area/category/folder/is_archived spellings.
``archived`` defaults to false (archived notes hidden); pass
``archived=true`` for only archived, ``archived=all`` for both.
"""
from django.db.models import Count, Q
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from modules.notes.application import services
from modules.notes.infrastructure.models import Note, NoteFolder
from modules.notes.interfaces.api.serializers import (
    NoteFolderSerializer,
    NoteSerializer,
    NoteVersionSerializer,
)
from shared.pagination import (
    build_paginated_response,
    paginate_queryset,
    parse_ordering,
    parse_pagination_params,
)


def _parse_bool(raw, field):
    if raw is None:
        return None
    lowered = str(raw).strip().lower()
    if lowered in ("true", "1", "yes"):
        return True
    if lowered in ("false", "0", "no"):
        return False
    raise ValidationError({field: ["A valid boolean is required."]})


class NoteFolderViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = NoteFolderSerializer

    def get_queryset(self):
        return (
            NoteFolder.objects.for_owner(self.request.user)
            .select_related("parent")
            .annotate(
                note_count_annotated=Count(
                    "notes", filter=Q(notes__is_deleted=False)
                )
            )
            .order_by("sort_order", "name")
        )

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    def perform_destroy(self, instance):
        # Soft delete; notes in the folder keep existing with folder kept
        # pointing at the (soft-deleted) folder row, so detach them first.
        instance.notes.filter(is_deleted=False).update(folder=None)
        instance.delete()


def _normalize_write_data(data):
    """Map phase-1 write spellings onto the livefix serializer keys."""
    data = data.copy() if hasattr(data, "copy") else dict(data)
    tags = data.pop("tags", None)
    if tags is not None and "tag_ids" not in data:
        if isinstance(tags, (list, tuple)):
            data["tag_ids"] = [
                t.get("id") if isinstance(t, dict) else t for t in tags
            ]
        else:
            data["tag_ids"] = tags
    return data


class NoteViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = NoteSerializer

    def get_queryset(self):
        return (
            Note.objects.for_owner(self.request.user)
            .select_related("folder", "area", "category")
            .prefetch_related("tags")
        )

    # -- list with explicit filters + P1 envelope -------------------------
    def list(self, request, *args, **kwargs):
        params = request.query_params
        qs = self.get_queryset()

        archived_raw = params.get("archived")
        if archived_raw is not None and str(archived_raw).lower() == "all":
            pass
        else:
            archived = _parse_bool(archived_raw, "archived")
            if archived is None:
                archived = False
            qs = qs.filter(archived_at__isnull=not archived)

        pinned = _parse_bool(params.get("pinned"), "pinned")
        if pinned is not None:
            qs = qs.filter(is_pinned=pinned)

        folder_id = params.get("folder_id")
        if folder_id:
            if folder_id.lower() in ("null", "none"):
                qs = qs.filter(folder__isnull=True)
            else:
                qs = qs.filter(folder_id=folder_id)

        if params.get("para_bucket"):
            qs = qs.filter(para_bucket=params["para_bucket"])
        if params.get("template_type"):
            qs = qs.filter(template_type=params["template_type"])
        if params.get("project_id"):
            qs = qs.filter(project_id=params["project_id"])
        if params.get("area_id") or params.get("area"):
            qs = qs.filter(area_id=params.get("area_id") or params.get("area"))
        if params.get("category_id"):
            qs = qs.filter(category_id=params["category_id"])

        tag_ids = []
        for raw in params.getlist("tag_ids") + params.getlist("tag_id"):
            tag_ids.extend(t.strip() for t in raw.split(",") if t.strip())
        if tag_ids:
            qs = qs.filter(tags__id__in=tag_ids).distinct()

        search = params.get("search", "").strip()
        if search:
            qs = qs.filter(
                Q(title__icontains=search) | Q(content__icontains=search)
            )

        ordering = parse_ordering(
            params,
            allowed_fields={"created_at", "updated_at", "title", "is_pinned"},
            default=["-is_pinned", "-updated_at"],
        )
        qs = qs.order_by(*ordering)

        page_params = parse_pagination_params(params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    # -- create / update ---------------------------------------------------
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=_normalize_write_data(request.data))
        serializer.is_valid(raise_exception=True)
        tags = serializer.validated_data.pop("tags", None)
        note = Note.objects.create(owner=request.user, **serializer.validated_data)
        if tags:
            note.tags.set(tags)
        if request.data.get("is_archived"):
            note = services.set_archived(note, True)
        return Response(
            self.get_serializer(note).data, status=status.HTTP_201_CREATED
        )

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop("partial", False)
        note = self.get_object()
        serializer = self.get_serializer(
            note, data=_normalize_write_data(request.data), partial=partial)
        serializer.is_valid(raise_exception=True)
        services.update_note(note, **serializer.validated_data)
        if "is_archived" in request.data:
            services.set_archived(note, bool(request.data.get("is_archived")))
        note.refresh_from_db()
        return Response(self.get_serializer(note).data)

    def perform_destroy(self, instance):
        instance.delete()  # soft delete (BaseModel)

    # -- actions ------------------------------------------------------------
    @action(detail=True, methods=["post"])
    def pin(self, request, pk=None):
        note = services.set_pinned(self.get_object(), True)
        return Response(self.get_serializer(note).data)

    @action(detail=True, methods=["post"])
    def unpin(self, request, pk=None):
        note = services.set_pinned(self.get_object(), False)
        return Response(self.get_serializer(note).data)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        note = services.set_archived(self.get_object(), True)
        return Response(self.get_serializer(note).data)

    @action(detail=True, methods=["post"])
    def unarchive(self, request, pk=None):
        note = services.set_archived(self.get_object(), False)
        return Response(self.get_serializer(note).data)

    @action(detail=False, methods=["get"])
    def templates(self, request):
        """GET /notes/templates/ (57)."""
        from modules.relations.application.phase2 import NOTE_TEMPLATES
        return Response({"templates": [
            {"template_type": key, **value}
            for key, value in NOTE_TEMPLATES.items()]})

    @action(detail=False, methods=["post"], url_path="from-template")
    def from_template(self, request):
        """POST /notes/from-template/ {template_type,title?,project_id?,
        area_id?,template_data?,content?} (57)."""
        from modules.relations.application.phase2 import NOTE_TEMPLATES
        template_type = request.data.get("template_type", "blank")
        template = NOTE_TEMPLATES.get(template_type)
        if template is None:
            return Response(
                {"error": f"Unknown template_type {template_type!r}",
                 "valid": sorted(NOTE_TEMPLATES)},
                status=status.HTTP_400_BAD_REQUEST)
        project = None
        if request.data.get("project_id"):
            from modules.projects.infrastructure.models import Project
            project = Project.objects.filter(
                id=request.data["project_id"], owner=request.user,
                is_deleted=False).first()
            if project is None:
                return Response({"error": "Project not found"},
                                status=status.HTTP_400_BAD_REQUEST)
        note = Note.objects.create(
            owner=request.user,
            title=request.data.get("title") or template["title"],
            content=request.data.get("content") or template["content"],
            template_type=template_type,
            template_data=request.data.get("template_data") or {
                "sections": template["sections"]},
            project=project,
            area_id=request.data.get("area_id"),
            para_bucket=("project" if project else
                         request.data.get("para_bucket", "resource")),
        )
        if project:
            try:
                from modules.relations.application import services as link_svc
                link_svc.create_link(request.user, "note", note.id,
                                     "project", project.id, "belongs_to")
            except Exception:
                pass
        return Response(self.get_serializer(note).data,
                        status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["post"], url_path="auto-archive")
    def auto_archive(self, request):
        """POST /notes/auto-archive/ notes of completed projects (56)."""
        from modules.relations.application.phase2 import (
            auto_archive_project_notes)
        count = auto_archive_project_notes(request.user)
        return Response({"archived": count})

    @action(detail=True, methods=["post"], url_path="action-items")
    def action_items(self, request, pk=None):
        """POST /notes/{id}/action-items/ extract '- [ ]' lines to tasks."""
        import re
        from modules.planner.infrastructure.models import Task
        note = self.get_object()
        created = []
        for line in (note.content or "").splitlines():
            match = re.match(r"\s*- \[ \]\s+(.+)", line)
            if not match:
                continue
            title = match.group(1).strip()
            if Task.objects.filter(
                    owner=request.user, title=title,
                    project_id=note.project_id, is_deleted=False).exists():
                continue
            task = Task.objects.create(
                owner=request.user, title=title, status="todo",
                horizon="anytime", project_id=note.project_id)
            try:
                from modules.relations.application import services as link_svc
                link_svc.create_link(request.user, "task", task.id,
                                     "note", note.id, "related")
            except Exception:
                pass
            created.append({"id": str(task.id), "title": task.title})
        return Response({"created": len(created), "tasks": created},
                        status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["get"])
    def versions(self, request, pk=None):
        note = self.get_object()
        qs = note.versions.filter(is_deleted=False).order_by("-version")
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = NoteVersionSerializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))
