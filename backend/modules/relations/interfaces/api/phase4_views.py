"""Phase-4 API views (features 24, 33, 45, 54, 59, 61, 66, 67).
Mounted under each owning module's prefix; see README "Phase 4" for
the contract. All paths relative to /api/v1.
"""
from django.apps import apps
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.relations.application import phase3, phase4, registry
from shared.domain.exceptions import ValidationError


def _body(request):
    return request.data if isinstance(request.data, dict) else {}


def _date(request, *names, default=None):
    for name in names or ("date",):
        value = request.query_params.get(name)
        if value:
            return phase3.parse_date(
                value, jalali=name.startswith("jalali"))
    return default


def _range(request):
    return (_date(request, "from", "from_date", "start"),
            _date(request, "to", "to_date", "end"))


def _int_param(request, name, default):
    raw = request.query_params.get(name)
    if raw in (None, ""):
        return default
    try:
        return int(raw)
    except ValueError:
        raise ValidationError(f"{name} must be an integer")


# --- 24 canvas -------------------------------------------------------

class CanvasBoardListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        include = request.query_params.get("include_archived") in (
            "true", "1")
        return Response(phase4.list_boards(
            request.user, include_archived=include))

    def post(self, request):
        return Response(phase4.create_board(request.user, _body(request)),
                        status=status.HTTP_201_CREATED)


class CanvasBoardDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        return Response(phase4.board_payload(request.user, board))

    def patch(self, request, pk=None):
        return Response(phase4.update_board(
            request.user, pk, _body(request)))

    put = patch

    def delete(self, request, pk=None):
        phase4.delete_board(request.user, pk)
        return Response(status=status.HTTP_204_NO_CONTENT)


class CanvasBoardSaveView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        return Response(phase4.save_board(
            request.user, pk, _body(request)))


class CanvasConvertAllView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        result = phase4.convert_all_edges(request.user, board)
        return Response({**result,
                         "board": phase4.board_payload(request.user, board)})


class BoardCardListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        graph = phase4._board_graph(request.user, board)
        return Response([phase4.card_payload(request.user, card, graph)
                         for card in graph[0]])

    def post(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        return Response(
            phase4.create_card(request.user, board, _body(request)),
            status=status.HTTP_201_CREATED)


class BoardCardDetailView(APIView):
    """Nested (/boards/{pk}/cards/{card_id}/) and flat
    (/canvas/cards/{pk}/) forms share this view."""

    permission_classes = [IsAuthenticated]

    def _board(self, request, pk):
        return phase4._resolve_board(request.user, pk) if pk else None

    def get(self, request, pk=None, card_id=None):
        card = phase4._resolve_card(
            request.user, card_id or pk, self._board(request, pk)
            if card_id else None)
        return Response(phase4.card_payload(request.user, card))

    def patch(self, request, pk=None, card_id=None):
        board = self._board(request, pk) if card_id else None
        return Response(phase4.update_card(
            request.user, card_id or pk, _body(request), board))

    put = patch

    def delete(self, request, pk=None, card_id=None):
        board = self._board(request, pk) if card_id else None
        phase4.delete_card(request.user, card_id or pk, board)
        return Response(status=status.HTTP_204_NO_CONTENT)


class BoardCardCompleteView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None, card_id=None):
        board = phase4._resolve_board(request.user, pk) if card_id else None
        return Response(phase4.complete_card(
            request.user, card_id or pk, board))


class BoardEdgeListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        graph = phase4._board_graph(request.user, board)
        cards_by_id = {c.id: c for c in graph[0]}
        return Response([phase4.edge_payload(
            request.user, edge, graph, cards_by_id) for edge in graph[1]])

    def post(self, request, pk=None):
        board = phase4._resolve_board(request.user, pk)
        return Response(
            phase4.create_edge(request.user, board, _body(request)),
            status=status.HTTP_201_CREATED)


class BoardEdgeDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None, edge_id=None):
        board = phase4._resolve_board(request.user, pk) if edge_id else None
        edge = phase4._resolve_edge(request.user, edge_id or pk, board)
        return Response(phase4.edge_payload(request.user, edge))

    def patch(self, request, pk=None, edge_id=None):
        board = phase4._resolve_board(request.user, pk) if edge_id else None
        return Response(phase4.update_edge(
            request.user, edge_id or pk, _body(request), board))

    put = patch

    def delete(self, request, pk=None, edge_id=None):
        board = phase4._resolve_board(request.user, pk) if edge_id else None
        phase4.delete_edge(request.user, edge_id or pk, board)
        return Response(status=status.HTTP_204_NO_CONTENT)


class BoardEdgeConvertView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None, edge_id=None):
        board = phase4._resolve_board(request.user, pk) if edge_id else None
        return Response(phase4.convert_edge_payload(
            request.user, edge_id or pk, _body(request), board))


# --- 33 estimate bias -------------------------------------------------

class EstimateBiasView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        from_date, to_date = _range(request)
        return Response(phase4.estimate_bias(
            request.user,
            project_id=request.query_params.get("project_id"),
            tag_id=request.query_params.get("tag_id"),
            from_date=from_date, to_date=to_date))


class EstimatePadView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return Response(phase4.estimate_pad(request.user, _body(request)))

    def get(self, request):
        data = {key: request.query_params.get(key) for key in
                ("estimate_minutes", "project_id", "tag_id", "task_id",
                 "force") if request.query_params.get(key)}
        if data.get("estimate_minutes"):
            data["estimate_minutes"] = float(data["estimate_minutes"])
        return Response(phase4.estimate_pad(request.user, data))


# --- 45 habit shrink ---------------------------------------------------

class ShrinkSuggestionsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.shrink_suggestions(
            request.user, _date(request, "date", default=None)))


class ShrinkSuggestionView(APIView):
    permission_classes = [IsAuthenticated]

    def _habit(self, request, pk):
        return registry.resolve(request.user, "habit", pk)

    def get(self, request, pk=None):
        return Response(phase4.shrink_suggestion(
            request.user, self._habit(request, pk),
            _date(request, "date", default=None)))


class ShrinkApplyView(ShrinkSuggestionView):
    def post(self, request, pk=None):
        return Response(phase4.apply_shrink(
            request.user, self._habit(request, pk), _body(request)))


class ShrinkDismissView(ShrinkSuggestionView):
    def post(self, request, pk=None):
        return Response(phase4.dismiss_shrink(
            request.user, self._habit(request, pk), _body(request)))


# --- 54 finance flows --------------------------------------------------

class AgeOfMoneyView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        from_date, to_date = _range(request)
        return Response(phase4.age_of_money(
            request.user, from_date, to_date))


class SankeyView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        from_date, to_date = _range(request)
        return Response(phase4.sankey(request.user, from_date, to_date))


class TreemapView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        from_date, to_date = _range(request)
        return Response(phase4.treemap(
            request.user,
            request.query_params.get("group_by", "project"),
            from_date, to_date))


# --- 59 rules ----------------------------------------------------------

class RuleListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.list_rules(request.user))


class RuleRunAllView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        body = _body(request)
        keys = body.get("rule_keys") or body.get("keys")
        if isinstance(keys, str):
            keys = [k.strip() for k in keys.split(",") if k.strip()]
        day = phase3.parse_date(body.get("date"), default=None)
        return Response(phase4.run_rules(request.user, keys, day))


class RuleRunsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.list_rule_runs(
            request.user, request.query_params.get("rule_key"),
            _int_param(request, "limit", 100)))


class RuleDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, key=None):
        row = phase4._resolve_rule(request.user, key)
        return Response(phase4.rule_payload(request.user, row))

    def patch(self, request, key=None):
        return Response(phase4.update_rule(
            request.user, key, _body(request)))

    put = patch


class RuleToggleView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, key=None):
        return Response(phase4.toggle_rule(
            request.user, key, _body(request)))


class RuleRunOneView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, key=None):
        day = phase3.parse_date(_body(request).get("date"), default=None)
        return Response(phase4.run_rules(request.user, [key], day))


# --- 61 notification intelligence --------------------------------------

class NotificationSettingsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.notification_settings(request.user))

    def patch(self, request):
        return Response(phase4.update_notification_settings(
            request.user, _body(request)))

    put = patch
    post = patch


class DigestView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.digest_preview(
            request.user, _date(request, "date", default=None)))


class DigestGenerateView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        body = _body(request)
        day = phase3.parse_date(body.get("date"), default=None)
        force = body.get("force") in (True, "true", "1")
        return Response(phase4.generate_digest(
            request.user, day, force=force))


# --- 66 correlation + heatmap -------------------------------------------

class DailyCorrelationView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.daily_correlation(
            request.user,
            days=_int_param(request, "days", 90),
            habit_id=request.query_params.get("habit_id"),
            end_day=_date(request, "to", "date", default=None)))


class YearHeatmapView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        year = request.query_params.get("jalali_year") \
            or request.query_params.get("year_jalali") \
            or request.query_params.get("year")
        return Response(phase4.year_heatmap(
            request.user, int(year) if year else None,
            request.query_params.get("metric", "habit_score")))


# --- 67 plan adherence ---------------------------------------------------

class PlanAdherenceView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase4.plan_adherence(
            request.user, _date(request, "date", default=None),
            weeks=_int_param(request, "weeks", 8),
            force=request.query_params.get("force") in ("true", "1")))


class PlanAdherenceSettingsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        row = phase4._settings(request.user)
        return Response({
            "enabled": bool(row.plan_adherence_enabled),
            "plan_adherence_enabled": bool(row.plan_adherence_enabled)})

    def post(self, request):
        return Response(phase4.update_plan_adherence_setting(
            request.user, _body(request)))

    patch = post
    put = post
