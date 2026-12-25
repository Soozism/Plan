"""Frontend-path alias adapters (integration reconcile, phase 5/6).

The Flutter client assumed some paths that differ from the canonical
backend routes built in phases 2-4. Both spellings now work: these
thin adapters translate the frontend shape (rule UUID instead of key,
suggestion id = habit id, classify triage, ...) onto the canonical
services. Canonical routes are unchanged.
"""
import uuid

from django.apps import apps
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.relations.application import phase3, phase3_capture, phase4
from shared.domain.exceptions import NotFoundError, ValidationError


def _body(request):
    return request.data if isinstance(request.data, dict) else {}


def _date(request, body=None):
    raw = request.query_params.get("date") or (body or {}).get("date")
    return phase3.parse_date(raw, default=None) or timezone.localdate()


class ModuleRootView(APIView):
    """GET /<module>/ (and no-slash root) -> endpoint index.

    Frontend root constants (financeRoot/goalsRoot/habitsRoot/
    analytics) resolve instead of 404ing.
    """

    permission_classes = [IsAuthenticated]
    module = ""
    endpoints = []

    def get(self, request):
        return Response({"module": self.module,
                         "endpoints": self.endpoints})


class CapacityView(APIView):
    """GET /planner/capacity/?date= (frontend) == day_capacity."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.day_capacity(request.user, _date(request)))


class ScheduleProposalView(APIView):
    """Frontend /planner/schedule-proposal/:
    GET ?date= -> one-day auto-schedule proposal;
    POST {decision: accepted|rejected, task_id?, title?, start, end}
    -> accepted materializes the block, rejected is a no-op."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = _date(request)
        result = phase3.auto_schedule(request.user, {
            "date": day.isoformat(), "to_date": day.isoformat()})
        capacity = phase3.day_capacity(request.user, day)
        result["capacity_minutes"] = capacity["capacity_minutes"]
        result["free_minutes"] = capacity["free_capacity_minutes"]
        result["overcommitted"] = capacity["overcommitted"]
        result["at_risk_task_ids"] = [
            r.get("task_id") for r in result.get("deadline_risks", [])]
        return Response(result)

    def post(self, request):
        data = _body(request)
        decision = str(data.get("decision") or "").lower()
        if decision in ("rejected", "reject", "dismissed"):
            return Response({"decision": "rejected", "created": None})
        if decision not in ("accepted", "accept", "approved", ""):
            raise ValidationError(f"Unknown decision: {decision!r}")
        block = phase3.create_block(request.user, {
            "task_id": data.get("task_id"), "title": data.get("title") or "",
            "kind": data.get("kind") or "task",
            "start": data.get("start"), "end": data.get("end"),
            "force": bool(data.get("force", True))})
        return Response({"decision": "accepted", "created": block,
                         "block": block},
                        status=status.HTTP_201_CREATED)


class CaptureInboxItemView(APIView):
    """Frontend /core/inbox/{id}/ (+ /triage/): GET one capture item,
    DELETE dismisses it, POST triage converts/classifies it."""

    permission_classes = [IsAuthenticated]

    def _item(self, request, pk):
        CaptureItem = apps.get_model("core", "CaptureItem")
        item = CaptureItem.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if item is None:
            raise NotFoundError("capture item not found")
        return item

    def get(self, request, pk=None):
        return Response(phase3_capture.capture_payload(
            self._item(request, pk)))

    def delete(self, request, pk=None):
        item = self._item(request, pk)
        item.status = "dismissed"
        item.is_deleted = True
        item.deleted_at = timezone.now()
        item.save(update_fields=["status", "is_deleted", "deleted_at",
                                 "updated_at"])
        return Response(status=status.HTTP_204_NO_CONTENT)


class CaptureInboxTriageView(CaptureInboxItemView):
    def post(self, request, pk=None):
        data = dict(_body(request))
        # Frontend sends action=classify + kind; canonical is convert.
        if data.get("action") in ("classify", "classified"):
            data["action"] = "convert"
        return Response(phase3_capture.triage_capture(
            request.user, self._item(request, pk), data))


def _rule_key(owner, key_or_id):
    """Frontend rule ids are the AutomationRule UUID; canonical routes
    use the rule key. Accept either."""
    if key_or_id in phase4.RULE_KEYS:
        return key_or_id
    try:
        rule_id = uuid.UUID(str(key_or_id))
    except (ValueError, TypeError):
        raise NotFoundError(f"unknown rule: {key_or_id!r}") from None
    AutomationRule = apps.get_model("relations", "AutomationRule")
    row = AutomationRule.objects.for_owner(owner).filter(id=rule_id).first()
    if row is None:
        # Rules are seeded lazily; ensure then retry once.
        phase4.ensure_rules(owner)
        row = AutomationRule.objects.for_owner(owner).filter(
            id=rule_id).first()
    if row is None:
        raise NotFoundError(f"unknown rule: {key_or_id!r}")
    return row.key


class RuleByIdDetailView(APIView):
    """GET/PATCH /core/rules/{id-or-key}/ (frontend) == /relations/rules/{key}/."""

    permission_classes = [IsAuthenticated]

    def get(self, request, key=None):
        row = phase4._resolve_rule(
            request.user, _rule_key(request.user, key))
        return Response(phase4.rule_payload(request.user, row))

    def patch(self, request, key=None):
        return Response(phase4.update_rule(
            request.user, _rule_key(request.user, key), _body(request)))

    put = patch


class RuleByIdToggleView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, key=None):
        return Response(phase4.toggle_rule(
            request.user, _rule_key(request.user, key), _body(request)))


class RuleByIdRunView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, key=None):
        day = phase3.parse_date(_body(request).get("date"), default=None)
        return Response(phase4.run_rules(
            request.user, [_rule_key(request.user, key)], day))


class RuleByIdRunLogView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, key=None):
        return Response(phase4.list_rule_runs(
            request.user, _rule_key(request.user, key), 100))
