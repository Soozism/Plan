"""People application queries."""
from __future__ import annotations
from dataclasses import dataclass, field
from datetime import datetime, date
from typing import Optional, List
import uuid
from shared.application.queries import Query
from shared.pagination import PaginationParams
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType, InteractionType
)


@dataclass
class GetContactQuery(Query):
    contact_id: uuid.UUID
    owner_id: uuid.UUID
    include_deleted: bool = False


@dataclass
class ListContactsQuery(Query):
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
    search: Optional[str] = None
    relationship_type: Optional[RelationshipType] = None
    is_favorite: Optional[bool] = None
    is_archived: Optional[bool] = None
    has_birthday_this_month: bool = False
    area_id: Optional[uuid.UUID] = None
    ordering: List[str] = field(default_factory=lambda: ["last_name", "first_name"])


@dataclass
class GetContactGroupQuery(Query):
    group_id: uuid.UUID
    owner_id: uuid.UUID


@dataclass
class ListContactGroupsQuery(Query):
    owner_id: uuid.UUID
    params: PaginationParams = field(default_factory=PaginationParams)
    search: Optional[str] = None
    ordering: List[str] = field(default_factory=lambda: ["name"])


@dataclass
class GetContactEventsQuery(Query):
    owner_id: uuid.UUID
    contact_id: Optional[uuid.UUID] = None
    start_date: Optional[datetime] = None
    end_date: Optional[datetime] = None
    event_type: Optional[ContactEventType] = None
    include_past: bool = True
    params: PaginationParams = field(default_factory=PaginationParams)
    ordering: List[str] = field(default_factory=lambda: ["start"])


@dataclass
class GetAvailabilityRulesQuery(Query):
    owner_id: uuid.UUID
    contact_id: Optional[uuid.UUID] = None
    weekday: Optional[int] = None
    params: PaginationParams = field(default_factory=PaginationParams)


@dataclass
class FindMutualAvailabilityQuery(Query):
    owner_id: uuid.UUID
    contact_ids: List[uuid.UUID]
    start_date: date
    end_date: date
    duration_minutes: int = 60
    timezone: str = "UTC"


@dataclass
class GetInteractionsQuery(Query):
    owner_id: uuid.UUID
    contact_id: Optional[uuid.UUID] = None
    params: PaginationParams = field(default_factory=PaginationParams)
    interaction_type: Optional[InteractionType] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    follow_up_due: bool = False
    ordering: List[str] = field(default_factory=lambda: ["-occurred_at"])


@dataclass
class GetContactSummaryQuery(Query):
    contact_id: uuid.UUID
    owner_id: uuid.UUID