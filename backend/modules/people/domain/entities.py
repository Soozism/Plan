"""People domain entities."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, date
from typing import Optional, List
import uuid
from shared.domain.entities import AggregateRoot, Entity, ValueObject, DomainEvent
from modules.people.domain.enums import (
    RelationshipType,
    AvailabilityType,
    ContactEventType,
    InteractionType,
    ContactEventSource,
)
from modules.people.domain.value_objects import TimeRange, WeekdaySchedule


@dataclass
class ContactCreated(DomainEvent):
    contact_id: uuid.UUID
    name: str
    owner_id: uuid.UUID


@dataclass
class ContactUpdated(DomainEvent):
    contact_id: uuid.UUID
    changes: dict


@dataclass
class ContactArchived(DomainEvent):
    contact_id: uuid.UUID
    archived_at: datetime


@dataclass
class ContactEventCreated(DomainEvent):
    event_id: uuid.UUID
    contact_id: uuid.UUID
    title: str
    event_type: ContactEventType


@dataclass
class AvailabilityRuleCreated(DomainEvent):
    rule_id: uuid.UUID
    contact_id: uuid.UUID
    weekday: int


@dataclass
class InteractionRecorded(DomainEvent):
    interaction_id: uuid.UUID
    contact_id: uuid.UUID
    interaction_type: InteractionType


class Contact(AggregateRoot):
    """Contact aggregate root - external individuals managed by the owner."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        first_name: str = "",
        last_name: str = "",
        display_name: str = "",
        email: str = "",
        phone: str = "",
        address: str = "",
        birthday: Optional[date] = None,
        timezone: str = "UTC",
        relationship_type: RelationshipType = RelationshipType.OTHER,
        description: str = "",
        notes: str = "",
        is_favorite: bool = False,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.first_name = first_name
        self.last_name = last_name
        self.display_name = display_name or f"{first_name} {last_name}".strip()
        self.email = email
        self.phone = phone
        self.address = address
        self.birthday = birthday
        self.timezone = timezone
        self.relationship_type = relationship_type
        self.description = description
        self.notes = notes
        self.is_favorite = is_favorite
        self.archived_at: Optional[datetime] = None
        self.group_ids: List[uuid.UUID] = []

    def update(self, **kwargs) -> None:
        allowed_fields = {
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite",
        }
        changes = {}
        for key, value in kwargs.items():
            if key in allowed_fields and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)

        if "first_name" in changes or "last_name" in changes:
            self.display_name = f"{self.first_name} {self.last_name}".strip()

        if changes:
            self.increment_version()
            self.add_domain_event(ContactUpdated(
                contact_id=self.id,
                changes=changes,
            ))

    def archive(self) -> None:
        if self.archived_at:
            return
        self.archived_at = datetime.now()
        self.increment_version()
        self.add_domain_event(ContactArchived(
            contact_id=self.id,
            archived_at=self.archived_at,
        ))

    def unarchive(self) -> None:
        if not self.archived_at:
            return
        self.archived_at = None
        self.increment_version()

    def add_to_group(self, group_id: uuid.UUID) -> None:
        if group_id not in self.group_ids:
            self.group_ids.append(group_id)
            self.increment_version()

    def remove_from_group(self, group_id: uuid.UUID) -> None:
        if group_id in self.group_ids:
            self.group_ids.remove(group_id)
            self.increment_version()

    @property
    def is_archived(self) -> bool:
        return self.archived_at is not None


class ContactGroup(AggregateRoot):
    """Contact group for organizing contacts."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        name: str = "",
        description: str = "",
        color: str = "#6366f1",
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.name = name
        self.description = description
        self.color = color
        self.contact_ids: List[uuid.UUID] = []

    def update(self, **kwargs) -> None:
        allowed_fields = {"name", "description", "color"}
        changes = {}
        for key, value in kwargs.items():
            if key in allowed_fields and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)

        if changes:
            self.increment_version()

    def add_contact(self, contact_id: uuid.UUID) -> None:
        if contact_id not in self.contact_ids:
            self.contact_ids.append(contact_id)
            self.increment_version()

    def remove_contact(self, contact_id: uuid.UUID) -> None:
        if contact_id in self.contact_ids:
            self.contact_ids.remove(contact_id)
            self.increment_version()


class AvailabilityRule(Entity):
    """Recurring availability rule for a contact."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        contact_id: uuid.UUID | None = None,
        weekday: int = 0,  # 0=Monday, 6=Sunday
        time_range: Optional[TimeRange] = None,
        availability_type: AvailabilityType = AvailabilityType.FREE,
        valid_from: Optional[date] = None,
        valid_until: Optional[date] = None,
        source: ContactEventSource = ContactEventSource.ASSUMED,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.contact_id = contact_id
        self.weekday = weekday
        self.time_range = time_range or TimeRange(
            start=TimeOfDay(hour=9),
            end=TimeOfDay(hour=17)
        )
        self.availability_type = availability_type
        self.valid_from = valid_from
        self.valid_until = valid_until
        self.source = source

    def is_valid_on(self, check_date: date) -> bool:
        if self.valid_from and check_date < self.valid_from:
            return False
        if self.valid_until and check_date > self.valid_until:
            return False
        return check_date.weekday() == self.weekday

    def get_availability_for(self, check_date: date) -> Optional[TimeRange]:
        if self.is_valid_on(check_date):
            return self.time_range
        return None


class ContactEvent(AggregateRoot):
    """Contact event - meetings, appointments, work schedules, etc."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        contact_id: uuid.UUID | None = None,
        title: str = "",
        description: str = "",
        event_type: ContactEventType = ContactEventType.OTHER,
        start: Optional[datetime] = None,
        end: Optional[datetime] = None,
        timezone: str = "UTC",
        all_day: bool = False,
        location: str = "",
        source: ContactEventSource = ContactEventSource.ASSUMED,
        last_confirmed: Optional[datetime] = None,
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.contact_id = contact_id
        self.title = title
        self.description = description
        self.event_type = event_type
        self.start = start or datetime.now()
        self.end = end or (self.start + timedelta(hours=1))
        self.timezone = timezone
        self.all_day = all_day
        self.location = location
        self.source = source
        self.last_confirmed = last_confirmed

    def update(self, **kwargs) -> None:
        allowed_fields = {
            "title", "description", "event_type", "start", "end",
            "timezone", "all_day", "location", "source", "last_confirmed",
        }
        changes = {}
        for key, value in kwargs.items():
            if key in allowed_fields and getattr(self, key) != value:
                changes[key] = {"old": getattr(self, key), "new": value}
                setattr(self, key, value)

        if changes:
            self.increment_version()

    def confirm(self) -> None:
        self.source = ContactEventSource.CONFIRMED
        self.last_confirmed = datetime.now()
        self.increment_version()

    def mark_estimated(self) -> None:
        self.source = ContactEventSource.ESTIMATED
        self.increment_version()

    @property
    def duration(self) -> timedelta:
        return self.end - self.start

    def overlaps(self, other: "ContactEvent") -> bool:
        return self.start < other.end and other.start < self.end


class Interaction(Entity):
    """Interaction history with a contact."""

    def __init__(
        self,
        id: uuid.UUID | None = None,
        owner_id: uuid.UUID | None = None,
        contact_id: uuid.UUID | None = None,
        interaction_type: InteractionType = InteractionType.NOTE,
        title: str = "",
        description: str = "",
        occurred_at: Optional[datetime] = None,
        follow_up_date: Optional[date] = None,
        follow_up_notes: str = "",
    ):
        super().__init__(id)
        self.owner_id = owner_id
        self.contact_id = contact_id
        self.interaction_type = interaction_type
        self.title = title
        self.description = description
        self.occurred_at = occurred_at or datetime.now()
        self.follow_up_date = follow_up_date
        self.follow_up_notes = follow_up_notes

    def update(self, **kwargs) -> None:
        allowed_fields = {
            "interaction_type", "title", "description", "occurred_at",
            "follow_up_date", "follow_up_notes",
        }
        for key, value in kwargs.items():
            if key in allowed_fields:
                setattr(self, key, value)
        self.increment_version()

    def is_follow_up_due(self) -> bool:
        if not self.follow_up_date:
            return False
        return date.today() >= self.follow_up_date


# Import timedelta for ContactEvent
from datetime import timedelta