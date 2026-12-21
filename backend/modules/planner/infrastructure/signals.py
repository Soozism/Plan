"""
Planner infrastructure signals.
"""
from django.db.models.signals import post_save, pre_save
from django.dispatch import receiver
from django.utils import timezone
from modules.core.audit.models import AuditLogManager
from modules.planner.infrastructure.models import Task, TaskDependency, TimeEntry, CalendarEvent
import uuid

AUDITED_MODELS = {Task, TaskDependency, TimeEntry, CalendarEvent}


@receiver(pre_save, sender=Task)
@receiver(pre_save, sender=TaskDependency)
@receiver(pre_save, sender=TimeEntry)
@receiver(pre_save, sender=CalendarEvent)
def planner_pre_save(sender, instance, **kwargs):
    """Capture pre-save state for audit logging."""
    if sender not in AUDITED_MODELS:
        return

    if instance.pk:
        try:
            old_instance = sender.objects.get(pk=instance.pk)
            instance._audit_old_state = {
                field.name: getattr(old_instance, field.name)
                for field in sender._meta.fields
                if field.name not in ["created_at", "updated_at", "_state"]
            }
        except sender.DoesNotExist:
            instance._audit_old_state = {}
    else:
        instance._audit_old_state = {}


@receiver(post_save, sender=Task)
@receiver(post_save, sender=TaskDependency)
@receiver(post_save, sender=TimeEntry)
@receiver(post_save, sender=CalendarEvent)
def planner_post_save(sender, instance, created, **kwargs):
    """Log creation or update."""
    if sender not in AUDITED_MODELS:
        return

    actor = getattr(instance, "owner", None)

    if created:
        action = "created"
        changes = {}
    else:
        action = "updated"
        old_state = getattr(instance, "_audit_old_state", {})
        new_state = {
            field.name: getattr(instance, field.name)
            for field in sender._meta.fields
            if field.name not in ["created_at", "updated_at", "_state"]
        }
        changes = {}
        for key, new_value in new_state.items():
            old_value = old_state.get(key)
            if old_value != new_value:
                def serialize(v):
                    if isinstance(v, uuid.UUID):
                        return str(v)
                    if hasattr(v, "isoformat"):
                        return v.isoformat()
                    return v
                changes[key] = {"old": serialize(old_value), "new": serialize(new_value)}

    AuditLogManager.log(
        action=action,
        entity_type=sender.__name__,
        entity_id=instance.pk,
        entity_repr=str(instance),
        changes=changes,
        actor=actor,
    )


@receiver(post_save, sender=Task)
def task_post_save(sender, instance, created, **kwargs):
    """Handle task-specific post-save actions."""
    if created:
        # Log task creation event
        pass

    # Update actual duration from time entries
    if instance.id:
        total_seconds = instance.time_entries.aggregate(
            total=models.Sum("duration_seconds")
        )["total"] or 0
        if total_seconds != (instance.actual_duration.total_seconds() if instance.actual_duration else 0):
            instance.actual_duration = timezone.timedelta(seconds=total_seconds)
            instance.save(update_fields=["actual_duration", "updated_at"])
