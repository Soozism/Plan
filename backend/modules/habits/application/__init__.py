"""Habits application package."""
from modules.habits.application.commands import *
from modules.habits.application.queries import *
from modules.habits.application.dtos import *
from modules.habits.application.services import HabitService
from shared.domain.enums import HabitStatus

__all__ = [
    # Commands
    "CreateHabitCommand",
    "UpdateHabitCommand",
    "CompleteHabitCommand",
    "SkipHabitCommand",
    "ActivateHabitCommand",
    "PauseHabitCommand",
    "ArchiveHabitCommand",
    "UnarchiveHabitCommand",
    "DeleteHabitCommand",
    "UpdateHabitStatisticsCommand",
    # Queries
    "GetHabitQuery",
    "ListHabitsQuery",
    "GetHabitStatisticsQuery",
    "GetHabitCompletionsQuery",
    "GetDueHabitsQuery",
    "GetHabitStreaksQuery",
    "GetHabitSummaryQuery",
    # DTOs
    "HabitScheduleDTO",
    "HabitGoalDTO",
    "HabitStatisticsDTO",
    "HabitCompletionDTO",
    "HabitCompletionListResponse",
    "HabitDTO",
    "HabitListResponse",
    "HabitSummaryDTO",
    "HabitSummaryListResponse",
    "HabitStreakDTO",
    # Services
    "HabitService",
    # Enums
    "HabitStatus",
]