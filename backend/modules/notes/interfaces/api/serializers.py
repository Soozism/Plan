"""Notes API serializers. Read and write shapes share keys (id included)."""
from rest_framework import serializers

from modules.core.infrastructure.models import Area
from modules.core.infrastructure.models import Category as CoreCategory
from modules.core.infrastructure.models import Tag as CoreTag
from modules.notes.infrastructure.models import Note, NoteFolder, NoteVersion
from modules.projects.infrastructure.models import Project


class NoteFolderSerializer(serializers.ModelSerializer):
    note_count = serializers.SerializerMethodField()

    class Meta:
        model = NoteFolder
        fields = [
            "id", "name", "parent", "color", "icon", "sort_order",
            "note_count", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "note_count", "created_at", "updated_at"]

    def get_note_count(self, obj) -> int:
        # Annotated in the viewset; fall back for freshly created folders.
        count = getattr(obj, "note_count_annotated", None)
        if count is not None:
            return count
        return obj.notes.filter(is_deleted=False).count()

    def validate_parent(self, value):
        request = self.context.get("request")
        if value is not None and request is not None:
            if value.owner_id != request.user.id or value.is_deleted:
                raise serializers.ValidationError("Folder not found.")
            if self.instance is not None and value.id == self.instance.id:
                raise serializers.ValidationError(
                    "A folder cannot be its own parent."
                )
        return value


class NoteSerializer(serializers.ModelSerializer):
    # Phase-1 aliases (body/folder/area/category) share the livefix
    # fields (content/folder_id/area_id/category_id): either spelling
    # is accepted on write and both are emitted on read.
    body = serializers.CharField(
        source="content", required=False, allow_blank=True)
    folder = serializers.PrimaryKeyRelatedField(
        queryset=NoteFolder.objects.all(), required=False, allow_null=True)
    folder_id = serializers.PrimaryKeyRelatedField(
        source="folder",
        queryset=NoteFolder.objects.all(),
        required=False,
        allow_null=True,
    )
    area = serializers.PrimaryKeyRelatedField(
        queryset=Area.objects.all(), required=False, allow_null=True)
    area_id = serializers.PrimaryKeyRelatedField(
        source="area", queryset=Area.objects.all(),
        required=False, allow_null=True)
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    category = serializers.PrimaryKeyRelatedField(
        queryset=CoreCategory.objects.all(), required=False, allow_null=True)
    category_id = serializers.PrimaryKeyRelatedField(
        source="category", queryset=CoreCategory.objects.all(),
        required=False, allow_null=True)
    tag_ids = serializers.PrimaryKeyRelatedField(
        source="tags",
        queryset=CoreTag.objects.all(),
        many=True,
        required=False,
    )
    tags = serializers.SerializerMethodField()
    is_archived = serializers.BooleanField(read_only=True)
    project = serializers.PrimaryKeyRelatedField(
        queryset=Project.objects.all(), required=False, allow_null=True)
    project_id = serializers.PrimaryKeyRelatedField(
        source="project", queryset=Project.objects.all(),
        required=False, allow_null=True)

    class Meta:
        model = Note
        fields = [
            "id", "title", "content", "body", "folder", "folder_id",
            "area", "area_id", "area_name", "area_color",
            "category", "category_id", "tag_ids", "tags",
            "is_pinned", "is_archived", "archived_at", "version",
            "para_bucket", "template_type", "template_data",
            "project", "project_id",
            "created_at", "updated_at",
        ]
        read_only_fields = [
            "id", "tags", "area_name", "area_color", "is_archived",
            "archived_at", "version", "created_at", "updated_at",
        ]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # Phase-1 payloads carry ids as strings (not UUID objects).
        for key in ("folder", "folder_id", "area", "area_id",
                    "category", "category_id", "project", "project_id"):
            if data.get(key) is not None:
                data[key] = str(data[key])
        data["tag_ids"] = [str(t) for t in data.get("tag_ids") or []]
        return data

    def get_area_name(self, obj):
        return obj.area.name if obj.area_id and obj.area else None

    def get_area_color(self, obj):
        return obj.area.color if obj.area_id and obj.area else None

    def get_tags(self, obj):
        return [
            {"id": str(t.id), "name": t.name, "color": t.color}
            for t in obj.tags.all()
        ]

    def _check_owner(self, value, label):
        request = self.context.get("request")
        if value is not None and request is not None:
            if value.owner_id != request.user.id or value.is_deleted:
                raise serializers.ValidationError(f"{label} not found.")
        return value

    def validate_folder(self, value):
        return self._check_owner(value, "Folder")

    def validate_folder_id(self, value):
        return self._check_owner(value, "Folder")

    def validate_area(self, value):
        return self._check_owner(value, "Area")

    def validate_area_id(self, value):
        return self._check_owner(value, "Area")

    def validate_category(self, value):
        return self._check_owner(value, "Category")

    def validate_category_id(self, value):
        return self._check_owner(value, "Category")

    def validate_project(self, value):
        return self._check_owner(value, "Project")

    def validate_project_id(self, value):
        return self._check_owner(value, "Project")

    def validate_tag_ids(self, value):
        for tag in value:
            self._check_owner(tag, "Tag")
        return value


class NoteVersionSerializer(serializers.ModelSerializer):
    note_id = serializers.UUIDField(source="note.id", read_only=True)

    class Meta:
        model = NoteVersion
        fields = [
            "id", "note_id", "version", "title", "content", "created_at",
        ]
        read_only_fields = fields
