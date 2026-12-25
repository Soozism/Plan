"""Analytics API views (BR-07, BR-10). Mounted at /api/v1/analytics/.

  GET /analytics/dashboard/?date=YYYY-MM-DD&timezone=Asia/Tehran
    -> {date, tasks:{due_today[],due_today_count,overdue[],overdue_count,
        completed_today_count,counts_by_status},
        events_today[], time_allocation:{scheduled_minutes,
        tracked_minutes,by_project[]}, projects:{counts_by_status,active[]},
        goals:{counts_by_status,active[]}, habits:{active_count,
        due_today_count,completed_today_count,top_streaks[]},
        finance:{functional_currency,period_start,period_end,
        accounts_by_currency[],cash_flow_by_currency[]},
        notifications:{unread_count}}
    Finance period is month-to-date ending on ``date``.

  GET /analytics/insights/?from=YYYY-MM-DD&to=YYYY-MM-DD
    (defaults: last 30 days ending today; max range 366 days)
    -> {from,to,currency_code,series:[{date,tasks_created,tasks_completed,
        habit_completions,tracked_minutes,income,expenses,net,
        currency_code}], summary:{...}, spending_by_category[],
        projects, goals, habits, finance}
    Series finance is functional-currency only (no invented conversion);
    ``finance.cash_flow_by_currency`` carries every currency.
"""
from datetime import timedelta

from django.utils import timezone
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema
from rest_framework.views import APIView

from modules.analytics.application import services


@extend_schema(responses=OpenApiTypes.OBJECT)
class DashboardView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = services.parse_date(
            request.query_params.get("date"), "date",
            default=timezone.localdate(),
        )
        return Response(
            services.dashboard(
                request.user, day, request.query_params.get("timezone")
            )
        )


@extend_schema(responses=OpenApiTypes.OBJECT)
class InsightsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        today = timezone.localdate()
        end_day = services.parse_date(
            request.query_params.get("to"), "to", default=today
        )
        start_day = services.parse_date(
            request.query_params.get("from"), "from",
            default=end_day - timedelta(days=29),
        )
        return Response(services.insights(request.user, start_day, end_day))


@extend_schema(responses=OpenApiTypes.OBJECT)
class ChartView(APIView):
    """GET /analytics/charts/{cashflow|spend-by-category|spend-by-project|
    spend-by-goal|spend-by-contact|net-worth|age-of-money}/
    ?from=&to=&group_by=day|week|jalali_month (22)."""
    permission_classes = [IsAuthenticated]

    def get(self, request, chart):
        today = timezone.localdate()
        end_day = services.parse_date(
            request.query_params.get("to"), "to", default=today)
        start_day = services.parse_date(
            request.query_params.get("from"), "from",
            default=end_day - timedelta(days=89))
        owner = request.user
        if chart == "cashflow":
            return Response(services.chart_cashflow(
                owner, start_day, end_day,
                request.query_params.get("group_by", "day")))
        if chart in ("spend-by-category", "spend-by-project",
                     "spend-by-goal", "spend-by-contact"):
            return Response(services.chart_spend_by(
                owner, start_day, end_day,
                chart.replace("spend-by-", "")))
        if chart == "net-worth":
            return Response(services.chart_net_worth(
                owner, start_day, end_day))
        if chart == "age-of-money":
            return Response(services.chart_age_of_money(
                owner, start_day, end_day))
        return Response({"error": f"Unknown chart {chart!r}"}, status=404)
