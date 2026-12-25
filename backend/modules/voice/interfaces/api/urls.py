"""Voice API URLs. Mounted at /api/v1/voice/."""
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from modules.voice.interfaces.api.views import (
    ConfirmCommandView,
    InterpretCommandView,
    TranscriptionViewSet,
)

router = DefaultRouter()
router.register(r"transcriptions", TranscriptionViewSet, basename="transcription")

urlpatterns = [
    path("commands/interpret/", InterpretCommandView.as_view(),
         name="voice-interpret"),
    # Alias: same view; execute=true creates the linked entity.
    path("commands/execute/", InterpretCommandView.as_view(),
         name="voice-execute"),
    path("commands/confirm/", ConfirmCommandView.as_view(),
         name="voice-confirm"),
    path("", include(router.urls)),
]
