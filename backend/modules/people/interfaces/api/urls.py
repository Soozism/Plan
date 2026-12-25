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

from modules.relations.interfaces.api.phase3_views import (
    ContactGroupMembersView, ContactPersonEventsView, PeopleNetworkView,
    PersonEventsView,
)

urlpatterns = [
    # Phase 3 (48, 49).
    path("person-events/", PersonEventsView.as_view(),
         name="people-person-events"),
    path("contacts/<uuid:pk>/person-events/",
         ContactPersonEventsView.as_view(),
         name="people-contact-person-events"),
    path("contact-groups/<uuid:pk>/members/",
         ContactGroupMembersView.as_view(),
         name="people-contact-group-members"),
    path("network-graph/", PeopleNetworkView.as_view(),
         name="people-network-graph"),
    path("", include(router.urls)),
]