"""People API URLs."""
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from modules.people.interfaces.api.views import (
    ContactViewSet, ContactGroupViewSet, ContactGroupMemberViewSet,
    AvailabilityRuleViewSet, ContactEventViewSet, InteractionViewSet,
    AvailabilityViewSet, ContactSummaryViewSet,
)

router = DefaultRouter()
router.register(r"contacts", ContactViewSet, basename="contacts")
router.register(r"contact-groups", ContactGroupViewSet, basename="contact-groups")
router.register(r"group-members", ContactGroupMemberViewSet, basename="group-members")
router.register(r"availability-rules", AvailabilityRuleViewSet, basename="availability-rules")
router.register(r"contact-events", ContactEventViewSet, basename="contact-events")
router.register(r"interactions", InteractionViewSet, basename="interactions")
router.register(r"availability", AvailabilityViewSet, basename="availability")
router.register(r"summary", ContactSummaryViewSet, basename="summary")

urlpatterns = [
    path("", include(router.urls)),
]