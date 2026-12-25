"""Relations API: links, entity picker, backlinks, activity, rollups.

Contract (frontend): bare lists for entities/backlinks/activity;
``{outgoing, incoming, grouped}`` for links of one entity.
"""
from rest_framework import status, viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.relations.application import phase2, registry, rollups, services
from modules.relations.infrastructure.models import ActivityEvent, Link
from shared.domain.exceptions import ValidationError


def _entity_params(request):
    entity_type = request.query_params.get("entity_type") or \
        request.query_params.get("type")
    entity_id = request.query_params.get("entity_id") or \
        request.query_params.get("id")
    if not entity_type or not entity_id:
        raise ValidationError("entity_type and entity_id are required")
    return registry.normalize_type(entity_type), entity_id


class LinkViewSet(viewsets.ViewSet):
    permission_classes = [IsAuthenticated]

    def list(self, request):
        if request.query_params.get("entity_type") or \
                request.query_params.get("entity_id"):
            entity_type, entity_id = _entity_params(request)
            return Response(services.links_for_entity(
                request.user, entity_type, entity_id))
        links = Link.objects.filter(owner=request.user, is_deleted=False)
        relation = request.query_params.get("relation_type")
        if relation:
            links = links.filter(relation_type=relation)
        return Response([services.link_payload(request.user, link)
                         for link in links[:200]])

    def create(self, request):
        data = request.data
        link, created = services.create_link(
            request.user,
            data.get("source_type"), data.get("source_id"),
            data.get("target_type"), data.get("target_id"),
            data.get("relation_type") or "related",
            role=data.get("role") or "",
            metadata=data.get("metadata") or {},
        )
        return Response(services.link_payload(request.user, link),
                        status=status.HTTP_201_CREATED if created
                        else status.HTTP_200_OK)

    def destroy(self, request, pk=None):
        services.delete_link(request.user, pk)
        return Response(status=status.HTTP_204_NO_CONTENT)


class EntitySearchView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        types_param = request.query_params.get("types") or \
            request.query_params.get("type")
        types = [t for t in (types_param or "").split(",") if t.strip()] or None
        query = request.query_params.get("q") or \
            request.query_params.get("search") or ""
        try:
            limit = min(200, max(1, int(request.query_params.get("limit", 50))))
        except ValueError:
            limit = 50
        return Response(registry.search_entities(
            request.user, query, types, limit))


class BacklinksView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        entity_type, entity_id = _entity_params(request)
        return Response(services.backlinks(request.user, entity_type, entity_id))


class UnlinkedMentionsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        entity_type, entity_id = _entity_params(request)
        return Response(services.unlinked_mentions(
            request.user, entity_type, entity_id))


class ActivityView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        events = ActivityEvent.objects.filter(
            owner=request.user, is_deleted=False)
        if request.query_params.get("entity_type") or \
                request.query_params.get("entity_id"):
            entity_type, entity_id = _entity_params(request)
            entity = registry.resolve(request.user, entity_type, entity_id)
            events = events.filter(entity_type=entity_type, entity_id=entity.id)
        verb = request.query_params.get("verb")
        if verb:
            events = events.filter(verb=verb)
        try:
            limit = min(200, max(1, int(request.query_params.get("limit", 50))))
        except ValueError:
            limit = 50
        return Response([services.activity_payload(e) for e in events[:limit]])


class RollupView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        entity_type, entity_id = _entity_params(request)
        entity = registry.resolve(request.user, entity_type, entity_id)
        return Response({
            "entity": registry.ref_of(entity_type, entity),
            "rollup": rollups.rollup_for(request.user, entity_type, entity),
        })



def _filter_param(request):
    raw = request.query_params.get("filter") or \
        request.query_params.get("filter_json")
    if not raw:
        # Flat smart-filter params: status/horizon/priority/overdue/...
        flat = {}
        for key in ("status", "horizon", "priority", "health",
                    "cadence_status", "funding_status", "para_bucket",
                    "area_id", "project_id", "goal_id", "search", "q"):
            if request.query_params.get(key):
                flat[key] = request.query_params[key]
        for key in ("overdue", "blocked"):
            if request.query_params.get(key) is not None:
                flat[key] = request.query_params[key] in ("true", "1", "yes")
        return flat or None
    import json
    try:
        return json.loads(raw)
    except ValueError:
        raise ValidationError("filter must be a JSON object")


class BoardView(APIView):
    """GET /relations/board/?module=tasks&group_by=status[&filter={}].

    Also accepts saved_view=<id> to apply a SavedView. Response:
    {module, entity_type, group_by, layout, cards[], columns[{key,
    label,count,cards[]}], total}. POST = drag move (see BoardMove).
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        module = request.query_params.get("module") or "tasks"
        group_by = request.query_params.get("group_by")
        filter_json = _filter_param(request)
        sort = request.query_params.get("sort")
        layout = request.query_params.get("layout") or "board"
        saved_view_id = request.query_params.get("saved_view")
        if saved_view_id:
            from modules.core.infrastructure.models import SavedView
            view = SavedView.objects.filter(
                owner=request.user, id=saved_view_id,
                is_deleted=False).first()
            if view is None:
                from shared.domain.exceptions import NotFoundError
                raise NotFoundError("SavedView not found")
            module = request.query_params.get("module") or view.module
            group_by = group_by or view.group_by or None
            filter_json = filter_json or view.filter_json
            sort = sort or view.sort or None
            layout = view.layout
        return Response(phase2.board(
            request.user, module=module, group_by=group_by,
            filter_json=filter_json, sort=sort, layout=layout))

    def post(self, request):
        return _board_move(request)


def _board_move(request):
    data = request.data
    card = phase2.board_move(
        request.user, data.get("module") or "tasks",
        data.get("id") or data.get("entity_id"),
        data.get("group_by"), data.get("value") or data.get("to")
        or data.get("status") or data.get("horizon"),
        board_order=data.get("board_order"))
    return Response(card)


class BoardMoveView(APIView):
    """POST /relations/board/move/ {module,id,group_by,value}."""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return _board_move(request)


class OrphansView(APIView):
    """GET /relations/orphans/ -> {groups, counts, total, jalali}."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase2.orphans(request.user))


class SmartFilterView(APIView):
    """GET /relations/smart-filter/?module=all&filter={...} (35)."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase2.board(
            request.user,
            module=request.query_params.get("module") or "all",
            group_by=request.query_params.get("group_by"),
            filter_json=_filter_param(request),
            sort=request.query_params.get("sort"), layout="list"))


class InvolvementsView(APIView):
    """People involvement with roles (11).

    GET ?entity_type=&entity_id= -> [{contact, role, relation_type}]
    POST {entity_type, entity_id, contact_id, role, relation_type?}
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        entity_type, entity_id = _entity_params(request)
        registry.resolve(request.user, entity_type, entity_id)
        return Response(phase2.involvements(
            request.user, entity_type, entity_id))

    def post(self, request):
        data = request.data
        entity_type = registry.normalize_type(data.get("entity_type"))
        entity_id = data.get("entity_id")
        contact_id = data.get("contact_id") or data.get("contact")
        relation = data.get("relation_type") or "involves"
        if relation not in ("involves", "waiting_on"):
            raise ValidationError(
                "involvement relation_type must be involves|waiting_on")
        link, created = services.create_link(
            request.user, entity_type, entity_id, "contact", contact_id,
            relation, role=data.get("role") or "")
        return Response(
            services.link_payload(request.user, link),
            status=status.HTTP_201_CREATED if created
            else status.HTTP_200_OK)
