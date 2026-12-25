"""People application DTOs."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, date, time
from typing import Optional, List
import uuid
from pydantic import BaseModel, Field
from shared.application.dto import BaseDTO, PaginatedResponse
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)


class ContactDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    first_name: str
    last_name: str
    display_name: str
    email: str = ""
    phone: str = ""
    address: str = ""
    birthday: Optional[date] = None
    timezone: str = "UTC"
    relationship_type: RelationshipType = RelationshipType.OTHER
    description: str = ""
    notes: str = ""
    is_favorite: bool = False
    is_archived: bool = False
    group_ids: List[uuid.UUID] = Field(default_factory=list)
    # Tag/category ids so list responses populate the frontend's
    # ``tag_ids`` / ``category_id`` (it also reads ``category``).
    tag_ids: List[uuid.UUID] = Field(default_factory=list)
    category_id: Optional[uuid.UUID] = None
    category: Optional[uuid.UUID] = None
    area_id: Optional[uuid.UUID] = None
    area_name: Optional[str] = None
    area_color: Optional[str] = None
    rollup: dict = Field(default_factory=dict)
    archived_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class ContactGroupDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    name: str
    description: str = ""
    color: str = "#6366f1"
    contact_count: int = 0
    created_at: datetime
    updated_at: datetime


class ContactGroupDetailDTO(ContactGroupDTO):
    contacts: List[ContactDTO] = Field(default_factory=list)


class AvailabilityRuleDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    weekday: int  # 0=Monday, 6=Sunday
    start_time: time
    end_time: time
    availability_type: AvailabilityType
    valid_from: Optional[date] = None
    valid_until: Optional[date] = None
    source: ContactEventSource = ContactEventSource.ASSUMED
    created_at: datetime
    updated_at: datetime


class ContactEventDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    title: str
    description: str = ""
    event_type: ContactEventType
    start: datetime
    end: datetime
    timezone: str = "UTC"
    all_day: bool = False
    location: str = ""
    source: ContactEventSource = ContactEventSource.ASSUMED
    last_confirmed: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class InteractionDTO(BaseDTO):
    id: uuid.UUID
    owner_id: uuid.UUID
    contact_id: uuid.UUID
    interaction_type: InteractionType
    title: str
    description: str = ""
    occurred_at: datetime
    follow_up_date: Optional[date] = None
    follow_up_notes: str = ""
    follow_up_due: bool = False
    created_at: datetime
    updated_at: datetime


class MutualAvailabilityDTO(BaseDTO):
    start: datetime
    end: datetime
    duration_minutes: int
    contact_availabilities: dict  # contact_id -> availability_type


class ContactListResponse(PaginatedResponse[ContactDTO]):
    pass


class ContactGroupListResponse(PaginatedResponse[ContactGroupDTO]):
    pass


class AvailabilityRuleListResponse(PaginatedResponse[AvailabilityRuleDTO]):
    pass


class ContactEventListResponse(PaginatedResponse[ContactEventDTO]):
    pass


class InteractionListResponse(PaginatedResponse[InteractionDTO]):
    pass


class ContactSummaryDTO(BaseDTO):
    contact: ContactDTO
    groups: List[ContactGroupDTO] = Field(default_factory=list)
    upcoming_events: List[ContactEventDTO] = Field(default_factory=list)
    availability_rules: List[AvailabilityRuleDTO] = Field(default_factory=list)
    recent_interactions: List[InteractionDTO] = Field(default_factory=list)
    total_interactions: int = 0