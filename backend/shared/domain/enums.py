"""
Enumerations for Personal OS.
"""
from enum import Enum


class Status(str, Enum):
    """Generic status."""
    ACTIVE = "active"
    INACTIVE = "inactive"
    ARCHIVED = "archived"
    DELETED = "deleted"


class Priority(str, Enum):
    """Priority levels."""
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    URGENT = "urgent"


class TaskStatus(str, Enum):
    """Task statuses."""
    INBOX = "inbox"
    TODO = "todo"
    IN_PROGRESS = "in_progress"
    DONE = "done"
    CANCELLED = "cancelled"


class ProjectStatus(str, Enum):
    """Project statuses."""
    IDEA = "idea"
    RESEARCH = "research"
    PLANNING = "planning"
    IN_PROGRESS = "in_progress"
    TESTING = "testing"
    COMPLETED = "completed"
    ON_HOLD = "on_hold"
    CANCELLED = "cancelled"


class TransactionType(str, Enum):
    """Financial transaction types."""
    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"
    REFUND = "refund"
    ADJUSTMENT = "adjustment"


class AccountType(str, Enum):
    """Financial account types."""
    CASH = "cash"
    BANK = "bank"
    WALLET = "wallet"
    INVESTMENT = "investment"
    RECEIVABLE = "receivable"
    PAYABLE = "payable"
    OTHER = "other"


class GoalStatus(str, Enum):
    """Goal statuses."""
    NOT_STARTED = "not_started"
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    ON_HOLD = "on_hold"
    CANCELLED = "cancelled"


class HabitStatus(str, Enum):
    """Habit statuses."""
    ACTIVE = "active"
    PAUSED = "paused"
    COMPLETED = "completed"
    ARCHIVED = "archived"


class NotificationType(str, Enum):
    """Notification types."""
    TASK_REMINDER = "task_reminder"
    DEADLINE = "deadline"
    CALENDAR_REMINDER = "calendar_reminder"
    MILESTONE = "milestone"
    BUDGET_ALERT = "budget_alert"
    GOAL_REMINDER = "goal_reminder"
    HABIT_REMINDER = "habit_reminder"
    AI_APPROVAL = "ai_approval"
    SYSTEM = "system"


class RecurrenceFrequency(str, Enum):
    """Recurrence frequencies."""
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"
    CUSTOM = "custom"


class DependencyType(str, Enum):
    """Task dependency types."""
    FINISH_TO_START = "finish_to_start"
    START_TO_START = "start_to_start"
    FINISH_TO_FINISH = "finish_to_finish"
    START_TO_FINISH = "start_to_finish"


class EventType(str, Enum):
    """Calendar event types."""
    PERSONAL = "personal"
    MEETING = "meeting"
    APPOINTMENT = "appointment"
    REMINDER = "reminder"
    TASK_BLOCK = "task_block"
    HABIT = "habit"
    OTHER = "other"


class AvailabilityType(str, Enum):
    """Contact availability types."""
    FREE = "free"
    BUSY = "busy"
    UNKNOWN = "unknown"


class JournalEntryStatus(str, Enum):
    """Journal entry statuses."""
    DRAFT = "draft"
    POSTED = "posted"
    REVERSED = "reversed"
    ADJUSTED = "adjusted"


class ApprovalStatus(str, Enum):
    """Approval statuses."""
    PENDING = "pending"
    APPROVED = "approved"
    REJECTED = "rejected"
    EXPIRED = "expired"
    CANCELLED = "cancelled"


class AgentPermissionLevel(str, Enum):
    """AI agent permission levels."""
    READ = "read"
    CONTROLLED_WRITE = "controlled_write"
    SENSITIVE_WRITE = "sensitive_write"


class AgentRunStatus(str, Enum):
    """AI agent run statuses."""
    PENDING = "pending"
    RUNNING = "running"
    COMPLETED = "completed"
    FAILED = "failed"
    CANCELLED = "cancelled"
    AWAITING_APPROVAL = "awaiting_approval"


class VoiceMode(str, Enum):
    """Voice processing modes."""
    DICTATION = "dictation"
    COMMAND = "command"


class TranscriptionStatus(str, Enum):
    """Transcription statuses."""
    PENDING = "pending"
    PROCESSING = "processing"
    COMPLETED = "completed"
    FAILED = "failed"
