"""AI API views (BR-08). Mounted at /api/v1/ai/.

  GET/POST   /ai/conversations/                     P1 / 201 {title?}
  GET/PATCH/DELETE /ai/conversations/{id}/
  GET        /ai/conversations/{id}/messages/       P1, oldest first
  POST       /ai/conversations/{id}/messages/       {content}
             -> 201 {user_message, assistant_message}
             (synchronous reply; no streaming transport yet -- the
             assistant_message is complete in the response)
  GET        /ai/approvals/?status=                 P1
  GET        /ai/approvals/{id}/
  POST       /ai/approvals/{id}/approve|reject/     state transition

There is no /ai/runs/ resource: replies are synchronous, so a run
object would carry no information beyond the assistant message.
"""
from django.db.models import Count, Q
from django.utils import timezone
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from modules.ai.application import services
from modules.ai.application.responder import ResponderUnavailable
from modules.ai.infrastructure.models import Approval, Conversation
from modules.ai.interfaces.api.serializers import (
    ApprovalSerializer,
    ConversationSerializer,
    MessageSerializer,
)
from shared.pagination import (
    build_paginated_response,
    paginate_queryset,
    parse_pagination_params,
)


class ConversationViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = ConversationSerializer

    def get_queryset(self):
        return Conversation.objects.for_owner(self.request.user).annotate(
            message_count_annotated=Count(
                "messages", filter=Q(messages__is_deleted=False)
            )
        )

    def list(self, request, *args, **kwargs):
        qs = self.get_queryset().order_by("-last_message_at", "-created_at")
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    def perform_destroy(self, instance):
        instance.delete()  # soft delete

    @action(detail=True, methods=["get", "post"])
    def messages(self, request, pk=None):
        conversation = self.get_object()
        if request.method == "GET":
            qs = conversation.messages.filter(is_deleted=False).order_by(
                "created_at"
            )
            page_params = parse_pagination_params(request.query_params)
            items, total = paginate_queryset(qs, page_params)
            data = MessageSerializer(items, many=True).data
            return Response(build_paginated_response(data, total, page_params))
        try:
            user_message, assistant_message = services.post_message(
                request.user, conversation,
                request.data.get("content", ""),
            )
        except ResponderUnavailable as exc:
            return Response(
                {"error": {
                    "code": "AI_PROVIDER_UNAVAILABLE",
                    "message": str(exc),
                    "details": {},
                }},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        return Response(
            {
                "user_message": MessageSerializer(user_message).data,
                "assistant_message": MessageSerializer(assistant_message).data,
            },
            status=status.HTTP_201_CREATED,
        )


class ApprovalViewSet(viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = ApprovalSerializer

    def get_queryset(self):
        return Approval.objects.for_owner(self.request.user)

    def list(self, request):
        qs = self.get_queryset()
        status_filter = request.query_params.get("status")
        if status_filter:
            if status_filter not in Approval.Status.values:
                raise ValidationError({"status": ["Unknown approval status."]})
            qs = qs.filter(status=status_filter)
        qs = qs.order_by("-created_at")
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    def retrieve(self, request, pk=None):
        return Response(self.get_serializer(self.get_object()).data)

    def create(self, request):
        """Propose an action: {action_type, title, description?,
        payload?, conversation_id?}. Approving it executes for real."""
        data = request.data if isinstance(request.data, dict) else {}
        action_type = str(data.get("action_type") or "").strip()
        title = str(data.get("title") or "").strip()
        if not action_type or not title:
            raise ValidationError(
                {"action_type": ["action_type and title are required."]})
        conversation = None
        if data.get("conversation_id"):
            conversation = Conversation.objects.for_owner(
                request.user).filter(id=data["conversation_id"]).first()
            if conversation is None:
                raise ValidationError(
                    {"conversation_id": ["Conversation not found."]})
        approval = services.create_approval(
            request.user, action_type=action_type, title=title,
            description=str(data.get("description") or ""),
            payload=data.get("payload") or {},
            conversation=conversation)
        return Response(self.get_serializer(approval).data,
                        status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def approve(self, request, pk=None):
        approval = services.decide_approval(self.get_object(), "approve")
        return Response(self.get_serializer(approval).data)

    @action(detail=True, methods=["post"])
    def reject(self, request, pk=None):
        approval = services.decide_approval(self.get_object(), "reject")
        return Response(self.get_serializer(approval).data)


# --- Phase 5 (62): agent endpoints ---------------------------------------
from rest_framework.views import APIView  # noqa: E402

from modules.ai.application import agent  # noqa: E402
from modules.ai.infrastructure.models import (  # noqa: E402
    DayPlanProposal, WeeklyReview)
from shared.domain.exceptions import NotFoundError  # noqa: E402


def _body(request):
    return request.data if isinstance(request.data, dict) else {}


class AskView(APIView):
    """POST /ai/ask/ {question} -> cited answer (stateless Q&A).

    Same responder as conversations; ``citations`` in the response are
    real entity refs. Conversation messages remain the stored form.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request):
        question = str(_body(request).get("question")
                       or _body(request).get("content") or "").strip()
        if not question:
            raise ValidationError({"question": ["Question is required."]})
        try:
            from modules.ai.application.responder import get_responder
            reply = get_responder().respond(request.user, [], question)
        except ResponderUnavailable as exc:
            return Response(
                {"error": {"code": "AI_PROVIDER_UNAVAILABLE",
                           "message": str(exc), "details": {}}},
                status=status.HTTP_503_SERVICE_UNAVAILABLE)
        return Response({
            "question": question, "answer": reply.content,
            "content": reply.content, "data": reply.data,
            "citations": reply.data.get("citations", []),
            "provider": reply.provider, "model": reply.model})


class DayPlanView(APIView):
    """POST /ai/day-plan/ {date?} -> 201 proposal (nothing created);
    GET /ai/day-plan/?date= -> proposals, newest first."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        qs = DayPlanProposal.objects.for_owner(request.user)
        if request.query_params.get("date"):
            qs = qs.filter(date=request.query_params["date"])
        return Response([agent.day_plan_payload(p) for p in qs[:50]])

    def post(self, request):
        plan = agent.generate_day_plan(request.user, _body(request))
        return Response(agent.day_plan_payload(plan),
                        status=status.HTTP_201_CREATED)


class DayPlanDetailView(APIView):
    """GET /ai/day-plan/{id}/; POST .../accept/ {items?} creates the
    time blocks (tweaked list wins); POST .../reject/ is a no-op."""

    permission_classes = [IsAuthenticated]

    def _plan(self, request, pk):
        plan = DayPlanProposal.objects.for_owner(request.user).filter(
            id=pk).first()
        if plan is None:
            raise NotFoundError("day plan not found")
        return plan

    def get(self, request, pk=None):
        return Response(agent.day_plan_payload(self._plan(request, pk)))


class DayPlanAcceptView(DayPlanDetailView):
    def post(self, request, pk=None):
        return Response(agent.accept_day_plan(
            request.user, self._plan(request, pk), _body(request)))


class DayPlanRejectView(DayPlanDetailView):
    def post(self, request, pk=None):
        return Response(agent.reject_day_plan(
            request.user, self._plan(request, pk)))


class DayPlanAcceptLatestView(APIView):
    """POST /ai/day-plan/accept/ {date?, blocks|items, id?} -- the
    frontend accept shape: accept the latest proposal for the date
    with the kept/tweaked blocks (creating the proposal row first if
    the client generated the plan locally)."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        data = _body(request)
        plan = None
        if data.get("id") or data.get("proposal_id"):
            plan = DayPlanProposal.objects.for_owner(request.user).filter(
                id=data.get("id") or data.get("proposal_id")).first()
        if plan is None and data.get("date"):
            plan = DayPlanProposal.objects.for_owner(request.user).filter(
                date=data["date"],
                status=DayPlanProposal.Status.PROPOSED).first()
        if plan is None:
            plan = DayPlanProposal.objects.for_owner(request.user).filter(
                status=DayPlanProposal.Status.PROPOSED).first()
        if plan is None:
            from modules.relations.application import phase3
            day = phase3.parse_date(data.get("date"), default=None) or \
                timezone.localdate()
            plan = DayPlanProposal.objects.create(
                owner=request.user, date=day,
                items=data.get("blocks") or data.get("items") or [])
        return Response(agent.accept_day_plan(request.user, plan, data))


class WeeklyReviewView(APIView):
    """POST /ai/weekly-review/ {week_start?|date?} -> 201 narrative
    review citing real entities; GET -> latest reviews."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        # Single review object (frontend shape); ?list=1 for history.
        if request.query_params.get("list") in ("1", "true"):
            qs = WeeklyReview.objects.for_owner(request.user)
            return Response(
                [agent.weekly_review_payload(r) for r in qs[:20]])
        review = agent.generate_weekly_review(request.user, {
            "date": request.query_params.get("date"),
            "week_start": request.query_params.get("week_start")})
        return Response(agent.weekly_review_payload(review))

    def post(self, request):
        review = agent.generate_weekly_review(request.user, _body(request))
        return Response(agent.weekly_review_payload(review),
                        status=status.HTTP_201_CREATED)
