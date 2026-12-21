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