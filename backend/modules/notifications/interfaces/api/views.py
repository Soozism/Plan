"""Notifications API views (BR-06). Mounted at /api/v1/notifications/.

  GET  /notifications/?unread=true|false&kind=   P1 envelope
  GET  /notifications/unread_count/              {"unread_count": n}
  POST /notifications/{id}/read/                 mark one read
  POST /notifications/read-all/                  {"updated": n, "unread_count": 0}
  DELETE /notifications/{id}/                    soft delete

Listing/unread_count first run the due-task generator (idempotent), so
real task events surface without a scheduler. Notifications are created
server-side only; there is no POST create endpoint.
"""
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from modules.notifications.application.services import (
    generate_due_task_notifications,
)
from modules.notifications.infrastructure.models import Notification
from modules.notifications.interfaces.api.serializers import (
    NotificationSerializer,
)
from shared.pagination import (
    build_paginated_response,
    paginate_queryset,
    parse_pagination_params,
)


def _parse_bool(raw, field):
    if raw is None:
        return None
    lowered = str(raw).strip().lower()
    if lowered in ("true", "1", "yes"):
        return True
    if lowered in ("false", "0", "no"):
        return False
    raise ValidationError({field: ["A valid boolean is required."]})


class NotificationViewSet(viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = NotificationSerializer

    def get_queryset(self):
        return Notification.objects.for_owner(self.request.user)

    def list(self, request):
        generate_due_task_notifications(request.user)
        qs = self.get_queryset()
        unread = _parse_bool(request.query_params.get("unread"), "unread")
        if unread is True:
            qs = qs.filter(read_at__isnull=True)
        elif unread is False:
            qs = qs.filter(read_at__isnull=False)
        kind = request.query_params.get("kind")
        if kind:
            if kind not in Notification.Kind.values:
                raise ValidationError({"kind": ["Unknown notification kind."]})
            qs = qs.filter(kind=kind)
        # Phase 4 (61): intelligence filters. Deferred (quiet-window)
        # rows list normally unless deliverable=true is requested.
        priority = request.query_params.get("priority")
        if priority:
            if priority not in ("low", "normal", "high"):
                raise ValidationError(
                    {"priority": ["Unknown priority."]})
            qs = qs.filter(priority=priority)
        bundled = _parse_bool(request.query_params.get("bundled"),
                              "bundled")
        if bundled is not None:
            qs = qs.filter(bundled=bundled)
        if _parse_bool(request.query_params.get("deliverable"),
                       "deliverable"):
            from django.db.models import Q
            from django.utils import timezone as _tz
            qs = qs.filter(Q(deliver_after__isnull=True)
                           | Q(deliver_after__lte=_tz.now()))
        qs = qs.order_by("-created_at")
        page_params = parse_pagination_params(request.query_params)
        items, total = paginate_queryset(qs, page_params)
        data = self.get_serializer(items, many=True).data
        return Response(build_paginated_response(data, total, page_params))

    def destroy(self, request, pk=None):
        notification = self.get_object()
        notification.delete()  # soft delete
        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=False, methods=["get"], url_path="unread_count")
    def unread_count(self, request):
        generate_due_task_notifications(request.user)
        from django.db.models import Q
        from django.utils import timezone as _tz
        unread = self.get_queryset().filter(read_at__isnull=True)
        deliverable = unread.filter(
            Q(deliver_after__isnull=True)
            | Q(deliver_after__lte=_tz.now())).count()
        return Response({"unread_count": unread.count(),
                         "deliverable_count": deliverable,
                         "deferred_count": unread.count() - deliverable})

    @action(detail=True, methods=["post"])
    def read(self, request, pk=None):
        from django.utils import timezone

        notification = self.get_object()
        if notification.read_at is None:
            notification.read_at = timezone.now()
            notification.save(update_fields=["read_at", "updated_at"])
        return Response(self.get_serializer(notification).data)

    @action(detail=False, methods=["post"], url_path="read-all")
    def read_all(self, request):
        from django.utils import timezone

        updated = (
            self.get_queryset()
            .filter(read_at__isnull=True)
            .update(read_at=timezone.now())
        )
        return Response({"updated": updated, "unread_count": 0})
