"""People application services."""
from __future__ import annotations
from datetime import datetime, date, time, timedelta
from typing import Optional, List
import uuid
from django.db import models
from shared.application.services import ApplicationService
from shared.domain.exceptions import NotFoundError, ValidationError
from modules.people.domain.exceptions import (
    ContactNotFoundError,
    ContactGroupNotFoundError,
    AvailabilityConflictError,
    ContactEventNotFoundError,
    InteractionNotFoundError,
)
from modules.people.domain.entities import (
    Contact, ContactGroup, AvailabilityRule, ContactEvent, Interaction
)
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)
from modules.people.domain.value_objects import TimeRange, TimeOfDay
from modules.people.application.commands import *
from modules.people.application.queries import *
from modules.people.application.dto import *
from modules.people.infrastructure.repositories import (
    ContactRepository, ContactGroupRepository,
    AvailabilityRuleRepository, ContactEventRepository,
    InteractionRepository
)


class ContactService(ApplicationService):
    """Contact management service."""

    def __init__(self):
        super().__init__()
        self.contact_repo = ContactRepository()
        self.group_repo = ContactGroupRepository()

    def create_contact(self, command: CreateContactCommand) -> ContactDTO:
        contact = Contact(
            owner_id=command.owner_id,
            first_name=command.first_name,
            last_name=command.last_name,
            email=command.email,
            phone=command.phone,
            address=command.address,
            birthday=command.birthday,
            timezone=command.timezone,
            relationship_type=command.relationship_type,
            description=command.description,
            notes=command.notes,
            is_favorite=command.is_favorite,
        )

        contact = self.contact_repo.create(contact)
        self.publish_domain_events(contact)

        return self._contact_to_dto(contact)

    def update_contact(self, command: UpdateContactCommand) -> ContactDTO:
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        updates = {}
        for field in ["first_name", "last_name", "email", "phone", "address",
                      "birthday", "timezone", "relationship_type", "description",
                      "notes", "is_favorite"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        contact.update(**updates)
        self.contact_repo.update(contact)
        self.publish_domain_events(contact)

        return self._contact_to_dto(contact)

    def archive_contact(self, command: ArchiveContactCommand) -> ContactDTO:
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        contact.archive()
        self.contact_repo.update(contact)
        self.publish_domain_events(contact)

        return self._contact_to_dto(contact)

    def unarchive_contact(self, command: UnarchiveContactCommand) -> ContactDTO:
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        contact.unarchive()
        self.contact_repo.update(contact)

        return self._contact_to_dto(contact)

    def get_contact(self, query: GetContactQuery) -> ContactDTO:
        contact = self.contact_repo.get_by_id(
            query.contact_id, query.owner_id, query.include_deleted
        )
        if not contact:
            raise ContactNotFoundError("Contact not found")

        return self._contact_to_dto(contact)

    def list_contacts(self, query: ListContactsQuery) -> ContactListResponse:
        qs = self.contact_repo.for_owner(query.owner_id)

        if query.search:
            qs = qs.filter(
                models.Q(first_name__icontains=query.search) |
                models.Q(last_name__icontains=query.search) |
                models.Q(email__icontains=query.search)
            )

        if query.relationship_type:
            qs = qs.filter(relationship_type=query.relationship_type.value)

        if query.is_favorite is not None:
            qs = qs.filter(is_favorite=query.is_favorite)

        if query.is_archived is not None:
            if query.is_archived:
                qs = qs.exclude(archived_at__isnull=True)
            else:
                qs = qs.filter(archived_at__isnull=True)

        if query.has_birthday_this_month:
            today = date.today()
            qs = qs.filter(birthday__month=today.month)

        qs = qs.order_by(*query.ordering)
        items, total = self.contact_repo.paginate(qs, query.params)

        return ContactListResponse(
            items=[self._contact_to_dto(c) for c in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def create_group(self, command: CreateContactGroupCommand) -> ContactGroupDTO:
        group = ContactGroup(
            owner_id=command.owner_id,
            name=command.name,
            description=command.description,
            color=command.color,
        )

        group = self.group_repo.create(group)
        self.publish_domain_events(group)

        return self._group_to_dto(group)

    def update_group(self, command: UpdateContactGroupCommand) -> ContactGroupDTO:
        group = self.group_repo.get_by_id(command.group_id, command.owner_id)
        if not group:
            raise ContactGroupNotFoundError("Contact group not found")

        updates = {}
        for field in ["name", "description", "color"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        group.update(**updates)
        self.group_repo.update(group)

        return self._group_to_dto(group)

    def add_contact_to_group(self, command: AddContactToGroupCommand) -> ContactGroupDTO:
        group = self.group_repo.get_by_id(command.group_id, command.owner_id)
        if not group:
            raise ContactGroupNotFoundError("Contact group not found")

        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        group.add_contact(command.contact_id)
        contact.add_to_group(command.group_id)

        self.group_repo.update(group)
        self.contact_repo.update(contact)

        return self._group_to_dto(group)

    def remove_contact_from_group(self, command: RemoveContactFromGroupCommand) -> ContactGroupDTO:
        group = self.group_repo.get_by_id(command.group_id, command.owner_id)
        if not group:
            raise ContactGroupNotFoundError("Contact group not found")

        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        group.remove_contact(command.contact_id)
        contact.remove_from_group(command.group_id)

        self.group_repo.update(group)
        self.contact_repo.update(contact)

        return self._group_to_dto(group)

    def delete_group(self, command: DeleteContactGroupCommand) -> None:
        group = self.group_repo.get_by_id(command.group_id, command.owner_id)
        if not group:
            raise ContactGroupNotFoundError("Contact group not found")

        # Remove all contacts from this group
        for contact_id in group.contact_ids:
            contact = self.contact_repo.get_by_id(contact_id, command.owner_id)
            if contact:
                contact.remove_from_group(command.group_id)
                self.contact_repo.update(contact)

        self.group_repo.delete(group)

    def get_group(self, query: GetContactGroupQuery) -> ContactGroupDTO:
        group = self.group_repo.get_by_id(query.group_id, query.owner_id)
        if not group:
            raise ContactGroupNotFoundError("Contact group not found")

        return self._group_to_dto(group)

    def list_groups(self, query: ListContactGroupsQuery) -> ContactGroupListResponse:
        qs = self.group_repo.for_owner(query.owner_id)

        if query.search:
            qs = qs.filter(
                models.Q(name__icontains=query.search) |
                models.Q(description__icontains=query.search)
            )

        qs = qs.order_by(*query.ordering)
        items, total = self.group_repo.paginate(qs, query.params)

        return ContactGroupListResponse(
            items=[self._group_to_dto(g) for g in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def _contact_to_dto(self, contact) -> ContactDTO:
        owner_id = getattr(contact, 'owner_id', None)
        if owner_id is None and hasattr(contact, 'owner'):
            owner_id = contact.owner.id if contact.owner else None

        return ContactDTO(
            id=contact.id,
            owner_id=owner_id,
            first_name=contact.first_name,
            last_name=contact.last_name,
            display_name=contact.display_name,
            email=contact.email,
            phone=contact.phone,
            address=contact.address,
            birthday=contact.birthday,
            timezone=contact.timezone,
            relationship_type=contact.relationship_type,
            description=contact.description,
            notes=contact.notes,
            is_favorite=contact.is_favorite,
            is_archived=contact.is_archived,
            group_ids=contact.group_ids,
            archived_at=contact.archived_at,
            created_at=contact.created_at,
            updated_at=contact.updated_at,
        )

    def _group_to_dto(self, group) -> ContactGroupDTO:
        owner_id = getattr(group, 'owner_id', None)
        if owner_id is None and hasattr(group, 'owner'):
            owner_id = group.owner.id if group.owner else None

        return ContactGroupDTO(
            id=group.id,
            owner_id=owner_id,
            name=group.name,
            description=group.description,
            color=group.color,
            contact_count=len(group.contact_ids),
            created_at=group.created_at,
            updated_at=group.updated_at,
        )


class AvailabilityService(ApplicationService):
    """Availability management service."""

    def __init__(self):
        super().__init__()
        self.availability_repo = AvailabilityRuleRepository()
        self.contact_repo = ContactRepository()
        self.event_repo = ContactEventRepository()

    def create_availability_rule(self, command: CreateAvailabilityRuleCommand) -> AvailabilityRuleDTO:
        # Validate contact exists
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        time_range = TimeRange(
            start=TimeOfDay(hour=command.start_time.hour, minute=command.start_time.minute),
            end=TimeOfDay(hour=command.end_time.hour, minute=command.end_time.minute),
        )

        rule = AvailabilityRule(
            owner_id=command.owner_id,
            contact_id=command.contact_id,
            weekday=command.weekday,
            time_range=time_range,
            availability_type=command.availability_type,
            valid_from=command.valid_from,
            valid_until=command.valid_until,
            source=command.source,
        )

        rule = self.availability_repo.create(rule)
        self.publish_domain_events(rule)

        return self._rule_to_dto(rule)

    def update_availability_rule(self, command: UpdateAvailabilityRuleCommand) -> AvailabilityRuleDTO:
        rule = self.availability_repo.get_by_id(command.rule_id, command.owner_id)
        if not rule:
            raise NotFoundError("Availability rule not found")

        updates = {}
        if command.weekday is not None:
            updates["weekday"] = command.weekday
        if command.start_time is not None and command.end_time is not None:
            updates["time_range"] = TimeRange(
                start=TimeOfDay(hour=command.start_time.hour, minute=command.start_time.minute),
                end=TimeOfDay(hour=command.end_time.hour, minute=command.end_time.minute),
            )
        if command.availability_type is not None:
            updates["availability_type"] = command.availability_type
        if command.valid_from is not None:
            updates["valid_from"] = command.valid_from
        if command.valid_until is not None:
            updates["valid_until"] = command.valid_until
        if command.source is not None:
            updates["source"] = command.source

        for key, value in updates.items():
            setattr(rule, key, value)

        rule.increment_version()
        self.availability_repo.update(rule)

        return self._rule_to_dto(rule)

    def delete_availability_rule(self, command: DeleteAvailabilityRuleCommand) -> None:
        rule = self.availability_repo.get_by_id(command.rule_id, command.owner_id)
        if not rule:
            raise NotFoundError("Availability rule not found")

        self.availability_repo.delete(rule)

    def list_availability_rules(self, query: GetAvailabilityRulesQuery) -> AvailabilityRuleListResponse:
        filters = {}
        if query.contact_id:
            filters['contact_id'] = query.contact_id
        if query.weekday is not None:
            filters['weekday'] = query.weekday

        items, total = self.availability_repo.list(
            query.owner_id,
            PaginationParams(page=1, page_size=100),
            filters=filters,
            ordering=["weekday", "start_time"],
        )

        return AvailabilityRuleListResponse(
            items=[self._rule_to_dto(r) for r in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def find_mutual_availability(self, query: FindMutualAvailabilityQuery) -> List[MutualAvailabilityDTO]:
        """Find mutually available time slots between owner and contacts."""
        # Get owner's calendar events (from planner)
        # For now, use a simplified approach with availability rules
        results = []

        # Get all availability rules for owner and contacts
        all_contacts = [query.owner_id] + query.contact_ids
        all_rules = {}
        for contact_id in all_contacts:
            rules = self.availability_repo.get_for_contact(contact_id)
            all_contacts[contact_id] = rules

        # For each day in range, find common free slots
        current_date = query.start_date.date()
        end_date = query.end_date.date()

        while current_date <= end_date:
            weekday = current_date.weekday()  # 0=Monday

            # Get free time ranges for each contact on this weekday
            contact_free_slots = {}
            for contact_id in all_contacts:
                free_slots = []
                for rule in all_contacts.get(contact_id, []):
                    if rule.weekday == weekday and rule.availability_type == AvailabilityType.FREE:
                        if rule.is_valid_on(current_date):
                            free_slots.append(rule.time_range)
                contact_free_slots[contact_id] = free_slots

            # Find intersections of free slots
            if contact_free_slots:
                # Start with owner's free slots
                common_slots = contact_free_slots.get(query.owner_id, []).copy()

                for contact_id in query.contact_ids:
                    other_slots = contact_free_slots.get(contact_id, [])
                    if not other_slots:
                        common_slots = []
                        break
                    # Intersect with other contact's free slots
                    new_common = []
                    for slot1 in common_slots:
                        for slot2 in other_slots:
                            if slot1.overlaps(slot2):
                                # Intersection
                                start = max(slot1.start, slot2.start)
                                end = min(slot1.end, slot2.end)
                                new_common.append(TimeRange(start=start, end=end))
                    common_slots = new_common

                # Create time slots of requested duration
                for slot in common_slots:
                    slot_start_min = slot.start.hour * 60 + slot.start.minute
                    slot_end_min = slot.end.hour * 60 + slot.end.minute
                    duration = query.duration_minutes

                    current_min = slot_start_min
                    while current_min + duration <= slot_end_min:
                        start_time = datetime.combine(
                            current_date,
                            time(hour=current_min // 60, minute=current_min % 60)
                        )
                        end_time = start_time + timedelta(minutes=duration)

                        results.append(MutualAvailabilityDTO(
                            start=start_time,
                            end=end_time,
                            duration_minutes=duration,
                            contact_availabilities={cid: "free" for cid in all_contacts},
                        ))
                        current_min += duration

            current_date += timedelta(days=1)

        return results

    def _rule_to_dto(self, rule) -> AvailabilityRuleDTO:
        owner_id = getattr(rule, 'owner_id', None)
        if owner_id is None and hasattr(rule, 'owner'):
            owner_id = rule.owner.id if rule.owner else None

        return AvailabilityRuleDTO(
            id=rule.id,
            owner_id=owner_id,
            contact_id=rule.contact_id,
            weekday=rule.weekday,
            start_time=rule.start_time,
            end_time=rule.end_time,
            availability_type=rule.availability_type,
            valid_from=rule.valid_from,
            valid_until=rule.valid_until,
            source=rule.source,
            created_at=rule.created_at,
            updated_at=rule.updated_at,
        )


class ContactEventService(ApplicationService):
    """Contact event service."""

    def __init__(self):
        super().__init__()
        self.event_repo = ContactEventRepository()
        self.contact_repo = ContactRepository()

    def create_event(self, command: CreateContactEventCommand) -> ContactEventDTO:
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        event = ContactEvent(
            owner_id=command.owner_id,
            contact_id=command.contact_id,
            title=command.title,
            description=command.description,
            event_type=command.event_type,
            start=command.start,
            end=command.end,
            timezone=command.timezone,
            all_day=command.all_day,
            location=command.location,
            source=command.source,
        )

        event = self.event_repo.create(event)
        self.publish_domain_events(event)

        return self._event_to_dto(event)

    def update_event(self, command: UpdateContactEventCommand) -> ContactEventDTO:
        event = self.event_repo.get_by_id(command.event_id, command.owner_id)
        if not event:
            raise ContactEventNotFoundError("Contact event not found")

        updates = {}
        for field in ["title", "description", "event_type", "start", "end",
                      "timezone", "all_day", "location", "source", "last_confirmed"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        event.update(**updates)
        self.event_repo.update(event)

        return self._event_to_dto(event)

    def delete_event(self, command: DeleteContactEventCommand) -> None:
        event = self.event_repo.get_by_id(command.event_id, command.owner_id)
        if not event:
            raise ContactEventNotFoundError("Contact event not found")

        self.event_repo.delete(event)

    def confirm_event(self, command: ConfirmContactEventCommand) -> ContactEventDTO:
        event = self.event_repo.get_by_id(command.event_id, command.owner_id)
        if not event:
            raise ContactEventNotFoundError("Contact event not found")

        event.confirm()
        self.event_repo.update(event)

        return self._event_to_dto(event)

    def get_events(self, query: GetContactEventsQuery) -> ContactEventListResponse:
        qs = self.event_repo.for_owner(query.owner_id)

        if query.contact_id:
            qs = qs.filter(contact_id=query.contact_id)

        if query.start_date:
            qs = qs.filter(start__gte=query.start_date)

        if query.end_date:
            qs = qs.filter(end__lte=query.end_date)

        if query.event_type:
            qs = qs.filter(event_type=query.event_type.value)

        if not query.include_past:
            qs = qs.filter(end__gte=datetime.now())

        qs = qs.order_by("start")
        items, total = self.event_repo.paginate(qs, PaginationParams(page=1, page_size=100))

        return ContactEventListResponse(
            items=[self._event_to_dto(e) for e in items],
            total=total,
            page=1,
            page_size=total,
            total_pages=1,
        )

    def _event_to_dto(self, event) -> ContactEventDTO:
        owner_id = getattr(event, 'owner_id', None)
        if owner_id is None and hasattr(event, 'owner'):
            owner_id = event.owner.id if event.owner else None

        return ContactEventDTO(
            id=event.id,
            owner_id=owner_id,
            contact_id=event.contact_id,
            title=event.title,
            description=event.description,
            event_type=event.event_type,
            start=event.start,
            end=event.end,
            timezone=event.timezone,
            all_day=event.all_day,
            location=event.location,
            source=event.source,
            last_confirmed=event.last_confirmed,
            created_at=event.created_at,
            updated_at=event.updated_at,
        )


class InteractionService(ApplicationService):
    """Interaction history service."""

    def __init__(self):
        super().__init__()
        self.interaction_repo = InteractionRepository()
        self.contact_repo = ContactRepository()

    def create_interaction(self, command: CreateInteractionCommand) -> InteractionDTO:
        contact = self.contact_repo.get_by_id(command.contact_id, command.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        interaction = Interaction(
            owner_id=command.owner_id,
            contact_id=command.contact_id,
            interaction_type=command.interaction_type,
            title=command.title,
            description=command.description,
            occurred_at=command.occurred_at,
            follow_up_date=command.follow_up_date,
            follow_up_notes=command.follow_up_notes,
        )

        interaction = self.interaction_repo.create(interaction)
        self.publish_domain_events(interaction)

        return self._interaction_to_dto(interaction)

    def update_interaction(self, command: UpdateInteractionCommand) -> InteractionDTO:
        interaction = self.interaction_repo.get_by_id(command.interaction_id, command.owner_id)
        if not interaction:
            raise InteractionNotFoundError("Interaction not found")

        updates = {}
        for field in ["interaction_type", "title", "description", "occurred_at",
                      "follow_up_date", "follow_up_notes"]:
            value = getattr(command, field)
            if value is not None:
                updates[field] = value

        interaction.update(**updates)
        self.interaction_repo.update(interaction)

        return self._interaction_to_dto(interaction)

    def delete_interaction(self, command: DeleteInteractionCommand) -> None:
        interaction = self.interaction_repo.get_by_id(command.interaction_id, command.owner_id)
        if not interaction:
            raise InteractionNotFoundError("Interaction not found")

        self.interaction_repo.delete(interaction)

    def list_interactions(self, query: GetInteractionsQuery) -> InteractionListResponse:
        qs = self.interaction_repo.for_owner(query.owner_id)

        if query.contact_id:
            qs = qs.filter(contact_id=query.contact_id)

        if query.interaction_type:
            qs = qs.filter(interaction_type=query.interaction_type.value)

        if query.start_date:
            qs = qs.filter(occurred_at__date__gte=query.start_date)

        if query.end_date:
            qs = qs.filter(occurred_at__date__lte=query.end_date)

        if query.follow_up_due:
            qs = qs.filter(
                follow_up_date__isnull=False,
                follow_up_date__lte=date.today()
            )

        qs = qs.order_by(*query.ordering)
        items, total = self.interaction_repo.paginate(qs, query.params)

        return InteractionListResponse(
            items=[self._interaction_to_dto(i) for i in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=(total + query.params.page_size - 1) // query.params.page_size,
        )

    def _interaction_to_dto(self, interaction) -> InteractionDTO:
        owner_id = getattr(interaction, 'owner_id', None)
        if owner_id is None and hasattr(interaction, 'owner'):
            owner_id = interaction.owner.id if interaction.owner else None

        return InteractionDTO(
            id=interaction.id,
            owner_id=owner_id,
            contact_id=interaction.contact_id,
            interaction_type=interaction.interaction_type,
            title=interaction.title,
            description=interaction.description,
            occurred_at=interaction.occurred_at,
            follow_up_date=interaction.follow_up_date,
            follow_up_notes=interaction.follow_up_notes,
            follow_up_due=interaction.is_follow_up_due,
            created_at=interaction.created_at,
            updated_at=interaction.updated_at,
        )


class ContactSummaryService(ApplicationService):
    """Contact summary service."""

    def __init__(self):
        super().__init__()
        self.contact_repo = ContactRepository()
        self.group_repo = ContactGroupRepository()
        self.event_repo = ContactEventRepository()
        self.availability_repo = AvailabilityRuleRepository()
        self.interaction_repo = InteractionRepository()

    def get_contact_summary(self, query: GetContactSummaryQuery) -> ContactSummaryDTO:
        contact = self.contact_repo.get_by_id(query.contact_id, query.owner_id)
        if not contact:
            raise ContactNotFoundError("Contact not found")

        # Get groups
        groups = self.group_repo.get_for_contact(query.owner_id, query.contact_id)

        # Get upcoming events
        upcoming_events = self.event_repo.get_upcoming_for_contact(query.owner_id, query.contact_id)

        # Get availability rules
        availability_rules = self.availability_repo.get_for_contact(query.contact_id)

        # Get recent interactions
        recent_interactions = self.interaction_repo.get_recent_for_contact(
            query.owner_id, query.contact_id, limit=10
        )

        return ContactSummaryDTO(
            contact=self._contact_to_dto(contact),
            groups=[self._group_to_dto(g) for g in groups],
            upcoming_events=[self._event_to_dto(e) for e in upcoming_events],
            availability_rules=[self._rule_to_dto(r) for r in availability_rules],
            recent_interactions=[self._interaction_to_dto(i) for i in recent_interactions],
            total_interactions=self.interaction_repo.count_for_contact(query.owner_id, query.contact_id),
        )

    def _contact_to_dto(self, contact) -> ContactDTO:
        owner_id = getattr(contact, 'owner_id', None)
        if owner_id is None and hasattr(contact, 'owner'):
            owner_id = contact.owner.id if contact.owner else None

        return ContactDTO(
            id=contact.id,
            owner_id=owner_id,
            first_name=contact.first_name,
            last_name=contact.last_name,
            display_name=contact.display_name,
            email=contact.email,
            phone=contact.phone,
            address=contact.address,
            birthday=contact.birthday,
            timezone=contact.timezone,
            relationship_type=contact.relationship_type,
            description=contact.description,
            notes=contact.notes,
            is_favorite=contact.is_favorite,
            is_archived=contact.is_archived,
            group_ids=contact.group_ids,
            archived_at=contact.archived_at,
            created_at=contact.created_at,
            updated_at=contact.updated_at,
        )

    def _group_to_dto(self, group) -> ContactGroupDTO:
        owner_id = getattr(group, 'owner_id', None)
        if owner_id is None and hasattr(group, 'owner'):
            owner_id = group.owner.id if group.owner else None

        return ContactGroupDTO(
            id=group.id,
            owner_id=owner_id,
            name=group.name,
            description=group.description,
            color=group.color,
            contact_count=len(group.contact_ids),
            created_at=group.created_at,
            updated_at=group.updated_at,
        )

    def _rule_to_dto(self, rule) -> AvailabilityRuleDTO:
        owner_id = getattr(rule, 'owner_id', None)
        if owner_id is None and hasattr(rule, 'owner'):
            owner_id = rule.owner.id if rule.owner else None

        return AvailabilityRuleDTO(
            id=rule.id,
            owner_id=owner_id,
            contact_id=rule.contact_id,
            weekday=rule.weekday,
            start_time=rule.start_time,
            end_time=rule.end_time,
            availability_type=rule.availability_type,
            valid_from=rule.valid_from,
            valid_until=rule.valid_until,
            source=rule.source,
            created_at=rule.created_at,
            updated_at=rule.updated_at,
        )

    def _event_to_dto(self, event) -> ContactEventDTO:
        owner_id = getattr(event, 'owner_id', None)
        if owner_id is None and hasattr(event, 'owner'):
            owner_id = event.owner.id if event.owner else None

        return ContactEventDTO(
            id=event.id,
            owner_id=owner_id,
            contact_id=event.contact_id,
            title=event.title,
            description=event.description,
            event_type=event.event_type,
            start=event.start,
            end=event.end,
            timezone=event.timezone,
            all_day=event.all_day,
            location=event.location,
            source=event.source,
            last_confirmed=event.last_confirmed,
            created_at=event.created_at,
            updated_at=event.updated_at,
        )

    def _interaction_to_dto(self, interaction) -> InteractionDTO:
        owner_id = getattr(interaction, 'owner_id', None)
        if owner_id is None and hasattr(interaction, 'owner'):
            owner_id = interaction.owner.id if interaction.owner else None

        return InteractionDTO(
            id=interaction.id,
            owner_id=owner_id,
            contact_id=interaction.contact_id,
            interaction_type=interaction.interaction_type,
            title=interaction.title,
            description=interaction.description,
            occurred_at=interaction.occurred_at,
            follow_up_date=interaction.follow_up_date,
            follow_up_notes=interaction.follow_up_notes,
            follow_up_due=interaction.is_follow_up_due,
            created_at=interaction.created_at,
            updated_at=interaction.updated_at,
        )