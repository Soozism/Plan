"""Goals application package."""
from modules.goals.application.commands import *
from modules.goals.application.queries import *
from modules.goals.application.dtos import *
from modules.goals.application.services import (
    GoalService,
    KeyResultService,
    MilestoneService,
)

__all__ = [
    # Commands
    "CreateGoalCommand",
    "UpdateGoalCommand",
    "StartGoalCommand",
    "CompleteGoalCommand",
    "PauseGoalCommand",
    "CancelGoalCommand",
    "DeleteGoalCommand",
    "CreateKeyResultCommand",
    "UpdateKeyResultCommand",
    "UpdateKeyResultProgressCommand",
    "DeleteKeyResultCommand",
    "CreateMilestoneCommand",
    "UpdateMilestoneCommand",
    "CompleteMilestoneCommand",
    "DeleteMilestoneCommand",
    "RecalculateGoalProgressCommand",
    # Queries
    "GetGoalQuery",
    "ListGoalsQuery",
    "GetGoalProgressQuery",
    "GetKeyResultQuery",
    "ListKeyResultsQuery",
    "GetMilestoneQuery",
    "ListMilestonesQuery",
    "GetGoalSummaryQuery",
    # DTOs
    "GoalDTO",
    "GoalListResponse",
    "GoalDetailDTO",
    "KeyResultDTO",
    "KeyResultListResponse",
    "KeyResultProgressDTO",
    "MilestoneDTO",
    "MilestoneListResponse",
    "GoalProgressDTO",
    "GoalSummaryDTO",
    # Services
    "GoalService",
    "KeyResultService",
    "MilestoneService",
]