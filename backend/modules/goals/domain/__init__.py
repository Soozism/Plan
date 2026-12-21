"""Goals domain package."""

from modules.goals.domain.enums import (
    GoalType,
    KeyResultType,
    MilestoneStatus,
)

from modules.goals.domain.value_objects import (
    GoalProgress,
    KeyResultProgress,
    MilestoneProgress,
)

from modules.goals.domain.entities import (
    Goal,
    KeyResult,
    Milestone,
)

from modules.goals.domain.exceptions import (
    GoalNotFoundError,
    KeyResultNotFoundError,
    MilestoneNotFoundError,
    GoalStatusTransitionError,
    KeyResultValueError,
    MilestoneOverdueError,
    CircularGoalReferenceError,
)

__all__ = [
    # Enums
    "GoalType",
    "KeyResultType",
    "MilestoneStatus",
    # Value Objects
    "GoalProgress",
    "KeyResultProgress",
    "MilestoneProgress",
    # Entities
    "Goal",
    "KeyResult",
    "Milestone",
    # Exceptions
    "GoalNotFoundError",
    "KeyResultNotFoundError",
    "MilestoneNotFoundError",
    "GoalStatusTransitionError",
    "KeyResultValueError",
    "MilestoneOverdueError",
    "CircularGoalReferenceError",
]