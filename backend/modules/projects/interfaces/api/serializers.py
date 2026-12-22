"""Projects API serializers."""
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

    def get_node_count(self, obj):
        nodes = getattr(obj, "nodes", None)
        if nodes is not None and hasattr(nodes, "count"):
            return nodes.count()
        return getattr(obj, "node_count", 0) or 0

    def get_milestone_count(self, obj):
        milestones = getattr(obj, "milestones", None)
        if milestones is not None and hasattr(milestones, "count"):
            return milestones.count()
        return getattr(obj, "milestone_count", 0) or 0

    class Meta:
        model = Project
        fields = [
            "id", "owner", "title", "description", "status", "priority",
            "start_date", "target_date", "completed_at",
            "budget", "budget_currency", "color", "icon",
            "workflow_stages", "node_count", "milestone_count",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "completed_at"]


class ProjectCreateSerializer(serializers.ModelSerializer):
    title = serializers.CharField(max_length=500)

    class Meta:
        model = Project
        fields = [
            "title", "description", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
        ]


class ProjectUpdateSerializer(serializers.ModelSerializer):
    title = serializers.CharField(max_length=500, required=False)

    class Meta:
        model = Project
        fields = [
            "title", "description", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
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
                children = children.all()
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
            "status", "due_date", "completed_at", "created_at", "updated_at",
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


class ProjectFinancialSummarySerializer(serializers.Serializer):
    project_id = serializers.UUIDField()
    total_income = serializers.DecimalField(max_digits=20, decimal_places=2)
    total_expenses = serializers.DecimalField(max_digits=20, decimal_places=2)
    net_amount = serializers.DecimalField(max_digits=20, decimal_places=2)
    budget = serializers.DecimalField(max_digits=20, decimal_places=2, allow_null=True)
    budget_currency = serializers.CharField(max_length=3)
    budget_utilization = serializers.FloatField(allow_null=True)