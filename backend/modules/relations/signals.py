"""Activity + mention writers hooked into model saves and the event bus.

Signals cover every write path (API services and direct ORM alike):
creation, completion/status transitions, KR progress, habit completion,
transactions, notes, contact interactions. The event-bus subscriber
converts published domain events to the same ActivityEvent rows
(deduped against signal writes).
"""
from __future__ import annotations

import logging
import re

from django.apps import apps
from django.db.models.signals import post_save, pre_save

logger = logging.getLogger(__name__)

# (app, model, entity_type, created_verb)
_TRACKED = [
    ("planner", "Task", "task", "task_created"),
    ("projects", "Project", "project", "project_created"),
    ("goals", "Goal", "goal", "goal_created"),
    ("habits", "Habit", "habit", "habit_created"),
    ("people", "Contact", "contact", "contact_created"),
    ("notes", "Note", "note", "note_created"),
    ("planner", "CalendarEvent", "event", "event_created"),
    ("finance", "Transaction", "transaction", "transaction_created"),
    ("people", "Interaction", "contact", "contact_interaction"),
    ("habits", "HabitCompletionRecord", "habit", "habit_completed"),
    ("goals", "KeyResult", "key_result", "key_result_created"),
]

_MENTION_SOURCES = [
    ("notes", "Note", "note"),
    ("planner", "Task", "task"),
    ("projects", "Project", "project"),
    ("goals", "Goal", "goal"),
]


def _services():
    from modules.relations.application import registry, services
    return registry, services


def _entity_for(entity_type, instance):
    """Activity rows attach to the meaningful entity (interaction->contact)."""
    if instance.__class__.__name__ == "Interaction":
        return "contact", instance.contact_id
    if instance.__class__.__name__ == "HabitCompletionRecord":
        return "habit", instance.habit_id
    return entity_type, instance.id


def _title(entity_type, instance):
    registry, _ = _services()
    try:
        return registry.title_of(entity_type, instance)
    except Exception:
        return str(instance)


def _make_handler(entity_type, created_verb):
    def handler(sender, instance, created, **kwargs):
        if getattr(instance, "is_deleted", False):
            return
        owner = getattr(instance, "owner", None)
        if owner is None:
            return
        _, services = _services()
        try:
            if created:
                verb = created_verb
                if instance.__class__.__name__ == "HabitCompletionRecord" \
                        and instance.status != "completed":
                    return
                etype, eid = _entity_for(entity_type, instance)
                services.record_activity(
                    owner, verb, etype, eid, title=_title(entity_type, instance))
                return
            # Updates: status transitions + KR progress.
            old = getattr(instance, "_relations_old", None) or {}
            etype, eid = _entity_for(entity_type, instance)
            title = _title(entity_type, instance)
            if "status" in old and old["status"] != getattr(instance, "status", None):
                status = str(getattr(instance.status, "value", instance.status))
                if entity_type == "task" and status == "done":
                    verb = "task_completed"
                elif entity_type == "project":
                    verb = "project_status_changed"
                elif instance.__class__.__name__ == "HabitCompletionRecord":
                    if status != "completed":
                        return
                    verb = "habit_completed"
                else:
                    verb = f"{entity_type}_status_changed"
                services.record_activity(
                    owner, verb, etype, eid, title=title,
                    detail=f"{old['status']} → {status}")
            if instance.__class__.__name__ == "KeyResult" \
                    and "current_value" in old \
                    and old["current_value"] != instance.current_value:
                services.record_activity(
                    owner, "key_result_progress", "goal", instance.goal_id,
                    title=title,
                    detail=f"{old['current_value']} → {instance.current_value}")
        except Exception:
            logger.exception("relations activity signal failed")
    return handler


def _make_pre_save():
    def handler(sender, instance, **kwargs):
        if not instance.pk:
            instance._relations_old = {}
            return
        try:
            old = sender.objects.filter(pk=instance.pk).first()
        except Exception:
            old = None
        instance._relations_old = {
            field: getattr(old, field, None)
            for field in ("status", "current_value")
            if old is not None and hasattr(old, field)
        }
    return handler


def _make_mention_handler(entity_type):
    def handler(sender, instance, created, **kwargs):
        if getattr(instance, "is_deleted", False):
            return
        owner = getattr(instance, "owner", None)
        if owner is None:
            return
        _, services = _services()
        try:
            services.sync_mentions(owner, entity_type, instance)
        except Exception:
            logger.exception("relations mention sync failed")
    return handler


def _bus_handler(event):
    """Event-bus subscriber: domain event -> ActivityEvent (deduped)."""
    registry, services = _services()
    # Find an *_id attribute naming a known entity, e.g. task_id.
    for attr, value in vars(event).items():
        if not attr.endswith("_id") or value is None:
            continue
        entity_type = registry.normalize_type(attr[:-3])
        if entity_type not in registry.ENTITY_TYPES:
            continue
        model = registry.model_for(entity_type)
        obj = model.objects.filter(id=value).first()
        if obj is None or getattr(obj, "owner", None) is None:
            return
        verb = re.sub(r"(?<!^)(?=[A-Z])", "_",
                      event.__class__.__name__).lower()
        services.record_activity(
            obj.owner, verb, entity_type, obj.id,
            title=registry.title_of(entity_type, obj))
        return


def connect():
    pre_save_handler = _make_pre_save()
    for app_label, model_name, entity_type, verb in _TRACKED:
        model = apps.get_model(app_label, model_name)
        pre_save.connect(pre_save_handler, sender=model,
                         dispatch_uid=f"relations_pre_{app_label}_{model_name}")
        post_save.connect(_make_handler(entity_type, verb), sender=model,
                          dispatch_uid=f"relations_post_{app_label}_{model_name}")
    for app_label, model_name, entity_type in _MENTION_SOURCES:
        model = apps.get_model(app_label, model_name)
        post_save.connect(_make_mention_handler(entity_type), sender=model,
                          dispatch_uid=f"relations_mention_{app_label}_{model_name}")
    from shared.events.bus import event_bus
    if _bus_handler not in [s.handler for s in event_bus._subscriptions]:
        event_bus.subscribe(_bus_handler)
