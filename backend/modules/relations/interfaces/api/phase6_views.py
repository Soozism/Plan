"""Phase 6 (68): read-only board share links.

  POST   /relations/canvas/boards/{id}/share-links/ {label?, expires_at?}
         -> 201 {id, token (shown once), url, ...}
  GET    /relations/canvas/boards/{id}/share-links/   (no raw tokens)
  DELETE /relations/share-links/{id}/                 revoke
  POST   /relations/share-links/{id}/revoke/          revoke
  GET    /relations/shared/boards/{token}/            PUBLIC read-only
         live board payload; revoked/expired/unknown -> 404.
Aliases under /relations/boards/... are wired in urls.py.
"""
import hashlib
import secrets
from datetime import timedelta

from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.relations.application import phase3, phase4
from modules.relations.infrastructure.models import BoardShareLink
from shared.domain.exceptions import NotFoundError


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def _payload(link: BoardShareLink, *, token=None) -> dict:
    payload = {
        "id": str(link.id), "board_id": str(link.board_id),
        "label": link.label, "is_active": link.is_active,
        "expires_at": link.expires_at.isoformat()
        if link.expires_at else None,
        "revoked_at": link.revoked_at.isoformat()
        if link.revoked_at else None,
        "access_count": link.access_count,
        "last_accessed_at": link.last_accessed_at.isoformat()
        if link.last_accessed_at else None,
        "created_at": link.created_at.isoformat(),
    }
    if token:
        payload["token"] = token
        payload["url"] = f"/api/v1/relations/shared/boards/{token}/"
        payload["share_url"] = payload["url"]
    return payload


class BoardShareLinkListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        links = BoardShareLink.objects.for_owner(request.user).filter(
            board=board)
        return Response([_payload(link) for link in links])

    def post(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        data = request.data if isinstance(request.data, dict) else {}
        expires_at = None
        if data.get("expires_at"):
            expires_at = phase3.parse_datetime(
                data["expires_at"], phase3.scheduling_tz(request.user))
        elif data.get("expires_in_days"):
            expires_at = timezone.now() + timedelta(
                days=int(data["expires_in_days"]))
        token = secrets.token_urlsafe(32)
        link = BoardShareLink.objects.create(
            owner=request.user, board=board, token_hash=_hash(token),
            label=str(data.get("label") or "")[:200],
            expires_at=expires_at)
        return Response(_payload(link, token=token),
                        status=status.HTTP_201_CREATED)


class BoardShareLinkDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def _link(self, request, pk):
        link = BoardShareLink.objects.for_owner(request.user).filter(
            id=pk).first()
        if link is None:
            raise NotFoundError("share link not found")
        return link

    def delete(self, request, pk=None):
        link = self._link(request, pk)
        if not link.revoked_at:
            link.revoked_at = timezone.now()
            link.save(update_fields=["revoked_at", "updated_at"])
        return Response(_payload(link))


class BoardShareNestedDetailView(APIView):
    """DELETE /relations/canvas/boards/{board}/shares/{share_id}/."""

    permission_classes = [IsAuthenticated]

    def delete(self, request, pk=None, share_id=None):
        link = BoardShareLink.objects.for_owner(request.user).filter(
            id=share_id, board_id=pk).first()
        if link is None:
            raise NotFoundError("share link not found")
        if not link.revoked_at:
            link.revoked_at = timezone.now()
            link.save(update_fields=["revoked_at", "updated_at"])
        return Response(_payload(link))


class BoardShareLinkRevokeView(BoardShareLinkDetailView):
    def post(self, request, pk=None):
        return self.delete(request, pk=pk)


class SharedBoardView(APIView):
    """Public, read-only. Only GET is implemented (writes -> 405)."""

    permission_classes = [AllowAny]
    authentication_classes = []

    def get(self, request, token=None):
        link = BoardShareLink.objects.filter(
            token_hash=_hash(token or ""), is_deleted=False).first()
        if link is None or not link.is_active:
            raise NotFoundError("shared board not found")
        board = link.board
        if board.is_deleted:
            raise NotFoundError("shared board not found")
        link.access_count += 1
        link.last_accessed_at = timezone.now()
        link.save(update_fields=["access_count", "last_accessed_at",
                                 "updated_at"])
        payload = phase4.board_payload(link.owner, board)
        payload = {"board": payload, **payload}
        payload["shared"] = True
        payload["read_only"] = True
        payload["share_label"] = link.label
        return Response(payload)
