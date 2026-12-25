"""AI conversation/approval application services."""
from __future__ import annotations

from datetime import timedelta

from django.conf import settings
from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from modules.ai.application.responder import get_responder
from modules.ai.infrastructure.models import Approval, Conversation, Message


def create_conversation(owner, title="") -> Conversation:
    return Conversation.objects.create(owner=owner, title=title or "")


@transaction.atomic
def post_message(owner, conversation: Conversation, content: str):
    """Store the user message, generate and store the assistant reply.

    Returns ``(user_message, assistant_message)``. The conversation
    title is auto-derived from the first user message when empty.
    """
    content = (content or "").strip()
    if not content:
        raise ValidationError({"content": ["Message content is required."]})
    history = list(
        conversation.messages.filter(is_deleted=False).order_by("created_at")
    )
    user_message = Message.objects.create(
        owner=owner, conversation=conversation,
        role=Message.Role.USER, content=content,
    )
    reply = get_responder().respond(owner, history, content)
    assistant_message = Message.objects.create(
        owner=owner, conversation=conversation,
        role=Message.Role.ASSISTANT, content=reply.content,
        provider=reply.provider, model=reply.model, data=reply.data,
    )
    conversation.last_message_at = assistant_message.created_at
    if not conversation.title:
        conversation.title = content[:80]
    conversation.save(update_fields=["last_message_at", "title", "updated_at"])
    return user_message, assistant_message


def create_approval(owner, *, action_type, title, description="",
                    payload=None, conversation=None) -> Approval:
    personal_os = getattr(settings, "PERSONAL_OS", {}) or {}
    expiry_hours = int(personal_os.get("AI_APPROVAL_EXPIRY_HOURS", 24))
    approval = Approval.objects.create(
        owner=owner,
        conversation=conversation,
        action_type=action_type,
        title=title,
        description=description or "",
        payload=payload or {},
        expires_at=timezone.now() + timedelta(hours=expiry_hours),
    )
    # Surface it in the notification bell too.
    from modules.notifications.application.services import notify

    notify(
        owner,
        kind="ai_approval",
        title=f"Approval requested: {title}",
        body=description or "",
        entity_type="ai_approval",
        entity_id=approval.id,
        url=f"/ai/approvals/{approval.id}",
        dedupe_key=f"ai_approval:{approval.id}",
    )
    return approval


def decide_approval(approval: Approval, decision: str) -> Approval:
    """Approve (and really execute) or reject a pending approval.

    Phase 5 (62): approving runs the executor in the same transaction;
    if the action cannot run the whole decision rolls back and the
    approval stays pending (reject remains possible). Rejecting is a
    pure no-op on domain data. Both decisions write an audit
    ActivityEvent.
    """
    if approval.status != Approval.Status.PENDING:
        raise ValidationError(
            {"status": [f"Approval is already {approval.status}."]}
        )
    if approval.expires_at and approval.expires_at < timezone.now():
        approval.status = Approval.Status.EXPIRED
        approval.save(update_fields=["status", "updated_at"])
        raise ValidationError({"status": ["Approval has expired."]})
    if decision == "approve":
        # Executor + decision commit or roll back together; the
        # expiry transition above stays outside so it persists.
        with transaction.atomic():
            from modules.ai.application.agent import execute_approval
            approval.execution_result = execute_approval(approval)
            approval.executed_at = timezone.now()
            approval.execution_error = ""
            approval.status = Approval.Status.APPROVED
            approval.decided_at = timezone.now()
            approval.save(update_fields=[
                "status", "decided_at", "executed_at",
                "execution_result", "execution_error", "updated_at"])
        return approval
    else:
        approval.status = Approval.Status.REJECTED
        from modules.relations.application.services import record_activity
        record_activity(approval.owner, "ai_approval_rejected",
                        "ai_approval", approval.id, title=approval.title,
                        detail=approval.action_type, dedupe_seconds=0)
    approval.decided_at = timezone.now()
    approval.save(update_fields=[
        "status", "decided_at", "executed_at", "execution_result",
        "execution_error", "updated_at"])
    return approval
