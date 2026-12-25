"""Notes API URLs. Mounted at /api/v1/notes/ by config.urls."""
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from modules.notes.interfaces.api.views import NoteFolderViewSet, NoteViewSet

router = DefaultRouter()
router.register(r"folders", NoteFolderViewSet, basename="note-folder")
# Phase-1 contract alias: /notes/notes/ (livefix canonical is /notes/).
router.register(r"notes", NoteViewSet, basename="note-alias")
router.register(r"", NoteViewSet, basename="note")

from modules.relations.interfaces.api.phase3_views import NoteConvertView

urlpatterns = [
    # Phase 3 (58) — before the note router's <pk> patterns.
    path("notes/<uuid:pk>/convert/", NoteConvertView.as_view(),
         name="note-convert-alias"),
    path("<uuid:pk>/convert/", NoteConvertView.as_view(),
         name="note-convert"),
    path("", include(router.urls)),
]
