"""People API views."""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db import models
from datetime import datetime, date, time, timedelta
import uuid

from modules.people.infrastructure.models import (
    Contact, ContactGroup, ContactGroupMember,
    AvailabilityRule, ContactEvent, Interaction
)
from modules.people.interfaces.api.serializers import (
    ContactSerializer, ContactCreateSerializer, ContactUpdateSerializer,
    ContactGroupSerializer, ContactGroupCreateSerializer, ContactGroupUpdateSerializer,
    ContactGroupDetailSerializer, ContactGroupMemberSerializer,
    AvailabilityRuleSerializer, ContactEventSerializer, ContactEventCreateSerializer,
    ContactEventUpdateSerializer, InteractionSerializer, InteractionCreateSerializer,
    InteractionUpdateSerializer, MutualAvailabilitySerializer,
    AvailabilityRuleInputSerializer, AvailabilityRuleUpdateInputSerializer,
    ContactEventInputSerializer, ContactEventUpdateInputSerializer,
    InteractionInputSerializer,
)
from modules.people.application.services import (
    ContactService, AvailabilityService, ContactEventService,
    InteractionService, ContactSummaryService
)
from modules.people.application.commands import *
from modules.people.application.queries import *
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType, InteractionType,
    ContactEventSource
)
from shared.pagination import PaginationParams


class ContactViewSet(viewsets.ModelViewSet):
    """Contact management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ContactSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ContactService()

    def get_queryset(self):
        return Contact.objects.for_owner(self.request.user).select_related(
            "category"
        ).prefetch_related("tags")

    def get_serializer_class(self):
        if self.action == "create":
            return ContactCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ContactUpdateSerializer
        return ContactSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = ListContactsQuery(
            owner_id=request.user.id,
            params=params,
            search=request.query_params.get("search"),
            relationship_type=RelationshipType(request.query_params["relationship_type"])
                if request.query_params.get("relationship_type") else None,
            is_favorite=request.query_params.get("is_favorite") == "true"
                if request.query_params.get("is_favorite") is not None else None,
            is_archived=request.query_params.get("is_archived") == "true"
                if request.query_params.get("is_archived") is not None else None,
            has_birthday_this_month=request.query_params.get("birthday_this_month") == "true",
            ordering=request.query_params.getlist("ordering") or ["last_name", "first_name"],
        )

        response = self.service.list_contacts(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateContactCommand(
            owner_id=request.user.id,
            first_name=request.data.get("first_name", ""),
            last_name=request.data.get("last_name", ""),
            email=request.data.get("email", ""),
            phone=request.data.get("phone", ""),
            address=request.data.get("address", ""),
            birthday=request.data.get("birthday"),
            timezone=request.data.get("timezone", "UTC"),
            relationship_type=RelationshipType(request.data.get("relationship_type", "other")),
            description=request.data.get("description", ""),
            notes=request.data.get("notes", ""),
            is_favorite=request.data.get("is_favorite", False),
        )

        contact_dto = self.service.create_contact(command)
        serializer = ContactSerializer(contact_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        contact_id = kwargs.get("pk")
        command = UpdateContactCommand(
            contact_id=contact_id,
            owner_id=request.user.id,
            first_name=request.data.get("first_name"),
            last_name=request.data.get("last_name"),
            email=request.data.get("email"),
            phone=request.data.get("phone"),
            address=request.data.get("address"),
            birthday=request.data.get("birthday"),
            timezone=request.data.get("timezone"),
            relationship_type=RelationshipType(request.data["relationship_type"])
                if request.data.get("relationship_type") else None,
            description=request.data.get("description"),
            notes=request.data.get("notes"),
            is_favorite=request.data.get("is_favorite"),
        )

        contact_dto = self.service.update_contact(command)
        serializer = ContactSerializer(contact_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def archive(self, request, pk=None):
        """Archive a contact."""
        command = ArchiveContactCommand(contact_id=pk, owner_id=request.user.id)
        contact_dto = self.service.archive_contact(command)
        serializer = ContactSerializer(contact_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def unarchive(self, request, pk=None):
        """Unarchive a contact."""
        command = UnarchiveContactCommand(contact_id=pk, owner_id=request.user.id)
        contact_dto = self.service.unarchive_contact(command)
        serializer = ContactSerializer(contact_dto)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def favorites(self, request):
        """Get favorite contacts."""
        contacts = self.service.contact_repo.get_favorites(request.user.id)
        serializer = self.get_serializer(contacts, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=["get"])
    def birthdays(self, request):
        """Get contacts with birthdays this month."""
        contacts = self.service.contact_repo.get_birthdays_this_month(request.user.id)
        serializer = self.get_serializer(contacts, many=True)
        return Response(serializer.data)


class ContactGroupViewSet(viewsets.ModelViewSet):
    """Contact group API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ContactGroupSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ContactService()

    def get_queryset(self):
        return ContactGroup.objects.for_owner(self.request.user)

    def get_serializer_class(self):
        if self.action == "create":
            return ContactGroupCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ContactGroupUpdateSerializer
        elif self.action == "retrieve":
            return ContactGroupDetailSerializer
        return ContactGroupSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = ListContactGroupsQuery(
            owner_id=request.user.id,
            params=params,
            search=request.query_params.get("search"),
            ordering=request.query_params.getlist("ordering") or ["name"],
        )

        response = self.service.list_groups(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        command = CreateContactGroupCommand(
            owner_id=request.user.id,
            name=request.data.get("name", ""),
            description=request.data.get("description", ""),
            color=request.data.get("color", "#6366f1"),
        )

        group_dto = self.service.create_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        group_id = kwargs.get("pk")
        command = UpdateContactGroupCommand(
            group_id=group_id,
            owner_id=request.user.id,
            name=request.data.get("name"),
            description=request.data.get("description"),
            color=request.data.get("color"),
        )

        group_dto = self.service.update_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def add_contact(self, request, pk=None):
        """Add a contact to this group."""
        command = AddContactToGroupCommand(
            group_id=pk,
            contact_id=request.data.get("contact_id"),
            owner_id=request.user.id,
        )

        group_dto = self.service.add_contact_to_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def remove_contact(self, request, pk=None):
        """Remove a contact from this group."""
        command = RemoveContactFromGroupCommand(
            group_id=pk,
            contact_id=request.data.get("contact_id"),
            owner_id=request.user.id,
        )

        group_dto = self.service.remove_contact_from_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data)


class ContactGroupMemberViewSet(viewsets.ReadOnlyModelViewSet):
    """Contact group membership API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ContactGroupMemberSerializer

    def get_queryset(self):
        return ContactGroupMember.objects.for_owner(self.request.user).select_related(
            "contact", "group"
        )


class AvailabilityRuleViewSet(viewsets.ModelViewSet):
    """Availability rule API."""
    permission_classes = [IsAuthenticated]
    serializer_class = AvailabilityRuleSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = AvailabilityService()

    def get_queryset(self):
        return AvailabilityRule.objects.for_owner(self.request.user).select_related("contact")

    def list(self, request, *args, **kwargs):
        query = GetAvailabilityRulesQuery(
            owner_id=request.user.id,
            contact_id=request.query_params.get("contact_id"),
            weekday=int(request.query_params["weekday"])
                if request.query_params.get("weekday") is not None else None,
        )

        response = self.service.list_availability_rules(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = AvailabilityRuleInputSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateAvailabilityRuleCommand(
            owner_id=request.user.id,
            contact_id=data["contact"],
            weekday=data["weekday"],
            start_time=data["start_time"],
            end_time=data["end_time"],
            availability_type=AvailabilityType(data["availability_type"]),
            valid_from=data.get("valid_from"),
            valid_until=data.get("valid_until"),
            source=ContactEventSource(data["source"]),
        )

        rule_dto = self.service.create_availability_rule(command)
        serializer = self.get_serializer(rule_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        rule_id = kwargs.get("pk")
        serializer = AvailabilityRuleUpdateInputSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = UpdateAvailabilityRuleCommand(
            rule_id=rule_id,
            owner_id=request.user.id,
            weekday=data.get("weekday"),
            start_time=data.get("start_time"),
            end_time=data.get("end_time"),
            availability_type=AvailabilityType(data["availability_type"])
                if data.get("availability_type") else None,
            valid_from=data.get("valid_from"),
            valid_until=data.get("valid_until"),
            source=ContactEventSource(data["source"])
                if data.get("source") else None,
        )

        rule_dto = self.service.update_availability_rule(command)
        serializer = self.get_serializer(rule_dto)
        return Response(serializer.data)


class ContactEventViewSet(viewsets.ModelViewSet):
    """Contact event API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ContactEventSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ContactEventService()

    def get_queryset(self):
        return ContactEvent.objects.for_owner(self.request.user).select_related("contact")

    def get_serializer_class(self):
        if self.action == "create":
            return ContactEventCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ContactEventUpdateSerializer
        return ContactEventSerializer

    def list(self, request, *args, **kwargs):
        query = GetContactEventsQuery(
            owner_id=request.user.id,
            contact_id=request.query_params.get("contact_id"),
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            event_type=ContactEventType(request.query_params["event_type"])
                if request.query_params.get("event_type") else None,
            include_past=request.query_params.get("include_past", "true") == "true",
        )

        response = self.service.get_events(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = ContactEventInputSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateContactEventCommand(
            owner_id=request.user.id,
            contact_id=data["contact"],
            title=data["title"],
            description=data["description"],
            event_type=ContactEventType(data["event_type"]),
            start=data["start"],
            end=data["end"],
            timezone=data["timezone"],
            all_day=data["all_day"],
            location=data["location"],
            source=ContactEventSource(data["source"]),
        )

        event_dto = self.service.create_event(command)
        serializer = ContactEventSerializer(event_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        event_id = kwargs.get("pk")
        serializer = ContactEventUpdateInputSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = UpdateContactEventCommand(
            event_id=event_id,
            owner_id=request.user.id,
            title=data.get("title"),
            description=data.get("description"),
            event_type=ContactEventType(data["event_type"])
                if data.get("event_type") else None,
            start=data.get("start"),
            end=data.get("end"),
            timezone=data.get("timezone"),
            all_day=data.get("all_day"),
            location=data.get("location"),
            source=ContactEventSource(data["source"])
                if data.get("source") else None,
            last_confirmed=data.get("last_confirmed"),
        )

        event_dto = self.service.update_event(command)
        serializer = ContactEventSerializer(event_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def confirm(self, request, pk=None):
        """Confirm a contact event."""
        command = ConfirmContactEventCommand(event_id=pk, owner_id=request.user.id)
        event_dto = self.service.confirm_event(command)
        serializer = ContactEventSerializer(event_dto)
        return Response(serializer.data)


class InteractionViewSet(viewsets.ModelViewSet):
    """Interaction history API."""
    permission_classes = [IsAuthenticated]
    serializer_class = InteractionSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = InteractionService()

    def get_queryset(self):
        return Interaction.objects.for_owner(self.request.user).select_related("contact")

    def get_serializer_class(self):
        if self.action == "create":
            return InteractionCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return InteractionUpdateSerializer
        return InteractionSerializer

    def list(self, request, *args, **kwargs):
        params = PaginationParams(
            page=int(request.query_params.get("page", 1)),
            page_size=int(request.query_params.get("page_size", 20)),
        )

        query = GetInteractionsQuery(
            owner_id=request.user.id,
            contact_id=request.query_params.get("contact_id"),
            params=params,
            interaction_type=InteractionType(request.query_params["interaction_type"])
                if request.query_params.get("interaction_type") else None,
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            follow_up_due=request.query_params.get("follow_up_due") == "true",
            ordering=request.query_params.getlist("ordering") or ["-occurred_at"],
        )

        response = self.service.list_interactions(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = InteractionInputSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateInteractionCommand(
            owner_id=request.user.id,
            contact_id=data["contact"],
            interaction_type=InteractionType(data["interaction_type"]),
            title=data["title"],
            description=data["description"],
            occurred_at=data.get("occurred_at"),
            follow_up_date=data.get("follow_up_date"),
            follow_up_notes=data["follow_up_notes"],
        )

        interaction_dto = self.service.create_interaction(command)
        serializer = InteractionSerializer(interaction_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class AvailabilityViewSet(viewsets.GenericViewSet):
    """Availability and scheduling API."""
    permission_classes = [IsAuthenticated]

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = AvailabilityService()

    @action(detail=False, methods=["get"])
    def mutual(self, request):
        """Find mutually available time slots."""
        contact_ids = request.query_params.getlist("contact_ids")
        if not contact_ids:
            return Response(
                {"error": "contact_ids query parameter is required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        query = FindMutualAvailabilityQuery(
            owner_id=request.user.id,
            contact_ids=[uuid.UUID(cid) for cid in contact_ids],
            start_date=request.query_params.get("start_date"),
            end_date=request.query_params.get("end_date"),
            duration_minutes=int(request.query_params.get("duration", 60)),
            timezone=request.query_params.get("timezone", "UTC"),
        )

        slots = self.service.find_mutual_availability(query)
        serializer = MutualAvailabilitySerializer(slots, many=True)
        return Response(serializer.data)


class ContactSummaryViewSet(viewsets.GenericViewSet):
    """Contact summary API."""
    permission_classes = [IsAuthenticated]

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ContactSummaryService()

    @action(detail=False, methods=["get"])
    def summary(self, request):
        """Get contact summary."""
        contact_id = request.query_params.get("contact_id")
        if not contact_id:
            return Response(
                {"error": "contact_id query parameter is required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        query = GetContactSummaryQuery(
            contact_id=uuid.UUID(contact_id),
            owner_id=request.user.id,
        )

        summary = self.service.get_contact_summary(query)
        # Would need a serializer for ContactSummaryDTO
        return Response(summary.to_dict() if hasattr(summary, 'to_dict') else summary.__dict__)