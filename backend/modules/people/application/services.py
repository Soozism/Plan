"""People application services."""
from __future__ import annotations
from datetime import datetime, date, time, timedelta
from typing import Optional, List
import uuid
from django.db import models
from django.utils import timezone as dj_timezone
from shared.application.services import ApplicationService
from modules.core.infrastructure.models import Area, Category as CoreCategory, Tag as CoreTag
from shared.domain.exceptions import ConflictError, NotFoundError, ValidationError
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


def _tag_ids_of(contact) -> list:
    """Tag ids from a model instance (M2M) or anything carrying tag_ids."""
    tag_ids = getattr(contact, "tag_ids", None)
    if tag_ids is not None:
        return list(tag_ids)
    tags = getattr(contact, "tags", None)
    if tags is None:
        return []
    if hasattr(tags, "all"):
        return [tag.id for tag in tags.all()]
    return [getattr(tag, "id", tag) for tag in tags]


def _category_id_of(contact):
    category_id = getattr(contact, "category_id", None)
    if category_id is not None:
        return category_id
    category = getattr(contact, "category", None)
    return getattr(category, "id", category)


def _validate_tag_category(owner_id, tag_ids, category_id, area_id=None):
    """Tags/category/area must belong to the owner (canonical core rows)."""
    if tag_ids:
        found = CoreTag.objects.filter(
            owner_id=owner_id, id__in=list(tag_ids), is_deleted=False
        ).count()
        if found != len(set(tag_ids)):
            raise NotFoundError("Tag not found")
    if category_id is not None:
        if not CoreCategory.objects.filter(
            owner_id=owner_id, id=category_id, is_deleted=False
        ).exists():
            raise NotFoundError("Category not found")
    if area_id is not None:
        if not Area.objects.filter(
            owner_id=owner_id, id=area_id, is_deleted=False
        ).exists():
            raise NotFoundError("Area not found")


def _contact_rollup(contact):
    try:
        from django.contrib.auth import get_user_model
        from modules.relations.application.rollups import contact_rollup
        owner = get_user_model().objects.get(id=contact.owner_id)
        return contact_rollup(owner, contact)
    except Exception:
        return {}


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

        _validate_tag_category(command.owner_id, command.tag_ids,
                               command.category_id, command.area_id)
        contact = self.contact_repo.create(contact)
        if command.area_id is not None:
            contact.area_id = command.area_id
            contact.save(update_fields=["area", "updated_at"])
        if command.tag_ids:
            contact.tags.set(command.tag_ids)
        if command.category_id is not None:
            contact.category_id = command.category_id
            contact.save(update_fields=["category", "updated_at"])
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
            if value is not None or field in command.fields_set:
                updates[field] = getattr(value, "value", value)

        _validate_tag_category(
            command.owner_id,
            command.tag_ids,
            command.category_id if "category_id" in command.fields_set else None,
            command.area_id if "area_id" in command.fields_set else None,
        )
        contact.update(**updates)
        if command.tag_ids is not None:
            contact.tags.set(command.tag_ids)
        if "category_id" in command.fields_set:
            contact.category_id = command.category_id
            contact.save(update_fields=["category", "updated_at"])
        if "area_id" in command.fields_set:
            contact.area_id = command.area_id
            contact.save(update_fields=["area", "updated_at"])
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
            qs = qs.filter(
                relationship_type=getattr(
                    query.relationship_type, "value", query.relationship_type
                )
            )

        if query.is_favorite is not None:
            qs = qs.filter(is_favorite=query.is_favorite)

        if query.is_archived is not None:
            if query.is_archived:
                qs = qs.exclude(archived_at__isnull=True)
            else:
                qs = qs.filter(archived_at__isnull=True)

        if getattr(query, "area_id", None):
            qs = qs.filter(area_id=query.area_id)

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
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def create_group(self, command: CreateContactGroupCommand) -> ContactGroupDTO:
        # Duplicate active name is a conflict, not a unique-constraint 500;
        # re-creating a deleted group restores it (members included).
        existing = self.group_repo.model.objects.filter(
            owner_id=command.owner_id, name=command.name
        ).first()
        if existing is not None:
            if not existing.is_deleted:
                raise ConflictError("A contact group with this name already exists")
            existing.description = command.description
            existing.color = command.color
            existing.is_deleted = False
            existing.deleted_at = None
            existing.save()
            return self._group_to_dto(existing)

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

        if command.name is not None and command.name != group.name:
            clash = self.group_repo.model.objects.filter(
                owner_id=command.owner_id, name=command.name
            ).exclude(pk=group.pk).exists()
            if clash:
                raise ConflictError("A contact group with this name already exists")

        # The repository returns model instances, which have no domain
        # ``update()`` method; set fields directly.
        for field in ["name", "description", "color"]:
            value = getattr(command, field)
            if value is not None:
                setattr(group, field, value)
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
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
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
            tag_ids=_tag_ids_of(contact),
            category_id=_category_id_of(contact),
            category=_category_id_of(contact),
            area_id=getattr(contact, "area_id", None),
            area_name=(contact.area.name
                       if getattr(contact, "area_id", None) else None),
            area_color=(contact.area.color
                        if getattr(contact, "area_id", None) else None),
            rollup=_contact_rollup(contact),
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
        if command.end_time <= command.start_time:
            raise ValidationError("end_time must be after start_time")
        if (
            command.valid_from and command.valid_until
            and command.valid_until < command.valid_from
        ):
            raise ValidationError("valid_until must not be before valid_from")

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

        # Model instance: set columns directly (no time_range /
        # increment_version domain methods), allowing start or end to be
        # patched independently.
        if command.weekday is not None:
            rule.weekday = command.weekday
        if command.start_time is not None:
            rule.start_time = command.start_time
        if command.end_time is not None:
            rule.end_time = command.end_time
        if command.availability_type is not None:
            rule.availability_type = getattr(
                command.availability_type, "value", command.availability_type
            )
        if command.valid_from is not None:
            rule.valid_from = command.valid_from
        if command.valid_until is not None:
            rule.valid_until = command.valid_until
        if command.source is not None:
            rule.source = getattr(command.source, "value", command.source)

        if rule.end_time <= rule.start_time:
            raise ValidationError("end_time must be after start_time")
        if rule.valid_from and rule.valid_until and rule.valid_until < rule.valid_from:
            raise ValidationError("valid_until must not be before valid_from")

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
            query.params,
            filters=filters,
            ordering=["weekday", "start_time"],
        )

        return AvailabilityRuleListResponse(
            items=[self._rule_to_dto(r) for r in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
        )

    def find_mutual_availability(self, query: FindMutualAvailabilityQuery) -> List[MutualAvailabilityDTO]:
        """Find time slots where every listed contact is free.

        Only contacts have availability rules; the owner has no rule set,
        so the intersection is over the contacts (the old code indexed a
        list by UUID and always 500'd).
        """
        if query.duration_minutes <= 0:
            raise ValidationError("duration must be positive")
        start_date = query.start_date
        end_date = query.end_date
        if isinstance(start_date, datetime):
            start_date = start_date.date()
        if isinstance(end_date, datetime):
            end_date = end_date.date()
        if end_date < start_date:
            raise ValidationError("end_date must not be before start_date")
        if (end_date - start_date).days > 366:
            raise ValidationError("date range must not exceed 366 days")

        # Owner isolation: every contact must belong to the owner.
        for contact_id in query.contact_ids:
            contact = self.contact_repo.get_by_id(contact_id, query.owner_id)
            if not contact:
                raise ContactNotFoundError("Contact not found")

        rules_by_contact = {
            contact_id: self.availability_repo.get_for_contact(
                contact_id, query.owner_id
            )
            for contact_id in query.contact_ids
        }

        results = []
        current_date = start_date
        while current_date <= end_date:
            weekday = current_date.weekday()  # 0=Monday
            # Intersect free ranges across contacts for this weekday.
            common = None  # list of (start_min, end_min)
            for contact_id in query.contact_ids:
                free = [
                    (rule.start_time.hour * 60 + rule.start_time.minute,
                     rule.end_time.hour * 60 + rule.end_time.minute)
                    for rule in rules_by_contact[contact_id]
                    if rule.weekday == weekday
                    and getattr(rule.availability_type, "value", rule.availability_type)
                    == AvailabilityType.FREE.value
                    and rule.is_valid_on(current_date)
                ]
                if common is None:
                    common = free
                else:
                    common = [
                        (max(s1, s2), min(e1, e2))
                        for s1, e1 in common
                        for s2, e2 in free
                        if max(s1, s2) < min(e1, e2)
                    ]
                if not common:
                    break

            for slot_start, slot_end in common or []:
                current_min = slot_start
                while current_min + query.duration_minutes <= slot_end:
                    start_time = datetime.combine(
                        current_date,
                        time(hour=current_min // 60, minute=current_min % 60),
                    )
                    results.append(MutualAvailabilityDTO(
                        start=dj_timezone.make_aware(
                            start_time, dj_timezone.get_current_timezone()
                        ),
                        end=dj_timezone.make_aware(
                            start_time + timedelta(minutes=query.duration_minutes),
                            dj_timezone.get_current_timezone(),
                        ),
                        duration_minutes=query.duration_minutes,
                        contact_availabilities={
                            str(cid): "free" for cid in query.contact_ids
                        },
                    ))
                    current_min += query.duration_minutes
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

        for field in ["title", "description", "event_type", "start", "end",
                      "timezone", "all_day", "location", "source", "last_confirmed"]:
            value = getattr(command, field)
            if value is not None:
                setattr(event, field, getattr(value, "value", value))

        if event.end <= event.start:
            raise ValidationError("end must be after start")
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
            qs = qs.filter(
                event_type=getattr(query.event_type, "value", query.event_type)
            )

        if not query.include_past:
            qs = qs.filter(end__gte=dj_timezone.now())

        qs = qs.order_by(*query.ordering)
        items, total = self.event_repo.paginate(qs, query.params)

        return ContactEventListResponse(
            items=[self._event_to_dto(e) for e in items],
            total=total,
            page=query.params.page,
            page_size=query.params.page_size,
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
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
            occurred_at=command.occurred_at or dj_timezone.now(),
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

        for field in ["interaction_type", "title", "description", "occurred_at",
                      "follow_up_date", "follow_up_notes"]:
            value = getattr(command, field)
            if value is not None:
                setattr(interaction, field, getattr(value, "value", value))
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
            qs = qs.filter(
                interaction_type=getattr(
                    query.interaction_type, "value", query.interaction_type
                )
            )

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
            total_pages=max(
                1, (total + query.params.page_size - 1) // query.params.page_size
            ),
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
        availability_rules = self.availability_repo.get_for_contact(
            query.contact_id, query.owner_id
        )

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
            tag_ids=_tag_ids_of(contact),
            category_id=_category_id_of(contact),
            category=_category_id_of(contact),
            area_id=getattr(contact, "area_id", None),
            area_name=(contact.area.name
                       if getattr(contact, "area_id", None) else None),
            area_color=(contact.area.color
                        if getattr(contact, "area_id", None) else None),
            rollup=_contact_rollup(contact),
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