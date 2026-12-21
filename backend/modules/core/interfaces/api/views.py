"""
Core API views.
"""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db.models import Prefetch
from modules.core.infrastructure.models import UserSettings, Tag, Category
from modules.core.interfaces.api.serializers import (
    UserSettingsSerializer,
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
                category.parent = new_parent
            except Category.DoesNotExist:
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

        # Get siblings
        siblings = Category.objects.for_owner(request.user).filter(parent=category.parent)
        if category.parent is None:
            siblings = siblings.filter(parent__isnull=True)

        # Update sort orders
        if new_order < category.sort_order:
            # Moving up - shift others down
            siblings.filter(sort_order__gte=new_order, sort_order__lt=category.sort_order).update(
                sort_order=models.F("sort_order") + 1
            )
        elif new_order > category.sort_order:
            # Moving down - shift others up
            siblings.filter(sort_order__gt=category.sort_order, sort_order__lte=new_order).update(
                sort_order=models.F("sort_order") - 1
            )

        category.sort_order = new_order
        category.save(update_fields=["sort_order", "updated_at"])
        serializer = self.get_serializer(category)
        return Response(serializer.data)
