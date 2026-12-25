"""
Core API views.
"""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db.models import F, Prefetch
from modules.core.infrastructure.models import (
    Area, DailySummary, SavedView, UserSettings, Tag, Category,
)
from modules.core.interfaces.api.serializers import (
    AreaSerializer, DailySummarySerializer, SavedViewSerializer,
    SavedViewWriteSerializer, UserSettingsSerializer,
    TagSerializer, TagCreateSerializer,
    CategorySerializer, CategoryCreateSerializer, CategoryTreeSerializer,
)
from shared.database.models import BaseModel


class UserSettingsViewSet(viewsets.GenericViewSet, mixins.RetrieveModelMixin, mixins.UpdateModelMixin):
    """User settings API."""
    serializer_class = UserSettingsSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        settings, _ = UserSettings.objects.get_or_create(owner=self.request.user)
        return settings

    def retrieve(self, request, *args, **kwargs):
        return super().retrieve(request, *args, **kwargs)

    def update(self, request, *args, **kwargs):
        return super().update(request, *args, **kwargs)

    def partial_update(self, request, *args, **kwargs):
        return super().partial_update(request, *args, **kwargs)


class TagViewSet(viewsets.ModelViewSet):
    """Tag management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = TagSerializer
    filterset_fields = ["name"]
    search_fields = ["name", "description"]
    ordering_fields = ["name", "created_at"]
    ordering = ["name"]

    def get_queryset(self):
        return Tag.objects.for_owner(self.request.user)

    def get_serializer_class(self):
        if self.action in ["create", "update", "partial_update"]:
            return TagCreateSerializer
        return TagSerializer

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        # Re-creating a previously deleted tag restores it instead of
        # colliding with the (owner, name) unique constraint.
        deleted = Tag.objects.filter(
            owner=request.user,
            name=serializer.validated_data["name"],
            is_deleted=True,
        ).first()
        if deleted is not None:
            for field in ("color", "description", "kind"):
                if field in serializer.validated_data:
                    setattr(deleted, field, serializer.validated_data[field])
            deleted.is_deleted = False
            deleted.deleted_at = None
            deleted.save()
            return Response(
                self.get_serializer(deleted).data,
                status=status.HTTP_201_CREATED,
            )
        self.perform_create(serializer)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["get"])
    def entities(self, request, pk=None):
        """Tag page: every entity carrying this tag, grouped by type."""
        from modules.relations.application.rollups import tag_entities
        tag = self.get_object()
        return Response(tag_entities(request.user, tag))


class AreaViewSet(viewsets.ModelViewSet):
    """Life areas. User-created only: nothing is seeded, ever.

    A new user (or one who deleted every area) lists ``[]``.
    Filters: ``?archived=true`` / ``?is_archived=true`` (archived only),
    ``?include_archived=true`` (all); default excludes archived.
    """
    permission_classes = [IsAuthenticated]
    serializer_class = AreaSerializer
    ordering = ["sort_order", "name"]

    def get_queryset(self):
        return Area.objects.for_owner(self.request.user)

    def list(self, request, *args, **kwargs):
        areas = self.get_queryset()
        archived = (request.query_params.get("archived")
                    or request.query_params.get("is_archived"))
        if archived in ("true", "1"):
            areas = areas.filter(archived=True)
        elif archived in ("false", "0"):
            areas = areas.filter(archived=False)
        elif request.query_params.get("include_archived") not in ("true", "1"):
            areas = areas.filter(archived=False)
        return Response(self.get_serializer(areas, many=True).data)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        # Re-creating a soft-deleted area (e.g. a seed-named area removed
        # by the cleanup migration) restores it instead of colliding
        # with the (owner, name) unique constraint.
        deleted = Area.objects.filter(
            owner=request.user,
            name=serializer.validated_data["name"],
            is_deleted=True,
        ).first()
        if deleted is not None:
            for field in ("color", "icon", "sort_order", "archived"):
                if field in serializer.validated_data:
                    setattr(deleted, field, serializer.validated_data[field])
            deleted.is_deleted = False
            deleted.deleted_at = None
            deleted.save()
            return Response(self.get_serializer(deleted).data,
                            status=status.HTTP_201_CREATED)
        serializer.save(owner=request.user)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        area = self.get_object()
        area.archived = True
        area.save(update_fields=["archived", "updated_at"])
        return Response(self.get_serializer(area).data)

    @action(detail=True, methods=["post"])
    def unarchive(self, request, pk=None):
        area = self.get_object()
        area.archived = False
        area.save(update_fields=["archived", "updated_at"])
        return Response(self.get_serializer(area).data)

    @action(detail=True, methods=["get"], url_path="detail")
    def detail_aggregate(self, request, pk=None):
        """Area detail page aggregate: counts + recent + finance."""
        from modules.relations.application.rollups import area_detail
        area = self.get_object()
        return Response(area_detail(request.user, area))

    @action(detail=True, methods=["get"], url_path="aggregate")
    def aggregate(self, request, pk=None):
        """Alias of detail/ (frontend ApiPaths.areaAggregate)."""
        return self.detail_aggregate(request, pk=pk)

    @action(detail=True, methods=["get"])
    def entities(self, request, pk=None):
        from modules.relations.application.rollups import area_entities
        area = self.get_object()
        return Response(area_entities(request.user, area))

    @action(detail=True, methods=["get"])
    def rollup(self, request, pk=None):
        # Superset of the legacy rollup: counts (singular+plural),
        # recent per section, Rial finance totals.
        from modules.relations.application.rollups import area_detail
        area = self.get_object()
        return Response(area_detail(request.user, area))


class CategoryViewSet(viewsets.ModelViewSet):
    """Category management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = CategorySerializer
    filterset_fields = ["parent", "is_active"]
    search_fields = ["name", "description"]
    ordering_fields = ["sort_order", "name", "created_at"]
    ordering = ["sort_order", "name"]

    def get_queryset(self):
        return Category.objects.for_owner(self.request.user).select_related("parent")

    def get_serializer_class(self):
        if self.action == "tree":
            return CategoryTreeSerializer
        if self.action in ["create", "update", "partial_update"]:
            return CategoryCreateSerializer
        return CategorySerializer

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        # Re-creating a previously deleted category (same parent + name)
        # restores it instead of colliding with the unique constraint.
        parent = serializer.validated_data.get("parent")
        deleted_qs = Category.objects.filter(
            owner=request.user,
            name=serializer.validated_data["name"],
            is_deleted=True,
        )
        deleted_qs = (
            deleted_qs.filter(parent=parent)
            if parent is not None
            else deleted_qs.filter(parent__isnull=True)
        )
        deleted = deleted_qs.first()
        if deleted is not None:
            for field in ("description", "color", "icon", "is_active", "sort_order"):
                if field in serializer.validated_data:
                    setattr(deleted, field, serializer.validated_data[field])
            deleted.is_deleted = False
            deleted.deleted_at = None
            deleted.save()
            return Response(
                self.get_serializer(deleted).data,
                status=status.HTTP_201_CREATED,
            )
        self.perform_create(serializer)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["get"])
    def tree(self, request):
        """Get category tree (root categories with nested children)."""
        roots = self.get_queryset().filter(parent__isnull=True, is_active=True)
        # Prefetch children recursively
        def prefetch_children(queryset):
            return queryset.prefetch_related(
                Prefetch("children", queryset=prefetch_children(Category.objects.for_owner(request.user)))
            )
        # Simple approach - just get roots and let serializer handle children
        serializer = self.get_serializer(roots, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def move(self, request, pk=None):
        """Move category to new parent."""
        category = self.get_object()
        new_parent_id = request.data.get("parent_id")

        if new_parent_id:
            try:
                new_parent = Category.objects.for_owner(request.user).get(id=new_parent_id)
                # Prevent circular reference
                if new_parent == category or category in new_parent.get_descendants():
                    return Response(
                        {"error": "Cannot move category to its own descendant"},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                # Duplicate name under the new parent would hit the
                # unique constraint; report it as a conflict instead.
                clash = Category.objects.for_owner(request.user).filter(
                    parent=new_parent, name=category.name
                ).exclude(pk=category.pk).exists()
                if clash:
                    return Response(
                        {"error": "A category with this name already exists there"},
                        status=status.HTTP_409_CONFLICT,
                    )
                category.parent = new_parent
            except (Category.DoesNotExist, DjangoValidationError, ValueError):
                return Response(
                    {"error": "Parent category not found"},
                    status=status.HTTP_404_NOT_FOUND,
                )
        else:
            category.parent = None

        category.save(update_fields=["parent", "updated_at"])
        serializer = self.get_serializer(category)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def reorder(self, request, pk=None):
        """Reorder category among siblings."""
        category = self.get_object()
        new_order = request.data.get("sort_order", 0)
        if isinstance(new_order, bool) or not isinstance(new_order, int):
            return Response(
                {"error": "sort_order must be an integer"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Get siblings
        siblings = Category.objects.for_owner(request.user).filter(parent=category.parent)
        if category.parent is None:
            siblings = siblings.filter(parent__isnull=True)

        # Update sort orders
        if new_order < category.sort_order:
            # Moving up - shift others down
            siblings.filter(sort_order__gte=new_order, sort_order__lt=category.sort_order).update(
                sort_order=F("sort_order") + 1
            )
        elif new_order > category.sort_order:
            # Moving down - shift others up
            siblings.filter(sort_order__gt=category.sort_order, sort_order__lte=new_order).update(
                sort_order=F("sort_order") - 1
            )

        category.sort_order = new_order
        category.save(update_fields=["sort_order", "updated_at"])
        serializer = self.get_serializer(category)
        return Response(serializer.data)

    @action(detail=True, methods=["get"])
    def entities(self, request, pk=None):
        """Category page: entities in this category, grouped by type."""
        from modules.relations.application.rollups import category_entities
        category = self.get_object()
        return Response(category_entities(request.user, category))



class SavedViewViewSet(viewsets.ModelViewSet):
    """CRUD /core/saved-views/ + GET {id}/apply/ (board/list cards)."""
    permission_classes = [IsAuthenticated]
    ordering = ["module", "sort_order", "name"]

    def get_queryset(self):
        qs = SavedView.objects.for_owner(self.request.user)
        module = self.request.query_params.get("module")
        if module:
            qs = qs.filter(module=module.lower())
        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return SavedViewWriteSerializer
        return SavedViewSerializer

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return Response(SavedViewSerializer(serializer.instance).data,
                        status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop("partial", False)
        instance = self.get_object()
        serializer = self.get_serializer(
            instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(SavedViewSerializer(instance).data)

    @action(detail=True, methods=["get"])
    def apply(self, request, pk=None):
        from modules.relations.application.phase2 import board
        view = self.get_object()
        result = board(request.user, module=view.module,
                       group_by=view.group_by or None,
                       filter_json=view.filter_json,
                       sort=view.sort or None, layout=view.layout)
        result["saved_view"] = SavedViewSerializer(view).data
        return Response(result)


class DailySummaryViewSet(viewsets.ReadOnlyModelViewSet):
    """GET /core/daily-summaries/ (+ POST generate/?date=YYYY-MM-DD)."""
    permission_classes = [IsAuthenticated]
    serializer_class = DailySummarySerializer
    ordering = ["-date"]

    def get_queryset(self):
        return DailySummary.objects.for_owner(self.request.user)

    @action(detail=False, methods=["post"])
    def generate(self, request):
        from datetime import date as _date
        from modules.relations.application.phase2 import (
            compute_daily_summary, daily_summary_payload)
        raw = request.data.get("date") or request.query_params.get("date")
        try:
            day = _date.fromisoformat(raw) if raw else None
        except ValueError:
            return Response({"date": "YYYY-MM-DD required"},
                            status=status.HTTP_400_BAD_REQUEST)
        row = compute_daily_summary(request.user, day)
        return Response(daily_summary_payload(row),
                        status=status.HTTP_201_CREATED)
