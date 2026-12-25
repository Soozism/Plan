"""Projects API serializers."""
from decimal import Decimal

from rest_framework import serializers
from modules.projects.infrastructure.models import Project, ProjectNode, Milestone
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


class ProjectSerializer(serializers.ModelSerializer):
    # ``title`` is the API contract name; the model field is ``name``
    # (exposed on the model/DTO as a ``title`` alias).
    # Read views serialize application DTOs (owner_id) as well as model
    # instances (owner_id attname); support both shapes.
    title = serializers.CharField(max_length=500)
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    node_count = serializers.SerializerMethodField()
    milestone_count = serializers.SerializerMethodField()
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    category = serializers.SerializerMethodField()
    category_id = serializers.SerializerMethodField()
    tags = serializers.SerializerMethodField()
    tag_ids = serializers.SerializerMethodField()
    rollup = serializers.SerializerMethodField()
    outcome = serializers.SerializerMethodField()
    milestones = serializers.SerializerMethodField()
    people = serializers.SerializerMethodField()
    money = serializers.SerializerMethodField()

    def get_outcome(self, obj):
        return getattr(obj, "outcome", "") or ""

    def _owner_project(self, obj):
        if hasattr(obj, "_meta"):
            return obj.owner, obj
        from modules.projects.infrastructure.models import Project
        project = Project.objects.filter(
            id=obj.id, owner_id=obj.owner_id, is_deleted=False).first()
        return (project.owner, project) if project else (None, None)

    def get_milestones(self, obj):
        owner, project = self._owner_project(obj)
        if project is None:
            return []
        from modules.relations.application.phase2 import milestone_grouping
        return milestone_grouping(owner, project)

    def get_people(self, obj):
        owner, project = self._owner_project(obj)
        if project is None:
            return []
        from modules.relations.application.phase2 import involvements
        return involvements(owner, "project", project.id)

    def get_money(self, obj):
        owner, project = self._owner_project(obj)
        if project is None:
            return {}
        from modules.relations.application.phase2 import attached_money
        return attached_money(owner, "project", project)

    def _assignments(self, obj):
        if hasattr(obj, "tag_ids") and not hasattr(obj, "_meta"):
            return {
                "area": str(obj.area_id) if obj.area_id else None,
                "area_id": str(obj.area_id) if obj.area_id else None,
                "area_name": getattr(obj, "area_name", None),
                "area_color": getattr(obj, "area_color", None),
                "category": str(obj.category_id) if obj.category_id else None,
                "category_id": str(obj.category_id) if obj.category_id else None,
                "tags": [str(t) for t in obj.tag_ids],
                "tag_ids": [str(t) for t in obj.tag_ids],
            }
        from modules.relations.application.assignments import assignment_fields
        return assignment_fields(obj)

    def get_area(self, obj): return self._assignments(obj)["area"]
    def get_area_id(self, obj): return self._assignments(obj)["area_id"]
    def get_area_name(self, obj): return self._assignments(obj)["area_name"]
    def get_area_color(self, obj): return self._assignments(obj)["area_color"]
    def get_category(self, obj): return self._assignments(obj)["category"]
    def get_category_id(self, obj): return self._assignments(obj)["category_id"]
    def get_tags(self, obj): return self._assignments(obj)["tags"]
    def get_tag_ids(self, obj): return self._assignments(obj)["tag_ids"]

    def get_rollup(self, obj):
        rollup = getattr(obj, "rollup", None)
        if rollup:
            return rollup
        if hasattr(obj, "_meta"):
            from modules.relations.application.rollups import project_rollup
            return project_rollup(obj.owner, obj)
        return {}

    def get_node_count(self, obj):
        nodes = getattr(obj, "nodes", None)
        if nodes is not None and hasattr(nodes, "filter"):
            return nodes.filter(is_deleted=False).count()
        return getattr(obj, "node_count", 0) or 0

    def get_milestone_count(self, obj):
        milestones = getattr(obj, "milestones", None)
        if milestones is not None and hasattr(milestones, "filter"):
            return milestones.filter(is_deleted=False).count()
        return getattr(obj, "milestone_count", 0) or 0

    class Meta:
        model = Project
        fields = [
            "id", "owner", "title", "description", "outcome", "status",
            "priority", "milestones", "people", "money",
            "start_date", "target_date", "completed_at",
            "budget", "budget_currency", "color", "icon",
            "workflow_stages", "node_count", "milestone_count",
            "area", "area_id", "area_name", "area_color",
            "category", "category_id", "tags", "tag_ids", "rollup",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "completed_at"]


class _ProjectWriteSerializer(serializers.ModelSerializer):
    title = serializers.CharField(max_length=500)
    area = serializers.UUIDField(required=False, allow_null=True)
    area_id = serializers.UUIDField(required=False, allow_null=True)
    category = serializers.UUIDField(required=False, allow_null=True)
    category_id = serializers.UUIDField(required=False, allow_null=True)
    tags = serializers.ListField(child=serializers.UUIDField(),
                                 required=False, allow_null=True)
    tag_ids = serializers.ListField(child=serializers.UUIDField(),
                                    required=False, allow_null=True)

    def validate(self, attrs):
        for bare, canonical in (("area", "area_id"),
                                ("category", "category_id"),
                                ("tags", "tag_ids")):
            if bare in attrs:
                attrs.setdefault(canonical, attrs.pop(bare))
        return attrs
    workflow_stages = serializers.ListField(
        child=serializers.CharField(max_length=50),
        required=False,
    )
    budget = serializers.DecimalField(
        max_digits=20, decimal_places=2, required=False,
        allow_null=True, min_value=Decimal("0"),
    )

    def validate_budget_currency(self, value):
        value = (value or "").strip().upper()
        if len(value) != 3 or not value.isalpha():
            raise serializers.ValidationError(
                "Currency must be a 3-letter code (e.g. IRR, USD)."
            )
        return value


class ProjectCreateSerializer(_ProjectWriteSerializer):

    class Meta:
        model = Project
        fields = [
            "title", "description", "outcome", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
            "area", "area_id", "category", "category_id", "tags", "tag_ids",
        ]


class ProjectUpdateSerializer(_ProjectWriteSerializer):
    title = serializers.CharField(max_length=500, required=False)

    class Meta:
        model = Project
        fields = [
            "title", "description", "outcome", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
            "area", "area_id", "category", "category_id", "tags", "tag_ids",
        ]


class ProjectNodeSerializer(serializers.ModelSerializer):
    # DTOs expose owner_id/project_id/parent_id; model instances have
    # those attnames too.
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    project = serializers.UUIDField(source="project_id", read_only=True)
    parent = serializers.UUIDField(
        source="parent_id", read_only=True, allow_null=True
    )
    children = serializers.SerializerMethodField()

    class Meta:
        model = ProjectNode
        fields = [
            "id", "owner", "project", "parent", "name", "description",
            "color", "icon", "is_active", "sort_order", "workflow_stage",
            "children", "created_at", "updated_at",
        ]
        read_only_fields = [
            "id", "owner", "project", "parent", "created_at", "updated_at",
        ]

    def get_children(self, obj):
        # Tree DTOs carry nested ``children`` lists; model instances have
        # a ``children`` related manager.
        children = getattr(obj, "_prefetched_children", None)
        if children is None:
            children = getattr(obj, "children", None)
            if children is not None and hasattr(children, "all"):
                children = children.filter(is_deleted=False)
        else:
            children = [
                c for c in children if not getattr(c, "is_deleted", False)
            ]
        if not children:
            return []
        return ProjectNodeSerializer(children, many=True).data


class ProjectNodeCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ProjectNode
        fields = [
            "project", "parent", "name", "description",
            "color", "icon", "is_active", "sort_order", "workflow_stage",
        ]


class ProjectNodeUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ProjectNode
        fields = [
            "name", "description", "color", "icon",
            "is_active", "sort_order", "workflow_stage", "parent",
        ]


class MilestoneSerializer(serializers.ModelSerializer):
    tasks_total = serializers.SerializerMethodField()
    tasks_done = serializers.SerializerMethodField()
    progress_percent = serializers.SerializerMethodField()

    def _task_counts(self, obj):
        from modules.planner.infrastructure.models import Task
        qs = Task.objects.filter(milestone_id=obj.id, is_deleted=False)
        return qs.count(), qs.filter(status="done").count()

    def get_tasks_total(self, obj):
        return self._task_counts(obj)[0]

    def get_tasks_done(self, obj):
        return self._task_counts(obj)[1]

    def get_progress_percent(self, obj):
        total, done = self._task_counts(obj)
        return round(100.0 * done / total, 2) if total else 0.0

    # DTOs expose owner_id/project_id/project_node_id; model instances
    # have those attnames too.
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    project = serializers.UUIDField(source="project_id", read_only=True)
    project_node = serializers.UUIDField(
        source="project_node_id", read_only=True, allow_null=True
    )

    class Meta:
        model = Milestone
        fields = [
            "id", "owner", "project", "project_node", "title", "description",
            "status", "due_date", "completed_at", "tasks_total",
            "tasks_done", "progress_percent", "created_at", "updated_at",
        ]
        read_only_fields = [
            "id", "owner", "project", "project_node",
            "created_at", "updated_at", "completed_at",
        ]


class MilestoneCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Milestone
        fields = [
            "project", "project_node", "title", "description", "due_date",
        ]


class MilestoneUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Milestone
        fields = [
            "title", "description", "status", "due_date", "project_node",
        ]


class ProjectTreeSerializer(serializers.Serializer):
    project = ProjectSerializer()
    root_nodes = ProjectNodeSerializer(many=True)


class ProjectProgressSerializer(serializers.Serializer):
    project_id = serializers.UUIDField()
    total_nodes = serializers.IntegerField()
    completed_nodes = serializers.IntegerField()
    in_progress_nodes = serializers.IntegerField()
    total_milestones = serializers.IntegerField()
    completed_milestones = serializers.IntegerField()
    overall_progress = serializers.FloatField()
    total_tasks = serializers.IntegerField(required=False)
    completed_tasks = serializers.IntegerField(required=False)
    in_progress_tasks = serializers.IntegerField(required=False)


class ProjectFinancialSummarySerializer(serializers.Serializer):
    project_id = serializers.UUIDField()
    total_income = serializers.DecimalField(max_digits=20, decimal_places=2)
    total_expenses = serializers.DecimalField(max_digits=20, decimal_places=2)
    net_amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    budget = serializers.DecimalField(max_digits=20, decimal_places=2, allow_null=True)
    budget_currency = serializers.CharField(max_length=3)
    budget_utilization = serializers.FloatField(allow_null=True)