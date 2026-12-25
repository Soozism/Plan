"""Phase-3 API views (features 18-20, 23, 26, 27, 29-32, 34, 37,
41, 42, 48-53, 58, 63). Mounted under each module's prefix; see
README "Phase 3" for the contract. All paths relative to /api/v1.
"""
from datetime import timedelta
from decimal import Decimal

from django.apps import apps
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from modules.relations.application import (
    phase3, phase3_capture, phase3_finance, registry)
from shared.domain.exceptions import NotFoundError, ValidationError


def _m(app, name):
    return apps.get_model(app, name)


def _date(request, *names, default=None):
    for name in names or ("date",):
        value = request.query_params.get(name)
        if value:
            return phase3.parse_date(
                value, jalali=name.startswith("jalali"))
    jalali = request.query_params.get("jalali")
    if jalali:
        return phase3.parse_date(jalali, jalali=True)
    return default


def _body(request):
    return request.data if isinstance(request.data, dict) else {}


class GanttView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        types = request.query_params.get("types") or \
            request.query_params.get("type")
        types = [t.strip() for t in types.split(",")] if types else None
        return Response(phase3.gantt(
            request.user, _date(request, "from", "from_date"),
            _date(request, "to", "to_date"), types))


class GanttShiftView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return Response(phase3.gantt_shift(request.user, _body(request)))


class HourlyCalendarView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        anchor = _date(request, "date", "from", "from_date",
                       default=timezone.localdate())
        if request.query_params.get("week") in ("true", "1"):
            from shared.utilities.jalali import week_start_saturday
            anchor = week_start_saturday(anchor)
            days = 7
        else:
            days = int(request.query_params.get("days") or 7)
        return Response(phase3.hourly_calendar(request.user, anchor, days))


class TimeBlockConflictsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        tz = phase3.scheduling_tz(request.user)
        start = phase3.parse_datetime(request.query_params.get("start"), tz)
        end = phase3.parse_datetime(request.query_params.get("end"), tz)
        if not start or not end:
            raise ValidationError("start and end query params are required")
        conflicts = phase3.conflicts_for(
            request.user, start, end,
            exclude_block_id=request.query_params.get("exclude_id"))
        day = start.astimezone(tz).date()
        return Response({"start": start.isoformat(), "end": end.isoformat(),
                         "conflicts": conflicts,
                         "has_conflicts": bool(conflicts),
                         "capacity": phase3.day_capacity(request.user, day)})


class TimeBlockMoveView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        return Response(phase3.move_block(request.user, pk, _body(request)))


class WorkloadView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.workload(
            request.user, _date(request, "date", default=None)))


class WeeklyCycleView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.weekly_cycle(
            request.user, _date(request, "date", default=None)))


class WeeklyRolloverView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        anchor = phase3.parse_date(_body(request).get("date"), default=None)
        return Response(phase3.weekly_cycle(
            request.user, anchor, rollover=True))


class RitualsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = _date(request, "date", default=timezone.localdate())
        return Response(phase3.ritual_status(request.user, day))


class MorningRitualView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = _date(request, "date", default=timezone.localdate())
        return Response(phase3.ritual_status(request.user, day))

    def post(self, request):
        return Response(phase3.morning_plan(request.user, _body(request)))


class EveningRitualView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = _date(request, "date", default=timezone.localdate())
        return Response(phase3.ritual_status(request.user, day))

    def post(self, request):
        return Response(phase3.evening_shutdown(
            request.user, _body(request)))


class AutoScheduleView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return Response(phase3.auto_schedule(request.user, _body(request)))


class DeadlineRisksView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.deadline_risks(
            request.user, _date(request, "date", default=None)))


class GoalTreeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.goal_tree(request.user))


class GraphView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        entity_type = request.query_params.get("entity_type") or \
            request.query_params.get("type")
        entity_id = request.query_params.get("entity_id") or \
            request.query_params.get("id")
        if not entity_type or not entity_id:
            raise ValidationError("entity_type and entity_id are required")
        depth = int(request.query_params.get("depth") or 2)
        return Response(phase3.local_graph(
            request.user, entity_type, entity_id, depth))


class OrphansGraphView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.orphans_graph(
            request.user, _date(request, "date", default=None)))


class DailyPageView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        day = _date(request, "date", default=timezone.localdate())
        return Response(phase3.daily_page(request.user, day))

    def put(self, request):
        return self._update(request)

    def patch(self, request):
        return self._update(request)

    def post(self, request):
        return self._update(request)

    def _update(self, request):
        data = _body(request)
        day = phase3.parse_date(data.get("date"),
                                jalali=bool(data.get("jalali_date")),
                                default=None) or _date(
            request, "date", default=timezone.localdate())
        return Response(phase3.update_daily_page(request.user, day, data))


class AreaBalanceView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.area_balance(
            request.user,
            request.query_params.get("jalali_year")
            or request.query_params.get("year"),
            request.query_params.get("jalali_month")
            or request.query_params.get("month")))


# --- recurring tasks / occurrences (34) ---------------------------------------

class RecurringTaskListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        RecurringTask = _m("planner", "RecurringTask")
        rows = RecurringTask.objects.filter(
            owner=request.user, is_deleted=False)
        if request.query_params.get("is_active") in ("true", "1"):
            rows = rows.filter(is_active=True)
        area_id = (request.query_params.get("area_id")
                   or request.query_params.get("area"))
        if area_id:
            rows = rows.filter(area_id=area_id)
        return Response([phase3.recurring_task_payload(request.user, r)
                         for r in rows])

    def post(self, request):
        RecurringTask = _m("planner", "RecurringTask")
        data = _body(request)
        if not (data.get("title") or "").strip():
            raise ValidationError("title is required")
        frequency = data.get("frequency") or "weekly"
        if frequency not in ("daily", "weekly", "monthly", "yearly"):
            raise ValidationError(f"Unknown frequency: {frequency}")
        start = phase3.parse_date(
            data.get("start_date") or data.get("date"),
            default=timezone.localdate())
        time_of_day = None
        if data.get("time_of_day"):
            parts = str(data["time_of_day"]).split(":")
            from datetime import time as _time
            time_of_day = _time(int(parts[0]),
                                int(parts[1]) if len(parts) > 1 else 0)
        template = RecurringTask.objects.create(
            owner=request.user, title=data["title"].strip(),
            description=data.get("description") or "",
            frequency=frequency, interval=int(data.get("interval") or 1),
            weekdays=data.get("weekdays") or [],
            month_day=data.get("month_day"), start_date=start,
            end_date=phase3.parse_date(data.get("end_date")),
            time_of_day=time_of_day,
            duration_minutes=int(data.get("duration_minutes") or 60),
            priority=data.get("priority") or "medium",
            project_id=data.get("project_id"),
            goal_id=data.get("goal_id"),
            is_active=data.get("is_active", True))
        result = phase3.recurring_task_payload(request.user, template)
        if data.get("generate"):
            result["generation"] = phase3.generate_recurring_tasks(
                request.user, start,
                start + timedelta(days=int(data.get("generate_days") or 30)),
                template)
        return Response(result, status=status.HTTP_201_CREATED)


class RecurringTaskDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def _get(self, request, pk):
        RecurringTask = _m("planner", "RecurringTask")
        template = RecurringTask.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if template is None:
            raise NotFoundError("recurring task not found")
        return template

    def get(self, request, pk=None):
        return Response(phase3.recurring_task_payload(
            request.user, self._get(request, pk)))

    def patch(self, request, pk=None):
        template = self._get(request, pk)
        data = _body(request)
        changed = []
        for field in ("title", "description", "frequency", "interval",
                      "weekdays", "month_day", "duration_minutes",
                      "priority", "is_active"):
            if field in data:
                setattr(template, field, data[field])
                changed.append(field)
        for field in ("start_date", "end_date"):
            if field in data:
                setattr(template, field, phase3.parse_date(data[field]))
                changed.append(field)
        template.save(update_fields=changed + ["updated_at"])
        return Response(phase3.recurring_task_payload(request.user, template))

    def delete(self, request, pk=None):
        template = self._get(request, pk)
        template.is_deleted = True
        template.deleted_at = timezone.now()
        template.save(update_fields=["is_deleted", "deleted_at",
                                     "updated_at"])
        return Response(status=status.HTTP_204_NO_CONTENT)


class RecurringGenerateView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        data = _body(request)
        template = None
        if pk:
            template = RecurringTaskDetailView()._get(request, pk)
        from_day = phase3.parse_date(data.get("from_date") or
                                     data.get("from"), default=None)
        to_day = phase3.parse_date(data.get("to_date") or data.get("to"),
                                   default=None)
        return Response(phase3.generate_recurring_tasks(
            request.user, from_day, to_day, template))


class RecurringOccurrencesView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        template = RecurringTaskDetailView()._get(request, pk)
        today = timezone.localdate()
        from_day = _date(request, "from", "from_date", default=today)
        to_day = _date(request, "to", "to_date",
                       default=today + timedelta(days=90))
        OccurrenceStatus = _m("planner", "OccurrenceStatus")
        statuses = {r.occurrence_date: r for r in
                    OccurrenceStatus.objects.filter(
                        owner=request.user, source_type="recurring_task",
                        source_id=template.id, is_deleted=False)}
        occurrences = []
        for day in phase3.recurring_occurrence_dates(
                template, from_day, to_day):
            row = statuses.get(day)
            occurrences.append({
                "source_type": "recurring_task",
                "source_id": str(template.id), "title": template.title,
                "occurrence_date": day.isoformat(), "date": day.isoformat(),
                "jalali": phase3.jalali_dict(day),
                "status": row.status if row else "pending",
                "task_id": str(row.task_id) if row and row.task_id else None,
                "occurrence_id": str(row.id) if row else None})
        return Response({"recurring_task_id": str(template.id),
                         "title": template.title,
                         "from_date": from_day.isoformat(),
                         "to_date": to_day.isoformat(),
                         "occurrences": occurrences,
                         "count": len(occurrences)})


class OccurrenceStatusView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return Response(phase3.set_occurrence_status(
            request.user, _body(request)))


class CalendarOccurrencesView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        CalendarEvent = _m("planner", "CalendarEvent")
        event = CalendarEvent.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if event is None:
            raise NotFoundError("calendar event not found")
        today = timezone.localdate()
        from_day = _date(request, "from", "from_date", default=today)
        to_day = _date(request, "to", "to_date",
                       default=today + timedelta(days=90))
        return Response(phase3.calendar_occurrences(
            request.user, event, from_day, to_day))


# --- check-ins / KPI (37, 41, 42) ----------------------------------------------

class ProjectHealthView(APIView):
    permission_classes = [IsAuthenticated]

    def _project(self, request, pk):
        return registry.resolve(request.user, "project", pk)

    def get(self, request, pk=None):
        return Response(phase3.project_health_series(
            request.user, self._project(request, pk)))

    def post(self, request, pk=None):
        project = self._project(request, pk)
        row = phase3.upsert_project_health(
            request.user, project, _body(request))
        result = phase3.project_health_series(request.user, project)
        result["check_in"] = phase3.project_health_payload(row)
        return Response(result, status=status.HTTP_201_CREATED)


class KRCheckInView(APIView):
    permission_classes = [IsAuthenticated]

    def _kr(self, request, pk):
        return registry.resolve(request.user, "key_result", pk)

    def get(self, request, pk=None):
        kr = self._kr(request, pk)
        series = phase3.kr_confidence_series(request.user, kr)
        return Response({"key_result_id": str(kr.id), "title": kr.title,
                         "check_ins": series, "series": series,
                         "confidence_series": series,
                         "sparkline": [s["confidence"] for s in series],
                         "latest": series[-1] if series else None})

    def post(self, request, pk=None):
        kr = self._kr(request, pk)
        row = phase3.upsert_kr_checkin(request.user, kr, _body(request))
        series = phase3.kr_confidence_series(request.user, kr)
        return Response({"key_result_id": str(kr.id),
                         "check_in": phase3.kr_checkin_payload(row),
                         "check_ins": series, "series": series,
                         "confidence_series": series,
                         "sparkline": [s["confidence"] for s in series]},
                        status=status.HTTP_201_CREATED)


class KPIListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        StandingKPI = _m("goals", "StandingKPI")
        rows = StandingKPI.objects.filter(
            owner=request.user, is_deleted=False)
        if request.query_params.get("area_id"):
            rows = rows.filter(area_id=request.query_params["area_id"])
        return Response([phase3.kpi_payload(request.user, r) for r in rows])

    def post(self, request):
        StandingKPI = _m("goals", "StandingKPI")
        data = _body(request)
        if not (data.get("name") or "").strip():
            raise ValidationError("name is required")
        area = registry.resolve(request.user, "area", data["area_id"]) \
            if data.get("area_id") else None
        kpi = StandingKPI.objects.create(
            owner=request.user, area=area, name=data["name"].strip(),
            unit=data.get("unit") or "",
            target_value=Decimal(str(data["target_value"]))
            if data.get("target_value") is not None else None,
            direction=data.get("direction") or "higher_better",
            source_type=data.get("source_type") or "manual",
            source_id=data.get("source_id"),
            sort_order=int(data.get("sort_order") or 0))
        if data.get("value") is not None:
            self._reading(request, kpi, data)
        return Response(phase3.kpi_payload(request.user, kpi),
                        status=status.HTTP_201_CREATED)

    def _reading(self, request, kpi, data):
        KPIReading = _m("goals", "KPIReading")
        day = phase3.parse_date(data.get("date"),
                                default=timezone.localdate())
        KPIReading.objects.update_or_create(
            owner=request.user, kpi=kpi, date=day,
            defaults={"value": Decimal(str(data["value"])),
                      "note": data.get("note") or "",
                      "is_deleted": False, "deleted_at": None})


class KPIDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def _get(self, request, pk):
        StandingKPI = _m("goals", "StandingKPI")
        kpi = StandingKPI.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if kpi is None:
            raise NotFoundError("kpi not found")
        return kpi

    def get(self, request, pk=None):
        return Response(phase3.kpi_payload(
            request.user, self._get(request, pk)))

    def patch(self, request, pk=None):
        kpi = self._get(request, pk)
        data = _body(request)
        changed = []
        for field in ("name", "unit", "direction", "source_type",
                      "source_id", "is_active", "sort_order", "area_id"):
            if field in data:
                setattr(kpi, field, data[field])
                changed.append(field)
        if "target_value" in data:
            kpi.target_value = Decimal(str(data["target_value"])) \
                if data["target_value"] is not None else None
            changed.append("target_value")
        kpi.save(update_fields=changed + ["updated_at"])
        return Response(phase3.kpi_payload(request.user, kpi))

    def delete(self, request, pk=None):
        kpi = self._get(request, pk)
        kpi.is_deleted = True
        kpi.deleted_at = timezone.now()
        kpi.save(update_fields=["is_deleted", "deleted_at", "updated_at"])
        return Response(status=status.HTTP_204_NO_CONTENT)


class KPIReadingView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        kpi = KPIDetailView()._get(request, pk)
        data = _body(request)
        if data.get("value") is None:
            raise ValidationError("value is required")
        KPIListView()._reading(request, kpi, data)
        return Response(phase3.kpi_payload(request.user, kpi),
                        status=status.HTTP_201_CREATED)


# --- people (48, 49) ------------------------------------------------------------

class PersonEventsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        days = int(request.query_params.get("days") or 90)
        return Response(phase3.person_events(
            request.user, days, _date(request, "date", default=None)))


class ContactPersonEventsView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk=None):
        contact = registry.resolve(request.user, "contact", pk)
        result = phase3.person_events(request.user, 366)
        events = [e for e in result["events"]
                  if e["contact_id"] == str(contact.id)]
        return Response({"contact_id": str(contact.id),
                         "birthday": phase3.birthday_info(contact),
                         "events": events, "count": len(events)})

    def post(self, request, pk=None):
        contact = registry.resolve(request.user, "contact", pk)
        return Response(phase3.create_person_event(
            request.user, contact, _body(request)),
            status=status.HTTP_201_CREATED)


class ContactGroupMembersView(APIView):
    """Bulk group membership for the groups UI (49); single add/remove
    already exist as contact-groups/{id}/add_contact|remove_contact/."""
    permission_classes = [IsAuthenticated]

    def _group(self, request, pk):
        ContactGroup = _m("people", "ContactGroup")
        group = ContactGroup.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if group is None:
            raise NotFoundError("contact group not found")
        return group

    def _payload(self, request, group):
        ContactGroupMember = _m("people", "ContactGroupMember")
        members = []
        for member in ContactGroupMember.objects.filter(
                owner=request.user, group=group, is_deleted=False,
                contact__is_deleted=False).select_related("contact"):
            members.append({
                "member_id": str(member.id),
                **registry.ref_of("contact", member.contact)})
        return {"group_id": str(group.id), "name": group.name,
                "members": members, "member_count": len(members),
                "contact_ids": [m["id"] for m in members]}

    def get(self, request, pk=None):
        return Response(self._payload(request, self._group(request, pk)))

    def post(self, request, pk=None):
        group = self._group(request, pk)
        data = _body(request)
        contact_ids = data.get("contact_ids") or (
            [data["contact_id"]] if data.get("contact_id") else [])
        if not contact_ids:
            raise ValidationError("contact_ids is required")
        ContactGroupMember = _m("people", "ContactGroupMember")
        for contact_id in contact_ids:
            contact = registry.resolve(request.user, "contact", contact_id)
            ContactGroupMember.objects.update_or_create(
                owner=request.user, group=group, contact=contact,
                defaults={"is_deleted": False, "deleted_at": None})
        return Response(self._payload(request, group),
                        status=status.HTTP_201_CREATED)

    def delete(self, request, pk=None):
        group = self._group(request, pk)
        data = _body(request)
        contact_ids = data.get("contact_ids") or (
            [data["contact_id"]] if data.get("contact_id") else
            request.query_params.getlist("contact_id"))
        ContactGroupMember = _m("people", "ContactGroupMember")
        ContactGroupMember.objects.filter(
            owner=request.user, group=group,
            contact_id__in=contact_ids).update(
            is_deleted=True, deleted_at=timezone.now())
        return Response(self._payload(request, group))


class PeopleNetworkView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3.people_network(request.user))


# --- finance envelopes (50-53) --------------------------------------------------

class ZeroBasedView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response(phase3_finance.zero_based(
            request.user, _date(request, "date", default=None)))


class AllocationView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        return Response(phase3_finance.allocate(
            request.user, _body(request)), status=status.HTTP_201_CREATED)


class EnvelopeListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        Envelope = _m("finance", "Envelope")
        rows = Envelope.objects.filter(owner=request.user, is_deleted=False)
        if request.query_params.get("kind"):
            rows = rows.filter(kind=request.query_params["kind"])
        if request.query_params.get("is_active") in ("true", "1"):
            rows = rows.filter(is_active=True)
        return Response([phase3_finance.envelope_payload(request.user, e)
                         for e in rows])

    def post(self, request):
        _, payload = phase3_finance.create_envelope(
            request.user, _body(request))
        return Response(payload, status=status.HTTP_201_CREATED)


class EnvelopeDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def _get(self, request, pk):
        return phase3_finance._resolve_envelope(request.user, pk)

    def get(self, request, pk=None):
        envelope = self._get(request, pk)
        payload = phase3_finance.envelope_payload(request.user, envelope)
        EnvelopeEntry = _m("finance", "EnvelopeEntry")
        payload["entries"] = [{
            "id": str(e.id), "kind": e.kind,
            "amount": phase3._money(e.amount), "date": e.date.isoformat(),
            "jalali": phase3.jalali_dict(e.date), "note": e.note,
            "transaction_id": str(e.transaction_id)
            if e.transaction_id else None}
            for e in EnvelopeEntry.objects.filter(
                owner=request.user, envelope=envelope, is_deleted=False)[:100]]
        return Response(payload)

    def patch(self, request, pk=None):
        envelope = self._get(request, pk)
        data = _body(request)
        changed = []
        for field in ("name", "kind", "is_active", "sort_order",
                      "currency_code"):
            if field in data:
                setattr(envelope, field, data[field])
                changed.append(field)
        for field in ("target_amount", "refill_amount"):
            if field in data:
                setattr(envelope, field, Decimal(str(data[field]))
                        if data[field] is not None else None)
                changed.append(field)
        if "monthly_share" in data:
            envelope.monthly_share_override = Decimal(
                str(data["monthly_share"])) \
                if data["monthly_share"] is not None else None
            changed.append("monthly_share_override")
        if "save_by_date" in data:
            envelope.save_by_date = phase3.parse_date(data["save_by_date"])
            changed.append("save_by_date")
        if "area" in data and "area_id" not in data:
            data["area_id"] = data["area"]
        for field, entity_type in (("area_id", "area"),
                                   ("goal_id", "goal"),
                                   ("key_result_id", "key_result"),
                                   ("category_id", "finance_category")):
            if field in data:
                # Owner validation: another user's area/goal/... is 404,
                # never silently attached.
                value = data[field]
                if value:
                    from modules.relations.application import registry
                    registry.resolve(request.user, entity_type, value)
                setattr(envelope, field, value or None)
                changed.append(field)
        envelope.save(update_fields=changed + ["updated_at"])
        return Response(phase3_finance.envelope_payload(
            request.user, envelope))

    def delete(self, request, pk=None):
        envelope = self._get(request, pk)
        envelope.is_deleted = True
        envelope.deleted_at = timezone.now()
        envelope.save(update_fields=["is_deleted", "deleted_at",
                                     "updated_at"])
        return Response(status=status.HTTP_204_NO_CONTENT)


class EnvelopeActionView(APIView):
    permission_classes = [IsAuthenticated]
    action = None

    def post(self, request, pk=None):
        envelope = phase3_finance._resolve_envelope(request.user, pk)
        data = _body(request)
        if self.action == "allocate":
            data = {**data, "allocations": [{
                "envelope_id": str(envelope.id),
                "amount": data.get("amount")}]}
            return Response(phase3_finance.allocate(request.user, data),
                            status=status.HTTP_201_CREATED)
        if self.action == "spend":
            return Response(phase3_finance.envelope_spend(
                request.user, envelope, data),
                status=status.HTTP_201_CREATED)
        if self.action == "cover":
            return Response(phase3_finance.envelope_cover(
                request.user, envelope, data),
                status=status.HTTP_201_CREATED)
        if self.action == "funding-task":
            task, created = phase3_finance.funding_task(
                request.user, envelope,
                phase3.parse_date(data.get("date"), default=None),
                force=bool(data.get("force")))
            return Response({
                "envelope": phase3_finance.envelope_payload(
                    request.user, envelope),
                "funding_task": {"id": str(task.id), "title": task.title,
                                 "due_date": phase3._iso(task.due_date),
                                 "created": created} if task else None},
                status=status.HTTP_201_CREATED if created
                else status.HTTP_200_OK)
        raise ValidationError(f"Unknown envelope action: {self.action}")


# --- note convert + capture (58, 63) --------------------------------------------

class NoteConvertView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        note = registry.resolve(request.user, "note", pk)
        return Response(phase3_capture.convert_note(
            request.user, note, _body(request)),
            status=status.HTTP_201_CREATED)


class CaptureListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        CaptureItem = _m("core", "CaptureItem")
        rows = CaptureItem.objects.filter(
            owner=request.user, is_deleted=False)
        status_filter = request.query_params.get("status")
        if status_filter:
            rows = rows.filter(status=status_filter)
        return Response([phase3_capture.capture_payload(r)
                         for r in rows[:200]])

    def post(self, request):
        item = phase3_capture.create_capture(request.user, _body(request))
        return Response(phase3_capture.capture_payload(item),
                        status=status.HTTP_201_CREATED)


class CaptureInboxView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        CaptureItem = _m("core", "CaptureItem")
        rows = CaptureItem.objects.filter(
            owner=request.user, is_deleted=False, status="inbox")
        items = [phase3_capture.capture_payload(r) for r in rows[:200]]
        return Response({"items": items, "count": len(items),
                         "rules": phase3_capture.CLASSIFICATION_RULES})


class CaptureRulesView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response({"rules": phase3_capture.CLASSIFICATION_RULES})


class CaptureTriageView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk=None):
        CaptureItem = _m("core", "CaptureItem")
        item = CaptureItem.objects.filter(
            owner=request.user, id=pk, is_deleted=False).first()
        if item is None:
            raise NotFoundError("capture item not found")
        return Response(phase3_capture.triage_capture(
            request.user, item, _body(request)))
