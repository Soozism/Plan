"""Goals application queries."""
from __future__ import annotations
from dataclasses import dataclass
from datetime import date
from typing import Optional
import uuid
from shared.application.queries import Query


@dataclass
class GetGoalQuery(Query):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListGoalsQuery(Query):
    owner_id: uuid.UUID
    status: Optional[str] = None
    goal_type: Optional[str] = None
    parent_goal_id: Optional[uuid.UUID] = None
    project_id: Optional[uuid.UUID] = None
    include_sub_goals: bool = False
    area_id: Optional[uuid.UUID] = None


@dataclass
class GetGoalProgressQuery(Query):
    goal_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class GetKeyResultQuery(Query):
    key_result_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListKeyResultsQuery(Query):
    owner_id: uuid.UUID
    goal_id: Optional[uuid.UUID] = None


@dataclass
class GetMilestoneQuery(Query):
    milestone_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListMilestonesQuery(Query):
    owner_id: uuid.UUID
    goal_id: Optional[uuid.UUID] = None
    status: Optional[str] = None
    upcoming_days: Optional[int] = None

    def __post_init__(self):
        # Query params arrive as strings; timedelta(days="7") 500s.
        if self.upcoming_days is not None:
            self.upcoming_days = int(self.upcoming_days)


@dataclass
class GetGoalSummaryQuery(Query):
    goal_id: uuid.UUID
    owner_id: uuid.UUID
    include_key_results: bool = True
    include_milestones: bool = True