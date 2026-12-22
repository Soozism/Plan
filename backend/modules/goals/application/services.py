"""Goals application services."""
from __future__ import annotations
from datetime import date, datetime
from decimal import Decimal
from typing import Optional, List
import uuid
from django.db import transaction as db_transaction
from django.utils import timezone
from shared.application.services import ApplicationService
from shared.domain.exceptions import ValidationError, NotFoundError, ConflictError
from modules.goals.domain.enums import GoalType, KeyResultType, MilestoneStatus
from modules.goals.domain.exceptions import (
    GoalNotFoundError,
    KeyResultNotFoundError,
    MilestoneNotFoundError,
    GoalStatusTransitionError,
    CircularGoalReferenceError,
)
from modules.goals.infrastructure.repositories import (
    GoalRepository,
    KeyResultRepository,
    MilestoneRepository,
)
from modules.goals.application.commands import *
from modules.goals.application.queries import *
from modules.goals.application.dtos import *


class GoalService(ApplicationService):
    """Goal service."""

    def __init__(self):
        super().__init__()
        self.goal_repo = GoalRepository()
        self.kr_repo = KeyResultRepository()
        self.milestone_repo = MilestoneRepository()

    def create_goal(self, command: CreateGoalCommand) -> GoalDTO:
        from modules.goals.infrastructure.models import Goal

        with db_transaction.atomic():
            goal = Goal.objects.create(
                owner_id=command.owner_id,
                title=command.title,
                description=command.description,
                goal_type=command.goal_type.value,
                start_date=command.start_date,
                target_date=command.target_date,
                parent_goal_id=command.parent_goal_id,
                project_id=command.project_id,
            )

        self._record_event("goal_created", {"goal_id": str(goal.id), "title": goal.title})
        return self._goal_to_dto(goal)

    def update_goal(self, command: UpdateGoalCommand) -> GoalDTO:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if command.title is not None:
            goal.title = command.title
        if command.description is not None:
            goal.description = command.description
        if command.goal_type is not None:
            goal.goal_type = command.goal_type.value
        if command.start_date is not None:
            goal.start_date = command.start_date
        if command.target_date is not None:
            goal.target_date = command.target_date
        if command.parent_goal_id is not None:
            if command.parent_goal_id == command.goal_id:
                raise CircularGoalReferenceError(str(command.goal_id), str(command.parent_goal_id))
            self._check_circular_reference(command.goal_id, command.parent_goal_id, command.owner_id)
            goal.parent_goal_id = command.parent_goal_id
        if command.project_id is not None:
            goal.project_id = command.project_id

        goal.save()
        self._record_event("goal_updated", {"goal_id": str(goal.id)})
        return self._goal_to_dto(goal)

    def start_goal(self, command: StartGoalCommand) -> GoalDTO:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if goal.status != "not_started":
            raise GoalStatusTransitionError(goal.status, "start")

        goal.start()
        self._record_event("goal_started", {"goal_id": str(goal.id)})
        return self._goal_to_dto(goal)

    def complete_goal(self, command: CompleteGoalCommand) -> GoalDTO:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if goal.status in ("completed", "cancelled", "not_started"):
            raise GoalStatusTransitionError(goal.status, "complete")

        goal.complete()
        self._record_event("goal_completed", {"goal_id": str(goal.id)})
        return self._goal_to_dto(goal)

    def pause_goal(self, command: PauseGoalCommand) -> GoalDTO:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if goal.status != "in_progress":
            raise GoalStatusTransitionError(goal.status, "pause")

        goal.pause()
        self._record_event("goal_paused", {"goal_id": str(goal.id)})
        return self._goal_to_dto(goal)

    def cancel_goal(self, command: CancelGoalCommand) -> GoalDTO:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if goal.status in ("completed", "cancelled"):
            raise GoalStatusTransitionError(goal.status, "cancel")

        goal.cancel()
        self._record_event("goal_cancelled", {"goal_id": str(goal.id)})
        return self._goal_to_dto(goal)

    def delete_goal(self, command: DeleteGoalCommand) -> None:
        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        if command.cascade:
            # Delete sub-goals, key results, milestones
            for sub in goal.sub_goals.all():
                sub.delete()
            goal.key_results.all().delete()
            goal.milestones.all().delete()

        goal.delete()
        self._record_event("goal_deleted", {"goal_id": str(command.goal_id)})

    def get_goal(self, query: GetGoalQuery) -> GoalDTO:
        goal = self.goal_repo.get_by_id(query.goal_id, query.owner_id)
        if not goal:
            raise GoalNotFoundError(str(query.goal_id))
        return self._goal_to_dto(goal)

    def list_goals(self, query: ListGoalsQuery) -> GoalListResponse:
        from shared.pagination import PaginationParams

        filters = {}
        if query.status:
            filters["status"] = query.status
        if query.goal_type:
            filters["goal_type"] = query.goal_type
        if query.parent_goal_id:
            filters["parent_goal_id"] = query.parent_goal_id
        if query.project_id:
            filters["project_id"] = query.project_id
        elif not query.include_sub_goals:
            filters["parent_goal__isnull"] = True

        items, total = self.goal_repo.list(query.owner_id, filters=filters)
        return GoalListResponse(
            items=[self._goal_to_dto(g) for g in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def get_goal_summary(self, query: GetGoalSummaryQuery) -> GoalSummaryDTO:
        goal = self.goal_repo.get_by_id(query.goal_id, query.owner_id)
        if not goal:
            raise GoalNotFoundError(str(query.goal_id))

        key_results = []
        if query.include_key_results:
            key_results = self.kr_repo.get_for_goal(query.goal_id)

        milestones = []
        if query.include_milestones:
            milestones = self.milestone_repo.get_for_goal(query.goal_id)

        progress = goal.calculate_progress()

        return GoalSummaryDTO(
            goal=self._goal_to_dto(goal),
            key_results=[self._kr_to_dto(kr) for kr in key_results],
            milestones=[self._milestone_to_dto(m) for m in milestones],
            progress=GoalProgressDTO(
                completed=progress["completed"],
                total=progress["total"],
                percentage=progress["percentage"],
                is_complete=progress["is_complete"],
            ),
        )

    def _check_circular_reference(self, goal_id: uuid.UUID, parent_id: uuid.UUID, owner_id: uuid.UUID) -> None:
        visited = set()
        current_id = parent_id
        while current_id:
            if current_id == goal_id:
                raise CircularGoalReferenceError(str(goal_id), str(parent_id))
            if current_id in visited:
                break
            visited.add(current_id)
            parent = self.goal_repo.get_by_id(current_id, owner_id)
            if not parent or not parent.parent_goal_id:
                break
            current_id = parent.parent_goal_id

    def _goal_to_dto(self, goal) -> GoalDTO:
        return GoalDTO(
            id=goal.id,
            owner_id=goal.owner_id,
            title=goal.title,
            description=goal.description,
            goal_type=GoalType(goal.goal_type),
            status=goal.status,
            start_date=goal.start_date,
            target_date=goal.target_date,
            completed_at=goal.completed_at,
            parent_goal_id=goal.parent_goal_id,
            project_id=goal.project_id,
            created_at=goal.created_at,
            updated_at=goal.updated_at,
        )

    # get_goal_summary aggregates key results/milestones; reuse the owning
    # services' converters instead of duplicating them here.
    def _kr_to_dto(self, kr) -> KeyResultDTO:
        return KeyResultService()._kr_to_dto(kr)

    def _milestone_to_dto(self, milestone) -> MilestoneDTO:
        return MilestoneService()._milestone_to_dto(milestone)


class KeyResultService(ApplicationService):
    """Key Result service."""

    def __init__(self):
        super().__init__()
        self.kr_repo = KeyResultRepository()
        self.goal_repo = GoalRepository()

    def create_key_result(self, command: CreateKeyResultCommand) -> KeyResultDTO:
        from modules.goals.infrastructure.models import KeyResult

        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        with db_transaction.atomic():
            kr = KeyResult.objects.create(
                owner_id=command.owner_id,
                goal=goal,
                title=command.title,
                description=command.description,
                key_result_type=command.key_result_type.value,
                initial_value=command.initial_value,
                current_value=command.initial_value,
                target_value=command.target_value,
                unit=command.unit,
                weight=command.weight,
            )

        self._record_event("key_result_created", {"kr_id": str(kr.id), "goal_id": str(goal.id)})
        return self._kr_to_dto(kr)

    def update_key_result(self, command: UpdateKeyResultCommand) -> KeyResultDTO:
        kr = self.kr_repo.get_by_id(command.key_result_id, command.owner_id)
        if not kr:
            raise KeyResultNotFoundError(str(command.key_result_id))

        if command.title is not None:
            kr.title = command.title
        if command.description is not None:
            kr.description = command.description
        if command.target_value is not None:
            kr.target_value = command.target_value
        if command.unit is not None:
            kr.unit = command.unit
        if command.weight is not None:
            kr.weight = command.weight

        kr.save()
        self._record_event("key_result_updated", {"kr_id": str(kr.id)})
        return self._kr_to_dto(kr)

    def update_progress(self, command: UpdateKeyResultProgressCommand) -> KeyResultDTO:
        kr = self.kr_repo.get_by_id(command.key_result_id, command.owner_id)
        if not kr:
            raise KeyResultNotFoundError(str(command.key_result_id))

        kr.update_progress(command.current_value)

        # Check if goal should be completed
        goal = kr.goal
        goal.update_from_key_results()

        self._record_event("key_result_progress_updated", {"kr_id": str(kr.id), "value": str(command.current_value)})
        return self._kr_to_dto(kr)

    def delete_key_result(self, command: DeleteKeyResultCommand) -> None:
        kr = self.kr_repo.get_by_id(command.key_result_id, command.owner_id)
        if not kr:
            raise KeyResultNotFoundError(str(command.key_result_id))

        kr.delete()
        self._record_event("key_result_deleted", {"kr_id": str(command.key_result_id)})

    def get_key_result(self, query: GetKeyResultQuery) -> KeyResultDTO:
        kr = self.kr_repo.get_by_id(query.key_result_id, query.owner_id)
        if not kr:
            raise KeyResultNotFoundError(str(query.key_result_id))
        return self._kr_to_dto(kr)

    def list_key_results(self, query: ListKeyResultsQuery) -> KeyResultListResponse:
        from shared.pagination import PaginationParams

        filters = {}
        if query.goal_id:
            filters["goal_id"] = query.goal_id

        items, total = self.kr_repo.list(query.owner_id, filters=filters)
        return KeyResultListResponse(
            items=[self._kr_to_dto(kr) for kr in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _kr_to_dto(self, kr) -> KeyResultDTO:
        return KeyResultDTO(
            id=kr.id,
            owner_id=kr.owner_id,
            goal_id=kr.goal_id,
            title=kr.title,
            description=kr.description,
            key_result_type=KeyResultType(kr.key_result_type),
            initial_value=kr.initial_value,
            current_value=kr.current_value,
            target_value=kr.target_value,
            unit=kr.unit,
            weight=kr.weight,
            created_at=kr.created_at,
            updated_at=kr.updated_at,
        )


class MilestoneService(ApplicationService):
    """Milestone service."""

    def __init__(self):
        super().__init__()
        self.milestone_repo = MilestoneRepository()
        self.goal_repo = GoalRepository()

    def create_milestone(self, command: CreateMilestoneCommand) -> MilestoneDTO:
        from modules.goals.infrastructure.models import Milestone

        goal = self.goal_repo.get_by_id(command.goal_id, command.owner_id)
        if not goal:
            raise GoalNotFoundError(str(command.goal_id))

        with db_transaction.atomic():
            milestone = Milestone.objects.create(
                owner_id=command.owner_id,
                goal=goal,
                title=command.title,
                description=command.description,
                due_date=command.due_date,
            )

        self._record_event("milestone_created", {"milestone_id": str(milestone.id), "goal_id": str(goal.id)})
        return self._milestone_to_dto(milestone)

    def update_milestone(self, command: UpdateMilestoneCommand) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise MilestoneNotFoundError(str(command.milestone_id))

        if command.title is not None:
            milestone.title = command.title
        if command.description is not None:
            milestone.description = command.description
        if command.due_date is not None:
            milestone.due_date = command.due_date

        milestone.save()
        milestone.update_status()
        self._record_event("milestone_updated", {"milestone_id": str(milestone.id)})
        return self._milestone_to_dto(milestone)

    def complete_milestone(self, command: CompleteMilestoneCommand) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise MilestoneNotFoundError(str(command.milestone_id))

        milestone.complete()
        self._record_event("milestone_completed", {"milestone_id": str(milestone.id)})
        return self._milestone_to_dto(milestone)

    def delete_milestone(self, command: DeleteMilestoneCommand) -> None:
        milestone = self.milestone_repo.get_by_id(command.milestone_id, command.owner_id)
        if not milestone:
            raise MilestoneNotFoundError(str(command.milestone_id))

        milestone.delete()
        self._record_event("milestone_deleted", {"milestone_id": str(command.milestone_id)})

    def get_milestone(self, query: GetMilestoneQuery) -> MilestoneDTO:
        milestone = self.milestone_repo.get_by_id(query.milestone_id, query.owner_id)
        if not milestone:
            raise MilestoneNotFoundError(str(query.milestone_id))
        return self._milestone_to_dto(milestone)

    def list_milestones(self, query: ListMilestonesQuery) -> MilestoneListResponse:
        from shared.pagination import PaginationParams

        filters = {}
        if query.goal_id:
            filters["goal_id"] = query.goal_id
        if query.status:
            filters["status"] = query.status
        if query.upcoming_days:
            today = date.today()
            future = today + timezone.timedelta(days=query.upcoming_days)
            filters["due_date__gte"] = today
            filters["due_date__lte"] = future

        items, total = self.milestone_repo.list(query.owner_id, filters=filters)

        # Apply overdue filter after query if needed
        if query.status == "overdue":
            items = [m for m in items if m.is_overdue]
            total = len(items)

        return MilestoneListResponse(
            items=[self._milestone_to_dto(m) for m in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _milestone_to_dto(self, milestone) -> MilestoneDTO:
        return MilestoneDTO(
            id=milestone.id,
            owner_id=milestone.owner_id,
            goal_id=milestone.goal_id,
            title=milestone.title,
            description=milestone.description,
            status=MilestoneStatus(milestone.status),
            due_date=milestone.due_date,
            completed_at=milestone.completed_at,
            created_at=milestone.created_at,
            updated_at=milestone.updated_at,
        )