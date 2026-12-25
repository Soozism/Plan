"""People application commands."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, date, time
from typing import Optional, List
import uuid
from shared.application.commands import Command
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)
from modules.people.domain.value_objects import TimeRange, WeekdaySchedule


@dataclass
class CreateContactCommand(Command):
    owner_id: uuid.UUID
    first_name: str
    last_name: str = ""
    email: str = ""
    phone: str = ""
    address: str = ""
    birthday: Optional[date] = None
    timezone: str = "UTC"
    relationship_type: RelationshipType = RelationshipType.OTHER
    description: str = ""
    notes: str = ""
    is_favorite: bool = False
    tag_ids: List[uuid.UUID] = field(default_factory=list)
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None


@dataclass
class UpdateContactCommand(Command):
    contact_id: uuid.UUID
    owner_id: uuid.UUID
    first_name: Optional[str] = None
    last_name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    address: Optional[str] = None
    birthday: Optional[date] = None
    timezone: Optional[str] = None
    relationship_type: Optional[RelationshipType] = None
    description: Optional[str] = None
    notes: Optional[str] = None
    is_favorite: Optional[bool] = None
    # None = leave unchanged; [] / explicit category_id=None with
    # "category_id" in fields_set clears the value.
    tag_ids: Optional[List[uuid.UUID]] = None
    category_id: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    fields_set: frozenset = frozenset()


@dataclass
class ArchiveContactCommand(Command):
    contact_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class UnarchiveContactCommand(Command):
    contact_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateContactGroupCommand(Command):
    owner_id: uuid.UUID
    name: str
    description: str = ""
    color: str = "#6366f1"


@dataclass
class UpdateContactGroupCommand(Command):
    group_id: uuid.UUID
    owner_id: uuid.UUID
    name: Optional[str] = None
    description: Optional[str] = None
    color: Optional[str] = None


@dataclass
class AddContactToGroupCommand(Command):
    group_id: uuid.UUID
    contact_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class RemoveContactFromGroupCommand(Command):
    group_id: uuid.UUID
    contact_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class DeleteContactGroupCommand(Command):
    group_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateAvailabilityRuleCommand(Command):
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    weekday: int  # 0=Monday, 6=Sunday
    start_time: time
    end_time: time
    availability_type: AvailabilityType = AvailabilityType.FREE
    valid_from: Optional[date] = None
    valid_until: Optional[date] = None
    source: ContactEventSource = ContactEventSource.ASSUMED


@dataclass
class UpdateAvailabilityRuleCommand(Command):
    rule_id: uuid.UUID
    owner_id: uuid.UUID
    weekday: Optional[int] = None
    start_time: Optional[time] = None
    end_time: Optional[time] = None
    availability_type: Optional[AvailabilityType] = None
    valid_from: Optional[date] = None
    valid_until: Optional[date] = None
    source: Optional[ContactEventSource] = None


@dataclass
class DeleteAvailabilityRuleCommand(Command):
    rule_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateContactEventCommand(Command):
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    start: datetime
    end: datetime
    title: str = ""
    description: str = ""
    event_type: ContactEventType = ContactEventType.OTHER
    timezone: str = "UTC"
    all_day: bool = False
    location: str = ""
    source: ContactEventSource = ContactEventSource.ASSUMED


@dataclass
class UpdateContactEventCommand(Command):
    event_id: uuid.UUID
    owner_id: uuid.UUID
    title: Optional[str] = None
    description: Optional[str] = None
    event_type: Optional[ContactEventType] = None
    start: Optional[datetime] = None
    end: Optional[datetime] = None
    timezone: Optional[str] = None
    all_day: Optional[bool] = None
    location: Optional[str] = None
    source: Optional[ContactEventSource] = None
    last_confirmed: Optional[datetime] = None


@dataclass
class DeleteContactEventCommand(Command):
    event_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ConfirmContactEventCommand(Command):
    event_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class CreateInteractionCommand(Command):
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    interaction_type: InteractionType = InteractionType.NOTE
    title: str = ""
    description: str = ""
    occurred_at: Optional[datetime] = None
    follow_up_date: Optional[date] = None
    follow_up_notes: str = ""


@dataclass
class UpdateInteractionCommand(Command):
    interaction_id: uuid.UUID
    owner_id: uuid.UUID
    interaction_type: Optional[InteractionType] = None
    title: Optional[str] = None
    description: Optional[str] = None
    occurred_at: Optional[datetime] = None
    follow_up_date: Optional[date] = None
    follow_up_notes: Optional[str] = None


@dataclass
class DeleteInteractionCommand(Command):
    interaction_id: uuid.UUID
    owner_id: uuid.UUID