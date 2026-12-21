"""Projects API serializers."""
from rest_framework import serializers
from modules.projects.infrastructure.models import Project, ProjectNode, Milestone
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus


class ProjectSerializer(serializers.ModelSerializer):
    node_count = serializers.IntegerField(read_only=True)
    milestone_count = serializers.IntegerField(read_only=True)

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
    class Meta:
        model = Project
        fields = [
            "title", "description", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
        ]


class ProjectUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Project
        fields = [
            "title", "description", "status", "priority",
            "start_date", "target_date", "budget", "budget_currency",
            "color", "icon", "workflow_stages",
        ]


class ProjectNodeSerializer(serializers.ModelSerializer):
    children = serializers.SerializerMethodField()

    class Meta:
        model = ProjectNode
        fields = [
            "id", "owner", "project", "parent", "name", "description",
            "color", "icon", "is_active", "sort_order", "workflow_stage",
            "children", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "project", "created_at", "updated_at"]

    def get_children(self, obj):
        if hasattr(obj, '_prefetched_children'):
            return ProjectNodeSerializer(obj._prefetched_children, many=True).data
        return []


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
    class Meta:
        model = Milestone
        fields = [
            "id", "owner", "project", "project_node", "title", "description",
            "status", "due_date", "completed_at", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "completed_at"]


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