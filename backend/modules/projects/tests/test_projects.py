"""Tests for projects module."""
import pytest
from datetime import datetime, timedelta
from django.utils import timezone
from modules.projects.infrastructure.models import Project, ProjectNode, Milestone
from modules.projects.domain.enums import ProjectStatus, ProjectPriority, MilestoneStatus
from modules.projects.application.services import ProjectService
from modules.projects.application.commands import *

UserModel = None


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpassword123",
    )


@pytest.mark.django_db
class TestProjectModel:
    """Test Project model."""

    def test_create_project(self, user):
        project = Project.objects.create(
            owner=user,
            name="Test Project",
            description="A test project",
            status=ProjectStatus.PLANNING,
            priority=ProjectPriority.HIGH,
        )
        assert project.name == "Test Project"
        assert project.status == ProjectStatus.PLANNING
        assert project.priority == ProjectPriority.HIGH
        assert project.owner == user

    def test_project_completion(self, user):
        project = Project.objects.create(owner=user, name="To Complete", status=ProjectStatus.IN_PROGRESS)
        project.status = ProjectStatus.COMPLETED
        project.completed_at = timezone.now()
        project.save()

        assert project.status == ProjectStatus.COMPLETED
        assert project.completed_at is not None


@pytest.mark.django_db
class TestProjectNode:
    """Test ProjectNode model."""

    def test_create_node(self, user):
        project = Project.objects.create(owner=user, name="Parent Project")
        node = ProjectNode.objects.create(
            owner=user,
            project=project,
            name="Child Node",
            description="A child node",
        )

        assert node.name == "Child Node"
        assert node.project == project
        assert node.parent is None

    def test_node_hierarchy(self, user):
        project = Project.objects.create(owner=user, name="Parent Project")
        parent_node = ProjectNode.objects.create(owner=user, project=project, name="Parent")
        child_node = ProjectNode.objects.create(owner=user, project=project, name="Child", parent=parent_node)

        assert child_node.parent == parent_node
        assert child_node in parent_node.children.all()


@pytest.mark.django_db
class TestMilestone:
    """Test Milestone model."""

    def test_create_milestone(self, user):
        project = Project.objects.create(owner=user, name="Project with Milestone")
        milestone = Milestone.objects.create(
            owner=user,
            project=project,
            title="First Milestone",
            due_date=timezone.now() + timedelta(days=7),
        )

        assert milestone.title == "First Milestone"
        assert milestone.project == project
        assert milestone.status == MilestoneStatus.NOT_STARTED

    def test_milestone_completion(self, user):
        project = Project.objects.create(owner=user, name="Project")
        milestone = Milestone.objects.create(owner=user, project=project, title="Milestone")
        milestone.status = MilestoneStatus.COMPLETED
        milestone.completed_at = timezone.now()
        milestone.save()

        assert milestone.status == MilestoneStatus.COMPLETED
        assert milestone.completed_at is not None

    def test_milestone_overdue(self, user):
        project = Project.objects.create(owner=user, name="Project")
        past = timezone.now() - timedelta(days=1)
        milestone = Milestone.objects.create(owner=user, project=project, title="Overdue", due_date=past)

        assert milestone.is_overdue is True


@pytest.mark.django_db
class TestProjectService:
    """Test ProjectService."""

    def test_create_project(self, user):
        service = ProjectService()
        command = CreateProjectCommand(
            owner_id=user.id,
            title="New Project",
            description="Description",
            priority=ProjectPriority.URGENT,
        )

        project_dto = service.create_project(command)

        assert project_dto.title == "New Project"
        assert project_dto.priority == ProjectPriority.URGENT
        assert project_dto.owner_id == user.id

    def test_complete_project(self, user):
        service = ProjectService()
        command = CreateProjectCommand(owner_id=user.id, title="Project to Complete", status=ProjectStatus.IN_PROGRESS)
        project_dto = service.create_project(command)

        complete_cmd = CompleteProjectCommand(project_id=project_dto.id, owner_id=user.id)
        completed = service.complete_project(complete_cmd)

        assert completed.status == ProjectStatus.COMPLETED
        assert completed.completed_at is not None

    def test_create_node(self, user):
        service = ProjectService()
        project_cmd = CreateProjectCommand(owner_id=user.id, title="Project with Nodes")
        project_dto = service.create_project(project_cmd)

        node_cmd = CreateProjectNodeCommand(
            owner_id=user.id,
            project_id=project_dto.id,
            name="First Node",
            description="Node description",
        )
        node_dto = service.create_node(node_cmd)

        assert node_dto.name == "First Node"
        assert node_dto.project_id == project_dto.id
        assert node_dto.parent_id is None

    def test_node_hierarchy(self, user):
        service = ProjectService()
        project_cmd = CreateProjectCommand(owner_id=user.id, title="Project")
        project_dto = service.create_project(project_cmd)

        parent_cmd = CreateProjectNodeCommand(owner_id=user.id, project_id=project_dto.id, name="Parent")
        parent_dto = service.create_node(parent_cmd)

        child_cmd = CreateProjectNodeCommand(
            owner_id=user.id,
            project_id=project_dto.id,
            name="Child",
            parent_id=parent_dto.id,
        )
        child_dto = service.create_node(child_cmd)

        assert child_dto.parent_id == parent_dto.id

    def test_create_milestone(self, user):
        service = ProjectService()
        project_cmd = CreateProjectCommand(owner_id=user.id, title="Project")
        project_dto = service.create_project(project_cmd)

        milestone_cmd = CreateMilestoneCommand(
            owner_id=user.id,
            project_id=project_dto.id,
            title="First Milestone",
            due_date=timezone.now() + timedelta(days=7),
        )
        milestone_dto = service.create_milestone(milestone_cmd)

        assert milestone_dto.title == "First Milestone"
        assert milestone_dto.project_id == project_dto.id
        assert milestone_dto.status == MilestoneStatus.NOT_STARTED

    def test_complete_milestone(self, user):
        service = ProjectService()
        project_cmd = CreateProjectCommand(owner_id=user.id, title="Project")
        project_dto = service.create_project(project_cmd)

        milestone_cmd = CreateMilestoneCommand(owner_id=user.id, project_id=project_dto.id, title="Milestone")
        milestone_dto = service.create_milestone(milestone_cmd)

        complete_cmd = CompleteMilestoneCommand(milestone_id=milestone_dto.id, owner_id=user.id)
        completed = service.complete_milestone(complete_cmd)

        assert completed.status == MilestoneStatus.COMPLETED
        assert completed.completed_at is not None


@pytest.mark.django_db
class TestProjectTitleNameContract:
    """Regression: API contract uses ``title``; the model field is ``name``."""

    def test_serializer_reads_title_from_model(self, user):
        from modules.projects.interfaces.api.serializers import ProjectSerializer

        project = Project.objects.create(owner=user, name="Named Project")
        data = ProjectSerializer(project).data
        assert data["title"] == "Named Project"

    def test_title_alias_setter_writes_name(self, user):
        project = Project(owner=user, title="Via Title")
        assert project.name == "Via Title"
        project.title = "Renamed"
        assert project.name == "Renamed"

    def test_create_serializer_accepts_title(self):
        from modules.projects.interfaces.api.serializers import (
            ProjectCreateSerializer,
        )

        serializer = ProjectCreateSerializer(data={"title": "New Project"})
        assert serializer.is_valid(), serializer.errors
        assert serializer.validated_data["title"] == "New Project"


@pytest.mark.django_db
class TestProjectsApiRegression:
    """Regression: DTO/model serializer shapes and read representations.

    Read serializers must map owner/project/parent/project_node from the
    ``*_id`` attributes present on both DTOs and model instances, counts
    must be present on retrieve, and create/update/action responses must
    be the full read representation (id/owner/created_at included).
    """

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def test_create_project_response_includes_read_fields(self, user):
        response = self._client(user).post(
            "/api/v1/projects/projects/",
            {"title": "Alpha"},
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["id"]
        assert response.data["owner"] == str(user.id)
        assert response.data["title"] == "Alpha"
        assert response.data["created_at"]
        assert response.data["node_count"] == 0
        assert response.data["milestone_count"] == 0

    def test_update_project_response_includes_read_fields(self, user):
        project = Project.objects.create(owner=user, name="Before")
        response = self._client(user).patch(
            f"/api/v1/projects/projects/{project.id}/",
            {"title": "After"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(project.id)
        assert response.data["owner"] == str(user.id)
        assert response.data["title"] == "After"
        assert response.data["created_at"]
        project.refresh_from_db()
        assert project.name == "After"

    def test_retrieve_project_includes_counts_and_owner(self, user):
        project = Project.objects.create(owner=user, name="Counted")
        ProjectNode.objects.create(owner=user, project=project, name="Node")
        Milestone.objects.create(owner=user, project=project, title="Mile")
        response = self._client(user).get(
            f"/api/v1/projects/projects/{project.id}/"
        )
        assert response.status_code == 200, response.content
        assert response.data["owner"] == str(user.id)
        assert response.data["title"] == "Counted"
        assert response.data["node_count"] == 1
        assert response.data["milestone_count"] == 1

    def test_complete_project_via_api(self, user):
        project = Project.objects.create(
            owner=user, name="To Complete", status=ProjectStatus.IN_PROGRESS
        )
        ProjectNode.objects.create(owner=user, project=project, name="Node")
        response = self._client(user).post(
            f"/api/v1/projects/projects/{project.id}/complete/",
            {},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["status"] == ProjectStatus.COMPLETED.value
        assert response.data["owner"] == str(user.id)
        assert response.data["completed_at"]
        assert response.data["node_count"] == 1

    def test_cancel_project_via_api(self, user):
        project = Project.objects.create(
            owner=user, name="To Cancel", status=ProjectStatus.IN_PROGRESS
        )
        response = self._client(user).post(
            f"/api/v1/projects/projects/{project.id}/cancel/",
            {},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["status"] == ProjectStatus.CANCELLED.value
        assert response.data["owner"] == str(user.id)

    def test_project_tree_via_api_nests_children(self, user):
        project = Project.objects.create(owner=user, name="Tree")
        parent = ProjectNode.objects.create(
            owner=user, project=project, name="Parent"
        )
        child = ProjectNode.objects.create(
            owner=user, project=project, name="Child", parent=parent
        )
        response = self._client(user).get(
            f"/api/v1/projects/projects/{project.id}/tree/"
        )
        assert response.status_code == 200, response.content
        assert response.data["project"]["id"] == str(project.id)
        assert response.data["project"]["owner"] == str(user.id)
        assert response.data["project"]["node_count"] == 2
        roots = response.data["root_nodes"]
        assert len(roots) == 1
        assert roots[0]["id"] == str(parent.id)
        assert roots[0]["owner"] == str(user.id)
        assert roots[0]["project"] == str(project.id)
        assert roots[0]["parent"] is None
        assert len(roots[0]["children"]) == 1
        assert roots[0]["children"][0]["id"] == str(child.id)
        assert roots[0]["children"][0]["parent"] == str(parent.id)

    def test_create_node_via_api_returns_read_fields(self, user):
        project = Project.objects.create(owner=user, name="Nodes")
        parent = ProjectNode.objects.create(
            owner=user, project=project, name="Parent"
        )
        response = self._client(user).post(
            "/api/v1/projects/project-nodes/",
            {
                "project": str(project.id),
                "parent": str(parent.id),
                "name": "Child",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["id"]
        assert response.data["owner"] == str(user.id)
        assert response.data["project"] == str(project.id)
        assert response.data["parent"] == str(parent.id)
        assert response.data["created_at"]

    def test_move_node_via_api(self, user):
        project = Project.objects.create(owner=user, name="Move")
        parent = ProjectNode.objects.create(
            owner=user, project=project, name="Parent"
        )
        node = ProjectNode.objects.create(
            owner=user, project=project, name="Node"
        )
        response = self._client(user).post(
            f"/api/v1/projects/project-nodes/{node.id}/move/",
            {"new_parent_id": str(parent.id)},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["id"] == str(node.id)
        assert response.data["owner"] == str(user.id)
        assert response.data["project"] == str(project.id)
        assert response.data["parent"] == str(parent.id)
        node.refresh_from_db()
        assert node.parent_id == parent.id

    def test_reorder_nodes_via_api(self, user):
        project = Project.objects.create(owner=user, name="Reorder")
        node = ProjectNode.objects.create(
            owner=user, project=project, name="Node", sort_order=0
        )
        response = self._client(user).post(
            "/api/v1/projects/project-nodes/reorder/",
            {
                "project_id": str(project.id),
                "node_orders": [{"node_id": str(node.id), "sort_order": 5}],
            },
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["updated_count"] == 1
        node.refresh_from_db()
        assert node.sort_order == 5

    def test_create_milestone_via_api_returns_read_fields(self, user):
        project = Project.objects.create(owner=user, name="Miles")
        node = ProjectNode.objects.create(
            owner=user, project=project, name="Node"
        )
        response = self._client(user).post(
            "/api/v1/projects/milestones/",
            {
                "project": str(project.id),
                "project_node": str(node.id),
                "title": "First",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        assert response.data["id"]
        assert response.data["owner"] == str(user.id)
        assert response.data["project"] == str(project.id)
        assert response.data["project_node"] == str(node.id)
        assert response.data["created_at"]

    def test_complete_milestone_via_api(self, user):
        project = Project.objects.create(owner=user, name="Miles")
        node = ProjectNode.objects.create(
            owner=user, project=project, name="Node"
        )
        milestone = Milestone.objects.create(
            owner=user, project=project, project_node=node, title="Mile"
        )
        response = self._client(user).post(
            f"/api/v1/projects/milestones/{milestone.id}/complete/",
            {},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["status"] == MilestoneStatus.COMPLETED.value
        assert response.data["owner"] == str(user.id)
        assert response.data["project"] == str(project.id)
        assert response.data["project_node"] == str(node.id)
        assert response.data["completed_at"]

    def test_cancel_milestone_via_api(self, user):
        project = Project.objects.create(owner=user, name="Miles")
        milestone = Milestone.objects.create(
            owner=user, project=project, title="Mile"
        )
        response = self._client(user).post(
            f"/api/v1/projects/milestones/{milestone.id}/cancel/",
            {},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["status"] == MilestoneStatus.CANCELLED.value
        assert response.data["owner"] == str(user.id)
        assert response.data["project"] == str(project.id)
        assert response.data["project_node"] is None


@pytest.mark.django_db
class TestProjectsListApiRegression:
    """Regression: paginated projects lists 500'd (missing repo.paginate).

    ``GET /api/v1/projects/projects/?ordering=-created_at&page=1&
    page_size=50`` raised ``AttributeError: 'ProjectRepository' object
    has no attribute 'paginate'``; nodes/milestones shared the bug, and
    enum filters/search/ordering had their own 500 families.
    """

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _other_user(self):
        from django.contrib.auth import get_user_model

        return get_user_model().objects.create_user(
            email="other@example.com", password="password123"
        )

    def test_projects_list_exact_frontend_url_empty(self, user):
        response = self._client(user).get(
            "/api/v1/projects/projects/?ordering=-created_at&page=1&page_size=50"
        )
        assert response.status_code == 200, response.content
        assert response.data["items"] == []
        assert response.data["total"] == 0
        assert response.data["page_size"] == 50

    def test_projects_list_populated_and_owner_isolation(self, user):
        other = self._other_user()
        Project.objects.create(owner=user, name="Mine")
        Project.objects.create(owner=other, name="Theirs")
        response = self._client(user).get(
            "/api/v1/projects/projects/?ordering=-created_at&page=1&page_size=50"
        )
        assert response.status_code == 200, response.content
        titles = [item["title"] for item in response.data["items"]]
        assert titles == ["Mine"]

    def test_projects_list_status_priority_filters(self, user):
        Project.objects.create(
            owner=user, name="Active",
            status=ProjectStatus.IN_PROGRESS, priority=ProjectPriority.HIGH,
        )
        Project.objects.create(owner=user, name="Idea")
        client = self._client(user)
        response = client.get(
            "/api/v1/projects/projects/?status=in_progress&status=idea"
            "&page=1&page_size=50"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 2
        response = client.get(
            "/api/v1/projects/projects/?priority=high&page=1&page_size=50"
        )
        assert response.status_code == 200, response.content
        assert [i["title"] for i in response.data["items"]] == ["Active"]
        response = client.get("/api/v1/projects/projects/?status=bogus")
        assert response.status_code == 400, response.content

    def test_projects_list_search_and_ordering(self, user):
        Project.objects.create(owner=user, name="Beta")
        Project.objects.create(owner=user, name="Alpha")
        client = self._client(user)
        response = client.get("/api/v1/projects/projects/?search=alph")
        assert response.status_code == 200, response.content
        assert [i["title"] for i in response.data["items"]] == ["Alpha"]
        # ``title`` is the API name; the model field is ``name``.
        response = client.get("/api/v1/projects/projects/?ordering=title")
        assert response.status_code == 200, response.content
        assert [i["title"] for i in response.data["items"]] == ["Alpha", "Beta"]
        response = client.get(
            "/api/v1/projects/projects/?ordering=-created_at,title"
        )
        assert response.status_code == 200, response.content
        response = client.get("/api/v1/projects/projects/?ordering=nope")
        assert response.status_code == 400, response.content
        response = client.get("/api/v1/projects/projects/?page=abc")
        assert response.status_code == 400, response.content

    def test_nodes_and_milestones_lists_with_filters(self, user):
        project = Project.objects.create(owner=user, name="Alpha")
        ProjectNode.objects.create(
            owner=user, project=project, name="Node", is_active=True
        )
        Milestone.objects.create(owner=user, project=project, title="Mile")
        client = self._client(user)
        response = client.get(
            f"/api/v1/projects/project-nodes/?project_id={project.id}"
            "&is_active=true&page=1&page_size=100"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1
        response = client.get(
            f"/api/v1/projects/milestones/?project_id={project.id}"
            "&status=not_started&page=1&page_size=100"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1
        response = client.get(
            "/api/v1/projects/project-nodes/?project_id=not-a-uuid"
        )
        assert response.status_code == 400, response.content

    def test_project_create_bad_enum_is_400_and_transitions(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/projects/projects/",
            {"title": "Alpha", "status": "bogus"},
            format="json",
        )
        assert response.status_code == 400, response.content
        project = Project.objects.create(
            owner=user, name="Done", status=ProjectStatus.COMPLETED
        )
        response = client.post(
            f"/api/v1/projects/projects/{project.id}/complete/", {}, format="json"
        )
        assert response.status_code == 400, response.content
        response = client.post(
            f"/api/v1/projects/projects/{project.id}/cancel/", {}, format="json"
        )
        assert response.status_code == 400, response.content

    def test_financial_summary_owner_isolation_and_budget(self, user):
        other = self._other_user()
        project = Project.objects.create(
            owner=other, name="Theirs", budget="100.00", budget_currency="IRR"
        )
        response = self._client(user).get(
            f"/api/v1/projects/projects/{project.id}/financial_summary/"
        )
        assert response.status_code == 404, response.content
        mine = Project.objects.create(
            owner=user, name="Mine", budget="250.00", budget_currency="IRR"
        )
        response = self._client(user).get(
            f"/api/v1/projects/projects/{mine.id}/financial_summary/"
        )
        assert response.status_code == 200, response.content
        assert response.data["budget"] == 250.0
        assert response.data["budget_currency"] == "IRR"

    def test_node_parent_cycle_and_delete_with_children_are_400(self, user):
        project = Project.objects.create(owner=user, name="Alpha")
        parent = ProjectNode.objects.create(
            owner=user, project=project, name="Parent"
        )
        child = ProjectNode.objects.create(
            owner=user, project=project, name="Child", parent=parent
        )
        client = self._client(user)
        response = client.patch(
            f"/api/v1/projects/project-nodes/{parent.id}/",
            {"parent": str(child.id)},
            format="json",
        )
        assert response.status_code == 400, response.content
        response = client.delete(
            f"/api/v1/projects/project-nodes/{parent.id}/"
        )
        assert response.status_code == 400, response.content
