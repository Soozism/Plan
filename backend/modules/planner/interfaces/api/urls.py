"""
Planner API URLs.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.planner.interfaces.api.views import (
    TaskViewSet, TaskDependencyViewSet, CalendarEventViewSet,
    TimeEntryViewSet, TimeBlockViewSet, ScheduleViewSet, WeekBoardViewSet,
)

router = DefaultRouter()
router.register(r"tasks", TaskViewSet, basename="tasks")
router.register(r"task-dependencies", TaskDependencyViewSet, basename="task-dependencies")
router.register(r"calendar", CalendarEventViewSet, basename="calendar")
router.register(r"time-entries", TimeEntryViewSet, basename="time-entries")
router.register(r"time-blocks", TimeBlockViewSet, basename="time-blocks")
router.register(r"schedule", ScheduleViewSet, basename="schedule")
router.register(r"week-board", WeekBoardViewSet, basename="week-board")

from modules.relations.interfaces.api.phase3_views import (
    AutoScheduleView, CalendarOccurrencesView, DailyPageView,
    DeadlineRisksView, EveningRitualView, GanttShiftView, GanttView,
    HourlyCalendarView, MorningRitualView, OccurrenceStatusView,
    RecurringGenerateView, RecurringOccurrencesView,
    RecurringTaskDetailView, RecurringTaskListView, RitualsView,
    TimeBlockConflictsView, TimeBlockMoveView, WeeklyCycleView,
    WeeklyRolloverView, WorkloadView,
)

from modules.relations.interfaces.api.phase4_views import (
    EstimateBiasView, EstimatePadView, PlanAdherenceView,
    PlanAdherenceSettingsView,
)

from modules.relations.interfaces.api.alias_views import (
    CapacityView, ScheduleProposalView)

urlpatterns = [
    # Frontend aliases (phase 3 spellings).
    path("capacity/", CapacityView.as_view(), name="planner-capacity"),
    path("ritual/morning/", MorningRitualView.as_view(),
         name="planner-ritual-morning-alias"),
    path("ritual/evening/", EveningRitualView.as_view(),
         name="planner-ritual-evening-alias"),
    path("schedule-proposal/", ScheduleProposalView.as_view(),
         name="planner-schedule-proposal"),
    # Phase 4 (33, 67).
    path("estimate-bias/", EstimateBiasView.as_view(),
         name="planner-estimate-bias"),
    path("estimate-pad/", EstimatePadView.as_view(),
         name="planner-estimate-pad"),
    path("plan-adherence/", PlanAdherenceView.as_view(),
         name="planner-plan-adherence"),
    path("plan-adherence/settings/",
         PlanAdherenceSettingsView.as_view(),
         name="planner-plan-adherence-settings"),
    # Phase 3 (18, 19, 26, 29-32, 34) — before the router so
    # literal segments win over <pk> patterns.
    path("gantt/", GanttView.as_view(), name="planner-gantt"),
    path("gantt/shift/", GanttShiftView.as_view(), name="planner-gantt-shift"),
    path("hourly-calendar/", HourlyCalendarView.as_view(),
         name="planner-hourly-calendar"),
    path("time-blocks/conflicts/", TimeBlockConflictsView.as_view(),
         name="planner-time-block-conflicts"),
    path("time-blocks/<uuid:pk>/move/", TimeBlockMoveView.as_view(),
         name="planner-time-block-move"),
    path("workload/", WorkloadView.as_view(), name="planner-workload"),
    path("weekly-cycle/", WeeklyCycleView.as_view(),
         name="planner-weekly-cycle"),
    path("weekly-cycle/rollover/", WeeklyRolloverView.as_view(),
         name="planner-weekly-rollover"),
    path("rituals/", RitualsView.as_view(), name="planner-rituals"),
    path("rituals/morning/", MorningRitualView.as_view(),
         name="planner-ritual-morning"),
    path("rituals/evening/", EveningRitualView.as_view(),
         name="planner-ritual-evening"),
    path("auto-schedule/", AutoScheduleView.as_view(),
         name="planner-auto-schedule"),
    path("auto-schedule/propose/", AutoScheduleView.as_view(),
         name="planner-auto-schedule-propose"),
    path("deadline-risks/", DeadlineRisksView.as_view(),
         name="planner-deadline-risks"),
    path("daily-page/", DailyPageView.as_view(), name="planner-daily-page"),
    path("recurring-tasks/", RecurringTaskListView.as_view(),
         name="planner-recurring-tasks"),
    path("recurring-tasks/generate/", RecurringGenerateView.as_view(),
         name="planner-recurring-generate"),
    path("recurring-tasks/<uuid:pk>/", RecurringTaskDetailView.as_view(),
         name="planner-recurring-task"),
    path("recurring-tasks/<uuid:pk>/occurrences/",
         RecurringOccurrencesView.as_view(),
         name="planner-recurring-occurrences"),
    path("recurring-tasks/<uuid:pk>/generate/",
         RecurringGenerateView.as_view(),
         name="planner-recurring-task-generate"),
    path("occurrences/status/", OccurrenceStatusView.as_view(),
         name="planner-occurrence-status"),
    path("calendar/<uuid:pk>/occurrences/",
         CalendarOccurrencesView.as_view(),
         name="planner-calendar-occurrences"),
    path("", include(router.urls)),
]
