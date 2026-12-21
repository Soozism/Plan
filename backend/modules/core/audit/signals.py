"""
Audit log signals.
"""
import uuid
from django.db.models.signals import post_save, post_delete, pre_save
from django.dispatch import receiver
from django.apps import apps
from modules.core.audit.models import AuditLogManager


# Models to audit (will be populated when apps are ready)
AUDITED_MODELS = set()


def register_audited_model(model_class):
    """Register a model for automatic audit logging."""
    AUDITED_MODELS.add(model_class)


@receiver(pre_save)
def audit_pre_save(sender, instance, **kwargs):
    """Capture pre-save state for change tracking."""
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


@receiver(post_save)
def audit_post_save(sender, instance, created, **kwargs):
    """Log creation or update."""
    if sender not in AUDITED_MODELS:
        return

    if hasattr(instance, "owner"):
        actor = instance.owner
    else:
        actor = None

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
                # Convert UUIDs and datetimes to strings for JSON serialization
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


@receiver(post_delete)
def audit_post_delete(sender, instance, **kwargs):
    """Log deletion."""
    if sender not in AUDITED_MODELS:
        return

    if hasattr(instance, "owner"):
        actor = instance.owner
    else:
        actor = None

    AuditLogManager.log(
        action="deleted",
        entity_type=sender.__name__,
        entity_id=instance.pk,
        entity_repr=str(instance),
        actor=actor,
    )
