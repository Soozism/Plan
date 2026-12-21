"""People domain enums."""
from enum import Enum


class RelationshipType(str, Enum):
    FAMILY = "family"
    FRIEND = "friend"
    COLLEAGUE = "colleague"
    CLIENT = "client"
    VENDOR = "vendor"
    OTHER = "other"


class AvailabilityType(str, Enum):
    FREE = "free"
    BUSY = "busy"
    UNKNOWN = "unknown"


class ContactEventType(str, Enum):
    MEETING = "meeting"
    APPOINTMENT = "appointment"
    WORK_SCHEDULE = "work_schedule"
    PERSONAL_EVENT = "personal_event"
    HOLIDAY = "holiday"
    OTHER = "other"


class InteractionType(str, Enum):
    CALL = "call"
    MEETING = "meeting"
    MESSAGE = "message"
    NOTE = "note"
    FOLLOW_UP = "follow_up"
    OTHER = "other"


class ContactEventSource(str, Enum):
    CONFIRMED = "confirmed"
    ESTIMATED = "estimated"
    ASSUMED = "assumed"