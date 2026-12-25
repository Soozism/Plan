"""People infrastructure models."""
import uuid
from datetime import date
from django.db import models
from django.conf import settings
from django.utils import timezone
from shared.database.models import BaseModel


class Contact(BaseModel):
    """Contact model - external individuals, not system users."""

    class RelationshipType(models.TextChoices):
        FAMILY = "family", "Family"
        FRIEND = "friend", "Friend"
        COLLEAGUE = "colleague", "Colleague"
        CLIENT = "client", "Client"
        VENDOR = "vendor", "Vendor"
        OTHER = "other", "Other"

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="contacts",
    )
    first_name = models.CharField(max_length=150)
    last_name = models.CharField(max_length=150)
    display_name = models.CharField(max_length=300, blank=True)
    email = models.EmailField(blank=True)
    phone = models.CharField(max_length=50, blank=True)
    address = models.TextField(blank=True)
    birthday = models.DateField(null=True, blank=True)
    # Phase 3 (48): dual-calendar birthday. ``birthday_calendar``
    # says which calendar(s) trigger a reminder; the Jalali month/day
    # may be known even when the Gregorian date is not (and vice
    # versa: derived from ``birthday`` when unset).
    birthday_calendar = models.CharField(
        max_length=20, default="both",
        choices=[("gregorian", "Gregorian"), ("jalali", "Jalali"),
                 ("both", "Both")])
    birthday_jalali_month = models.IntegerField(null=True, blank=True)
    birthday_jalali_day = models.IntegerField(null=True, blank=True)
    timezone = models.CharField(max_length=50, default="UTC")
    relationship_type = models.CharField(
        max_length=20,
        choices=RelationshipType.choices,
        default=RelationshipType.OTHER,
    )
    description = models.TextField(blank=True)
    notes = models.TextField(blank=True)
    is_favorite = models.BooleanField(default=False)
    # Phase 2 (46): contact cadence. last_touch/next_due are computed
    # on read from interactions/events; cadence_days null = no rhythm.
    cadence_days = models.PositiveIntegerField(null=True, blank=True)
    cadence_tier = models.CharField(max_length=20, blank=True)
    last_touch_at = models.DateTimeField(null=True, blank=True)
    archived_at = models.DateTimeField(null=True, blank=True)
    area = models.ForeignKey(
        "core.Area", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="contacts",
    )
    category = models.ForeignKey(
        "core.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="contacts",
    )
    legacy_category = models.ForeignKey(
        "database.Category", on_delete=models.SET_NULL, null=True, blank=True,
        related_name="contacts_legacy",
    )
    tags = models.ManyToManyField(
        "core.Tag", related_name="contacts", blank=True,
    )
    legacy_tags = models.ManyToManyField(
        "database.Tag", related_name="contacts_legacy", blank=True,
    )

    class Meta:
        db_table = "people_contacts"
        ordering = ["last_name", "first_name"]
        indexes = [
            models.Index(fields=["owner", "last_name", "first_name"]),
            models.Index(fields=["owner", "relationship_type"]),
            models.Index(fields=["owner", "archived_at"]),
        ]

    def __str__(self):
        return self.display_name or f"{self.first_name} {self.last_name}".strip()

    def save(self, *args, **kwargs):
        # display_name is derived (read-only in the API); keep it in sync
        # when first/last name change.
        self.display_name = f"{self.first_name} {self.last_name}".strip()
        super().save(*args, **kwargs)

    def archive(self) -> None:
        if self.archived_at:
            return
        self.archived_at = timezone.now()
        self.save(update_fields=["archived_at", "updated_at"])

    def unarchive(self) -> None:
        if not self.archived_at:
            return
        self.archived_at = None
        self.save(update_fields=["archived_at", "updated_at"])

    @property
    def is_archived(self) -> bool:
        return self.archived_at is not None

    @property
    def group_ids(self) -> list:
        return list(
            self.group_memberships.filter(is_deleted=False, group__is_deleted=False)
            .values_list("group_id", flat=True)
        )

    def update(self, **kwargs) -> None:
        """Update contact fields."""
        allowed_fields = {
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite",
        }
        for key, value in kwargs.items():
            if key in allowed_fields:
                setattr(self, key, value)
        self.save()

    def add_to_group(self, group_id: uuid.UUID) -> None:
        member, _ = ContactGroupMember.objects.get_or_create(
            owner=self.owner,
            group_id=group_id,
            contact=self,
        )
        if member.is_deleted:
            member.restore()

    def remove_from_group(self, group_id: uuid.UUID) -> None:
        for member in self.group_memberships.filter(
            group_id=group_id, is_deleted=False
        ):
            member.delete()


class ContactGroup(BaseModel):
    """Contact group for organizing contacts."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="contact_groups",
    )
    name = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    color = models.CharField(max_length=7, default="#6366f1")

    class Meta:
        db_table = "people_contact_groups"
        unique_together = [["owner", "name"]]
        ordering = ["name"]

    def __str__(self):
        return self.name

    def add_contact(self, contact_id: uuid.UUID) -> None:
        member, _ = ContactGroupMember.objects.get_or_create(
            owner=self.owner,
            group=self,
            contact_id=contact_id,
        )
        if member.is_deleted:
            member.restore()

    def remove_contact(self, contact_id: uuid.UUID) -> None:
        for member in ContactGroupMember.objects.filter(
            group=self, contact_id=contact_id, is_deleted=False
        ):
            member.delete()

    @property
    def contact_ids(self) -> list:
        return list(
            self.members.filter(is_deleted=False, contact__is_deleted=False)
            .values_list("contact_id", flat=True)
        )


class ContactGroupMember(BaseModel):
    """Contact group membership."""

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="contact_group_members",
    )
    group = models.ForeignKey(
        ContactGroup,
        on_delete=models.CASCADE,
        related_name="members",
    )
    contact = models.ForeignKey(
        Contact,
        on_delete=models.CASCADE,
        related_name="group_memberships",
    )

    class Meta:
        db_table = "people_contact_group_members"
        unique_together = [["group", "contact"]]

    def __str__(self):
        return f"{self.contact} in {self.group}"


class AvailabilityRule(BaseModel):
    """Availability rule model for recurring contact availability."""

    class AvailabilityType(models.TextChoices):
        FREE = "free", "Free"
        BUSY = "busy", "Busy"
        UNKNOWN = "unknown", "Unknown"

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="availability_rules",
    )
    contact = models.ForeignKey(
        Contact,
        on_delete=models.CASCADE,
        related_name="availability_rules",
    )
    weekday = models.IntegerField()  # 0=Monday, 6=Sunday
    start_time = models.TimeField()
    end_time = models.TimeField()
    availability_type = models.CharField(
        max_length=20,
        choices=AvailabilityType.choices,
        default=AvailabilityType.FREE,
    )
    valid_from = models.DateField(null=True, blank=True)
    valid_until = models.DateField(null=True, blank=True)
    source = models.CharField(
        max_length=20,
        choices=[
            ("confirmed", "Confirmed"),
            ("estimated", "Estimated"),
            ("assumed", "Assumed"),
        ],
        default="assumed",
    )

    class Meta:
        db_table = "people_availability_rules"
        ordering = ["weekday", "start_time"]
        indexes = [
            models.Index(fields=["owner", "contact", "weekday"]),
        ]

    def __str__(self):
        return f"{self.contact} - {self.get_weekday_display()} {self.start_time}-{self.end_time}"

    def get_weekday_display(self):
        weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        return weekdays[self.weekday] if 0 <= self.weekday <= 6 else "Unknown"

    def is_valid_on(self, check_date: date) -> bool:
        if self.valid_from and check_date < self.valid_from:
            return False
        if self.valid_until and check_date > self.valid_until:
            return False
        return check_date.weekday() == self.weekday


class ContactEvent(BaseModel):
    """Contact event model - meetings, appointments, work schedules, etc."""

    class EventType(models.TextChoices):
        MEETING = "meeting", "Meeting"
        APPOINTMENT = "appointment", "Appointment"
        WORK_SCHEDULE = "work_schedule", "Work Schedule"
        PERSONAL_EVENT = "personal_event", "Personal Event"
        HOLIDAY = "holiday", "Holiday"
        OTHER = "other", "Other"
        # Phase 3 (48): person life events as re-engagement triggers.
        BIRTHDAY = "birthday", "Birthday"
        ANNIVERSARY = "anniversary", "Anniversary"
        JOB_CHANGE = "job_change", "Job change"
        CITY_CHANGE = "city_change", "City change"
        LIFE_EVENT = "life_event", "Life event"

    class Source(models.TextChoices):
        CONFIRMED = "confirmed", "Confirmed"
        ESTIMATED = "estimated", "Estimated"
        ASSUMED = "assumed", "Assumed"

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="contact_events",
    )
    contact = models.ForeignKey(
        Contact,
        on_delete=models.CASCADE,
        related_name="events",
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    event_type = models.CharField(
        max_length=20,
        choices=EventType.choices,
        default=EventType.OTHER,
    )
    start = models.DateTimeField(db_index=True)
    end = models.DateTimeField(db_index=True)
    timezone = models.CharField(max_length=50, default="UTC")
    all_day = models.BooleanField(default=False)
    location = models.CharField(max_length=500, blank=True)
    source = models.CharField(
        max_length=20,
        choices=Source.choices,
        default=Source.ASSUMED,
    )
    last_confirmed = models.DateTimeField(null=True, blank=True)
    # Phase 2 (47): unified CalendarEvent twin (created on write).
    calendar_event = models.ForeignKey(
        "planner.CalendarEvent", on_delete=models.SET_NULL, null=True,
        blank=True, related_name="contact_events")
    # Phase 3 (48): dual-calendar person-event trigger fields.
    calendar_system = models.CharField(
        max_length=20, default="gregorian",
        choices=[("gregorian", "Gregorian"), ("jalali", "Jalali"),
                 ("both", "Both")])
    jalali_month = models.IntegerField(null=True, blank=True)
    jalali_day = models.IntegerField(null=True, blank=True)
    recurring_annual = models.BooleanField(default=False)
    trigger_days_before = models.PositiveIntegerField(default=7)
    old_value = models.CharField(max_length=300, blank=True)
    new_value = models.CharField(max_length=300, blank=True)

    class Meta:
        db_table = "people_contact_events"
        ordering = ["start"]
        indexes = [
            models.Index(fields=["owner", "contact", "start"]),
            models.Index(fields=["owner", "event_type"]),
        ]

    def __str__(self):
        return f"{self.title} ({self.contact})"

    @property
    def duration(self):
        return self.end - self.start

    def confirm(self) -> None:
        self.source = self.Source.CONFIRMED
        self.last_confirmed = timezone.now()
        self.save(update_fields=["source", "last_confirmed", "updated_at"])


class Interaction(BaseModel):
    """Interaction history model."""

    class InteractionType(models.TextChoices):
        CALL = "call", "Call"
        MEETING = "meeting", "Meeting"
        MESSAGE = "message", "Message"
        NOTE = "note", "Note"
        FOLLOW_UP = "follow_up", "Follow Up"
        OTHER = "other", "Other"

    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="interactions",
    )
    contact = models.ForeignKey(
        Contact,
        on_delete=models.CASCADE,
        related_name="interactions",
    )
    interaction_type = models.CharField(
        max_length=20,
        choices=InteractionType.choices,
        default=InteractionType.NOTE,
    )
    title = models.CharField(max_length=500)
    description = models.TextField(blank=True)
    occurred_at = models.DateTimeField(db_index=True, default=timezone.now)
    follow_up_date = models.DateField(null=True, blank=True)
    follow_up_notes = models.TextField(blank=True)

    class Meta:
        db_table = "people_interactions"
        ordering = ["-occurred_at"]
        indexes = [
            models.Index(fields=["owner", "contact", "occurred_at"]),
            models.Index(fields=["owner", "follow_up_date"]),
        ]

    def __str__(self):
        return f"{self.title} with {self.contact}"

    @property
    def is_follow_up_due(self) -> bool:
        if not self.follow_up_date:
            return False
        return timezone.now().date() >= self.follow_up_date