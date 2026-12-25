"""Habits API URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.habits.interfaces.api.views import HabitViewSet

router = DefaultRouter()
router.register(r"habits", HabitViewSet, basename="habit")

from modules.relations.interfaces.api.phase4_views import (
    ShrinkApplyView, ShrinkDismissView, ShrinkSuggestionView,
    ShrinkSuggestionsView,
)

from modules.relations.interfaces.api.alias_views import ModuleRootView

urlpatterns = [
    path("", ModuleRootView.as_view(
        module="habits", endpoints=["habits/", "suggestions/",
                                     "shrink-suggestions/"]),
         name="habits-root"),
    # Frontend alias: /habits/suggestions/{habit_id}/accept|dismiss/
    path("suggestions/", ShrinkSuggestionsView.as_view(),
         name="habits-suggestions"),
    path("suggestions/<uuid:pk>/accept/", ShrinkApplyView.as_view(),
         name="habits-suggestion-accept"),
    path("suggestions/<uuid:pk>/dismiss/", ShrinkDismissView.as_view(),
         name="habits-suggestion-dismiss"),
    # Phase 4 (45) — literal segments before the router <pk>.
    path("shrink-suggestions/", ShrinkSuggestionsView.as_view(),
         name="habits-shrink-suggestions"),
    path("habits/<uuid:pk>/shrink-suggestion/",
         ShrinkSuggestionView.as_view(), name="habit-shrink-suggestion"),
    path("habits/<uuid:pk>/shrink-suggestion/apply/",
         ShrinkApplyView.as_view(), name="habit-shrink-apply"),
    path("habits/<uuid:pk>/shrink-suggestion/dismiss/",
         ShrinkDismissView.as_view(), name="habit-shrink-dismiss"),
    path("", include(router.urls)),
]
