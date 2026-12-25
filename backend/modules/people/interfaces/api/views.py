"""People API views."""
from rest_framework import viewsets, status, mixins
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.db import models
from django.utils.dateparse import parse_date, parse_datetime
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
from shared.pagination import PaginationParams, parse_ordering, parse_pagination_params
from shared.domain.value_objects import Timezone


def _parse_bool(query_params, name):
    raw = query_params.get(name)
    if raw is None:
        return None
    if raw.lower() in ("true", "1", "yes"):
        return True
    if raw.lower() in ("false", "0", "no"):
        return False
    raise ValidationError({name: ["Must be true or false."]})


def _parse_uuid(raw, name):
    if raw is None or raw == "":
        return None
    try:
        return uuid.UUID(str(raw))
    except (ValueError, AttributeError, TypeError):
        raise ValidationError({name: ["A valid UUID is required."]})


def _parse_enum(enum_cls, raw, name):
    if raw is None or raw == "":
        return None
    try:
        return enum_cls(raw)
    except ValueError:
        raise ValidationError({name: [f"Invalid value: {raw}"]})


def _parse_date_param(raw, name):
    if raw is None or raw == "":
        return None
    parsed = parse_date(str(raw))
    if parsed is None:
        raise ValidationError({name: ["A valid date (YYYY-MM-DD) is required."]})
    return parsed


def _parse_datetime_param(raw, name):
    if raw is None or raw == "":
        return None
    parsed = parse_datetime(str(raw))
    if parsed is None:
        parsed_date = parse_date(str(raw))
        if parsed_date is not None:
            parsed = datetime.combine(parsed_date, time.min)
    if parsed is None:
        raise ValidationError({name: ["A valid ISO datetime is required."]})
    return parsed


class ContactViewSet(viewsets.ModelViewSet):
    """Contact management API."""
    permission_classes = [IsAuthenticated]
    serializer_class = ContactSerializer

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.service = ContactService()

    def get_queryset(self):
        return Contact.objects.for_owner(self.request.user).select_related(
            "category", "area"
        ).prefetch_related("tags")

    def get_serializer_class(self):
        if self.action == "create":
            return ContactCreateSerializer
        elif self.action in ["update", "partial_update"]:
            return ContactUpdateSerializer
        return ContactSerializer

    def list(self, request, *args, **kwargs):
        query = ListContactsQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
            search=request.query_params.get("search"),
            relationship_type=_parse_enum(
                RelationshipType,
                request.query_params.get("relationship_type"),
                "relationship_type",
            ),
            is_favorite=_parse_bool(request.query_params, "is_favorite"),
            is_archived=_parse_bool(request.query_params, "is_archived"),
            area_id=(request.query_params.get("area_id")
                     or request.query_params.get("area")),
            has_birthday_this_month=bool(
                _parse_bool(request.query_params, "birthday_this_month")
            ),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "first_name", "last_name", "display_name", "email",
                    "birthday", "relationship_type", "is_favorite",
                    "created_at", "updated_at",
                },
                default=["last_name", "first_name"],
            ),
        )

        response = self.service.list_contacts(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = ContactCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        tag_ids = data.get("tag_ids")
        if tag_ids is None and data.get("tags") is not None:
            tag_ids = [tag.id for tag in data["tags"]]
        category_id = data.get("category_id")
        if category_id is None and data.get("category") is not None:
            category_id = data["category"].id
        command = CreateContactCommand(
            owner_id=request.user.id,
            first_name=data["first_name"],
            last_name=data.get("last_name", ""),
            email=data.get("email", ""),
            phone=data.get("phone", ""),
            address=data.get("address", ""),
            birthday=data.get("birthday"),
            timezone=data.get("timezone", "UTC"),
            relationship_type=RelationshipType(
                data.get("relationship_type", RelationshipType.OTHER.value)
            ),
            description=data.get("description", ""),
            notes=data.get("notes", ""),
            is_favorite=data.get("is_favorite", False),
            tag_ids=tag_ids or [],
            category_id=category_id,
            area_id=(data.get("area_id")
                     or (data["area"].id if data.get("area") else None)),
        )

        contact_dto = self.service.create_contact(command)
        contact = Contact.objects.get(id=contact_dto.id, owner=request.user)
        changed = []
        for field in ("cadence_days", "cadence_tier", "last_touch_at",
                      "birthday_calendar", "birthday_jalali_month",
                      "birthday_jalali_day"):
            if field in data:
                setattr(contact, field, data[field]); changed.append(field)
        if changed:
            contact.save(update_fields=changed + ["updated_at"])
        serializer = ContactSerializer(contact)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        contact_id = kwargs.get("pk")
        serializer = ContactUpdateSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        tag_ids = data.get("tag_ids")
        if tag_ids is None and data.get("tags") is not None:
            tag_ids = [tag.id for tag in data["tags"]]
        fields_set = set(data.keys())
        category_id = data.get("category_id")
        if "category" in data:
            fields_set.add("category_id")
            category_id = data["category"].id if data["category"] else None
        area_id = data.get("area_id")
        if "area" in data:
            fields_set.add("area_id")
            area_id = data["area"].id if data["area"] else None
        command = UpdateContactCommand(
            contact_id=contact_id,
            owner_id=request.user.id,
            first_name=data.get("first_name"),
            last_name=data.get("last_name"),
            email=data.get("email"),
            phone=data.get("phone"),
            address=data.get("address"),
            birthday=data.get("birthday"),
            timezone=data.get("timezone"),
            relationship_type=RelationshipType(data["relationship_type"])
                if data.get("relationship_type") else None,
            description=data.get("description"),
            notes=data.get("notes"),
            is_favorite=data.get("is_favorite"),
            tag_ids=tag_ids,
            category_id=category_id,
            area_id=area_id,
            fields_set=frozenset(fields_set),
        )

        contact_dto = self.service.update_contact(command)
        contact = Contact.objects.get(id=contact_dto.id, owner=request.user)
        changed = []
        for field in ("cadence_days", "cadence_tier", "last_touch_at",
                      "birthday_calendar", "birthday_jalali_month",
                      "birthday_jalali_day"):
            if field in data:
                setattr(contact, field, data[field]); changed.append(field)
        if changed:
            contact.save(update_fields=changed + ["updated_at"])
        serializer = ContactSerializer(contact)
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

    @action(detail=True, methods=["get"])
    def timeline(self, request, pk=None):
        """GET /people/contacts/{id}/timeline/ (47)."""
        from modules.relations.application.phase2 import relationship_timeline
        contact = self.get_object()
        return Response({
            "contact_id": str(contact.id),
            "items": relationship_timeline(request.user, contact),
        })

    @action(detail=False, methods=["get"])
    def cadence(self, request):
        """GET /people/contacts/cadence/ grouped by cadence_status (46)."""
        from modules.relations.application.phase2 import contact_cadence
        groups = {"overdue": [], "due_this_week": [], "ok": [], "dormant": []}
        for contact in self.get_queryset().filter(archived_at__isnull=True):
            info = contact_cadence(request.user, contact)
            groups.setdefault(info["cadence_status"], []).append({
                "id": str(contact.id), "title": contact.display_name,
                **info})
        return Response({"groups": groups,
                         "counts": {k: len(v) for k, v in groups.items()}})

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
        query = ListContactGroupsQuery(
            owner_id=request.user.id,
            params=parse_pagination_params(request.query_params),
            search=request.query_params.get("search"),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={"name", "color", "created_at", "updated_at"},
                default=["name"],
            ),
        )

        response = self.service.list_groups(query)
        return Response(response.to_dict())

    def create(self, request, *args, **kwargs):
        serializer = ContactGroupCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = CreateContactGroupCommand(
            owner_id=request.user.id,
            name=data["name"],
            description=data.get("description", ""),
            color=data.get("color", "#6366f1"),
        )

        group_dto = self.service.create_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        group_id = kwargs.get("pk")
        serializer = ContactGroupUpdateSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        command = UpdateContactGroupCommand(
            group_id=group_id,
            owner_id=request.user.id,
            name=data.get("name"),
            description=data.get("description"),
            color=data.get("color"),
        )

        group_dto = self.service.update_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data)

    def destroy(self, request, *args, **kwargs):
        # Route through the service so memberships are removed too.
        command = DeleteContactGroupCommand(
            group_id=kwargs.get("pk"), owner_id=request.user.id
        )
        self.service.delete_group(command)
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=True, methods=["post"])
    def add_contact(self, request, pk=None):
        """Add a contact to this group."""
        contact_id = _parse_uuid(request.data.get("contact_id"), "contact_id")
        if contact_id is None:
            raise ValidationError({"contact_id": ["This field is required."]})
        command = AddContactToGroupCommand(
            group_id=pk,
            contact_id=contact_id,
            owner_id=request.user.id,
        )

        group_dto = self.service.add_contact_to_group(command)
        serializer = ContactGroupSerializer(group_dto)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def remove_contact(self, request, pk=None):
        """Remove a contact from this group."""
        contact_id = _parse_uuid(request.data.get("contact_id"), "contact_id")
        if contact_id is None:
            raise ValidationError({"contact_id": ["This field is required."]})
        command = RemoveContactFromGroupCommand(
            group_id=pk,
            contact_id=contact_id,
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
        weekday = request.query_params.get("weekday")
        if weekday is not None:
            try:
                weekday = int(weekday)
            except ValueError:
                raise ValidationError({"weekday": ["A valid integer is required."]})
            if not 0 <= weekday <= 6:
                raise ValidationError({"weekday": ["Must be between 0 and 6."]})
        query = GetAvailabilityRulesQuery(
            owner_id=request.user.id,
            contact_id=_parse_uuid(
                request.query_params.get("contact_id"), "contact_id"
            ),
            weekday=weekday,
            params=parse_pagination_params(request.query_params),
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
        include_past = _parse_bool(request.query_params, "include_past")
        query = GetContactEventsQuery(
            owner_id=request.user.id,
            contact_id=_parse_uuid(
                request.query_params.get("contact_id"), "contact_id"
            ),
            start_date=_parse_datetime_param(
                request.query_params.get("start_date"), "start_date"
            ),
            end_date=_parse_datetime_param(
                request.query_params.get("end_date"), "end_date"
            ),
            event_type=_parse_enum(
                ContactEventType,
                request.query_params.get("event_type"),
                "event_type",
            ),
            include_past=True if include_past is None else include_past,
            params=parse_pagination_params(request.query_params),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={"start", "end", "title", "created_at", "updated_at"},
                default=["start"],
            ),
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
        from modules.relations.application.phase2 import sync_contact_event
        event = ContactEvent.objects.get(id=event_dto.id, owner=request.user)
        sync_contact_event(request.user, event)
        event.refresh_from_db()
        serializer = ContactEventSerializer(event)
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
        from modules.relations.application.phase2 import sync_contact_event
        event = ContactEvent.objects.get(id=event_dto.id, owner=request.user)
        sync_contact_event(request.user, event)
        event.refresh_from_db()
        serializer = ContactEventSerializer(event)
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
        query = GetInteractionsQuery(
            owner_id=request.user.id,
            contact_id=_parse_uuid(
                request.query_params.get("contact_id"), "contact_id"
            ),
            params=parse_pagination_params(request.query_params),
            interaction_type=_parse_enum(
                InteractionType,
                request.query_params.get("interaction_type"),
                "interaction_type",
            ),
            start_date=_parse_date_param(
                request.query_params.get("start_date"), "start_date"
            ),
            end_date=_parse_date_param(
                request.query_params.get("end_date"), "end_date"
            ),
            follow_up_due=bool(_parse_bool(request.query_params, "follow_up_due")),
            ordering=parse_ordering(
                request.query_params,
                allowed_fields={
                    "occurred_at", "title", "interaction_type",
                    "follow_up_date", "created_at", "updated_at",
                },
                default=["-occurred_at"],
            ),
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
        try:
            contact = Contact.objects.get(
                id=data["contact"], owner=request.user)
            occurred = interaction_dto.occurred_at
            if occurred and (contact.last_touch_at is None
                             or occurred > contact.last_touch_at):
                contact.last_touch_at = occurred
                contact.save(update_fields=["last_touch_at", "updated_at"])
        except Exception:
            pass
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
        raw_ids = []
        for value in request.query_params.getlist("contact_ids"):
            raw_ids.extend(part.strip() for part in value.split(",") if part.strip())
        if not raw_ids:
            raise ValidationError(
                {"contact_ids": ["This query parameter is required."]}
            )
        start_date = _parse_date_param(
            request.query_params.get("start_date"), "start_date"
        )
        end_date = _parse_date_param(
            request.query_params.get("end_date"), "end_date"
        )
        if start_date is None:
            raise ValidationError({"start_date": ["This query parameter is required."]})
        if end_date is None:
            raise ValidationError({"end_date": ["This query parameter is required."]})
        try:
            duration = int(request.query_params.get("duration", 60))
        except ValueError:
            raise ValidationError({"duration": ["A valid integer is required."]})
        if not 1 <= duration <= 1440:
            raise ValidationError({"duration": ["Must be between 1 and 1440."]})
        tz_name = request.query_params.get("timezone", "UTC")
        try:
            Timezone(name=tz_name)
        except ValueError:
            raise ValidationError({"timezone": [f"Invalid timezone: {tz_name}"]})

        query = FindMutualAvailabilityQuery(
            owner_id=request.user.id,
            contact_ids=[_parse_uuid(cid, "contact_ids") for cid in raw_ids],
            start_date=start_date,
            end_date=end_date,
            duration_minutes=duration,
            timezone=tz_name,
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
        contact_id = _parse_uuid(
            request.query_params.get("contact_id"), "contact_id"
        )
        if contact_id is None:
            raise ValidationError(
                {"contact_id": ["This query parameter is required."]}
            )

        query = GetContactSummaryQuery(
            contact_id=contact_id,
            owner_id=request.user.id,
        )

        summary = self.service.get_contact_summary(query)
        # Would need a serializer for ContactSummaryDTO
        return Response(summary.to_dict() if hasattr(summary, 'to_dict') else summary.__dict__)