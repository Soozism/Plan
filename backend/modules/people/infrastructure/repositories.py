"""People infrastructure repositories."""
from __future__ import annotations
from datetime import datetime, date
from typing import Optional, List
import uuid
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import models
from django.utils import timezone
from shared.database.repositories import BaseRepository
from modules.people.infrastructure.models import Contact, ContactGroup, ContactGroupMember, AvailabilityRule, ContactEvent, Interaction


class ContactRepository(BaseRepository):
    """Contact repository."""

    model = Contact

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.prefetch_related("tags", "category")

    def get_for_user(self, owner_id: uuid.UUID) -> List[Contact]:
        return list(self.for_owner(owner_id).filter(archived_at__isnull=True))

    def get_favorites(self, owner_id: uuid.UUID) -> List[Contact]:
        return list(self.for_owner(owner_id).filter(is_favorite=True, archived_at__isnull=True))

    def get_birthdays_this_month(self, owner_id: uuid.UUID) -> List[Contact]:
        today = date.today()
        return list(self.for_owner(owner_id).filter(
            birthday__month=today.month,
            archived_at__isnull=True
        ))


class ContactGroupRepository(BaseRepository):
    """Contact group repository."""

    model = ContactGroup

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.prefetch_related("members__contact")

    def get_by_id(self, group_id: uuid.UUID, owner_id: uuid.UUID, include_deleted: bool = False) -> Optional[ContactGroup]:
        qs = self.get_queryset(include_deleted)
        qs = qs.filter(owner_id=owner_id, id=group_id)
        try:
            return qs.first()
        except (DjangoValidationError, ValueError):
            return None

    def get_for_contact(self, owner_id: uuid.UUID, contact_id: uuid.UUID) -> List[ContactGroup]:
        return list(
            self.for_owner(owner_id)
            .filter(members__contact_id=contact_id, members__is_deleted=False)
            .distinct()
        )

    def get_member_count(self, group_id: uuid.UUID) -> int:
        return ContactGroupMember.objects.filter(
            group_id=group_id, is_deleted=False, contact__is_deleted=False
        ).count()


class AvailabilityRuleRepository(BaseRepository):
    """Availability rule repository."""

    model = AvailabilityRule

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("contact")

    def create(self, entity=None, **kwargs) -> AvailabilityRule:
        """Create availability rule from domain entity or kwargs."""
        if entity is not None and not kwargs:
            # Domain entity carries a TimeRange; the model has
            # start_time/end_time columns. Copy every field explicitly:
            # delegating with partial kwargs silently dropped
            # availability_type / valid_from / valid_until / source.
            if getattr(entity, 'time_range', None):
                kwargs['start_time'] = entity.time_range.start.to_time()
                kwargs['end_time'] = entity.time_range.end.to_time()
            for field in ('weekday', 'contact_id', 'owner_id',
                          'valid_from', 'valid_until'):
                if hasattr(entity, field):
                    kwargs[field] = getattr(entity, field)
            for field in ('availability_type', 'source'):
                value = getattr(entity, field, None)
                if value is not None:
                    kwargs[field] = getattr(value, 'value', value)
            return self.model.objects.create(**kwargs)
        return super().create(entity, **kwargs)

    def get_for_contact(self, contact_id: uuid.UUID, owner_id: uuid.UUID = None) -> List[AvailabilityRule]:
        qs = self.model.objects.filter(contact_id=contact_id, is_deleted=False)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        return list(qs.order_by("weekday", "start_time"))

    def get_by_id(self, rule_id: uuid.UUID, owner_id: uuid.UUID = None) -> Optional[AvailabilityRule]:
        qs = self.model.objects.filter(id=rule_id, is_deleted=False)
        if owner_id:
            qs = qs.filter(owner_id=owner_id)
        try:
            return qs.first()
        except (DjangoValidationError, ValueError):
            return None


class ContactEventRepository(BaseRepository):
    """Contact event repository."""

    model = ContactEvent

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("contact")

    def get_upcoming_for_contact(self, owner_id: uuid.UUID, contact_id: uuid.UUID) -> List[ContactEvent]:
        now = timezone.now()
        return list(self.for_owner(owner_id).filter(
            contact_id=contact_id,
            end__gte=now
        ).order_by("start"))

    def get_past_for_contact(self, owner_id: uuid.UUID, contact_id: uuid.UUID) -> List[ContactEvent]:
        now = timezone.now()
        return list(self.for_owner(owner_id).filter(
            contact_id=contact_id,
            end__lt=now
        ).order_by("-start"))

    def get_for_date_range(self, owner_id: uuid.UUID, contact_id: uuid.UUID,
                           start: datetime, end: datetime) -> List[ContactEvent]:
        return list(self.for_owner(owner_id).filter(
            contact_id=contact_id,
            start__gte=start,
            end__lte=end
        ).order_by("start"))


class InteractionRepository(BaseRepository):
    """Interaction repository."""

    model = Interaction

    def for_owner(self, owner, include_deleted: bool = False):
        qs = super().for_owner(owner, include_deleted)
        return qs.select_related("contact")

    def get_recent_for_contact(self, owner_id: uuid.UUID, contact_id: uuid.UUID, limit: int = 10) -> List[Interaction]:
        return list(self.for_owner(owner_id).filter(
            contact_id=contact_id
        ).order_by("-occurred_at")[:limit])

    def count_for_contact(self, owner_id: uuid.UUID, contact_id: uuid.UUID) -> int:
        return self.for_owner(owner_id).filter(contact_id=contact_id).count()