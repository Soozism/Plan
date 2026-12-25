"""Assistant responder boundary.

``get_responder()`` picks a provider from settings:

- ``AI_PROVIDER=local`` (default): :class:`LocalRuleResponder`, which
  answers from the owner's own data (today/overdue tasks, habit
  streaks, finance snapshot, projects/goals, notes search, help).
  No external calls, no keys needed. Replies are in the language of
  the question where patterns cover it (English + Persian keywords).
- ``AI_PROVIDER=openai`` / ``anthropic``: reserved for an LLM provider
  using ``OPENAI_API_KEY`` / ``ANTHROPIC_API_KEY`` env settings. Not
  implemented yet -- selecting one raises ``ResponderUnavailable`` with
  a clear message instead of silently pretending. To plug an LLM in,
  implement ``respond(owner, history, text) -> Reply`` and register it
  in ``_PROVIDERS``; storage/API shapes do not change.

A ``Reply`` is ``{content, data, provider, model}``; ``data`` carries
the structured facts behind the text so the UI can render cards.
"""
from __future__ import annotations

import re
from dataclasses import dataclass, field

from django.conf import settings
from django.utils import timezone


class ResponderUnavailable(Exception):
    pass


@dataclass
class Reply:
    content: str
    data: dict = field(default_factory=dict)
    provider: str = "local"
    model: str = "rule-based-v1"


def get_responder():
    provider = str(getattr(settings, "AI_PROVIDER", "local") or "local").lower()
    if provider == "local":
        return LocalRuleResponder()
    raise ResponderUnavailable(
        f"AI_PROVIDER={provider!r} is not implemented yet; "
        "set AI_PROVIDER=local or implement the provider in "
        "modules/ai/application/responder.py."
    )


def _contains(text: str, *keywords: str) -> bool:
    return any(k in text for k in keywords)


class LocalRuleResponder:
    """Deterministic answers over the owner's real data."""

    provider = "local"
    model = "rule-based-v1"

    def respond(self, owner, history, text: str) -> Reply:
        lowered = (text or "").strip().lower()
        fa = bool(re.search(r"[\u0600-\u06FF]", text or ""))
        # Phase 5 (62): graph questions first -- "what is X related
        # to?" must not be swallowed by the generic project/goal
        # intents just because X's title contains those words.
        if _contains(lowered, "related", "linked", "connected", "graph",
                     "مرتبط", "وابسته", "لینک"):
            return self._with_citations(self._graph(owner, text, fa))
        handlers = [
            (("overdue", "عقب", "سررسید گذشته"), self._overdue),
            (("today", "امروز", "برنامه"), self._today),
            (("habit", "streak", "عادت"), self._habits),
            (("finance", "money", "balance", "spent", "مالی", "پول", "موجودی", "خرج"), self._finance),
            (("project", "پروژه"), self._projects),
            (("goal", "هدف"), self._goals),
            (("note", "یادداشت"), self._notes),
            (("help", "what can you", "کمک", "چه کار"), self._help),
            (("hello", "hi", "سلام"), self._greeting),
        ]
        for keywords, handler in handlers:
            if _contains(lowered, *keywords):
                return self._with_citations(handler(owner, text, fa))
        # A question naming a real entity gets a graph answer with
        # citations instead of the generic fallback.
        found = self._find_entity(owner, text)
        if found is not None:
            return self._with_citations(
                self._graph(owner, text, fa, found=found))
        return self._fallback(owner, text, fa)

    # -- citations (62) ---------------------------------------------------
    def _with_citations(self, reply: Reply) -> Reply:
        """Attach structured citations + [n] footnotes for every real
        entity the answer mentions. Citations already set by a handler
        (graph answers) are kept."""
        citations = reply.data.get("citations")
        if citations is None:
            citations = _extract_citations(reply.data)
            reply.data = {**reply.data, "citations": citations}
        if citations and "[1]" not in reply.content:
            notes = "\n".join(
                f"[{i}] {c['type']}: {c['title']}"
                for i, c in enumerate(citations, 1))
            reply.content = f"{reply.content}\n{notes}"
        return reply

    def _find_entity(self, owner, text):
        """Best title match for a named entity inside the question."""
        from modules.relations.application import registry
        tokens = [t for t in re.split(r"[^\w\u0600-\u06FF]+", text or "")
                  if len(t) >= 3]
        best = None
        for entity_type in registry.PICKER_TYPES + ["area", "budget"]:
            spec = registry.ENTITY_TYPES[entity_type]
            for obj in registry.owned_queryset(owner, entity_type)[:200]:
                title = registry.title_of(entity_type, obj)
                lowered = title.lower()
                if not lowered:
                    continue
                if lowered in (text or "").lower():
                    score = 100 + len(title)
                else:
                    hits = sum(1 for t in tokens if t.lower() in lowered)
                    score = hits * 10 if hits and hits >= max(
                        1, len(lowered.split()) - 1) else 0
                if score and (best is None or score > best[0]):
                    best = (score, entity_type, obj)
        return (best[1], best[2]) if best else None

    def _graph(self, owner, text, fa, found=None) -> Reply:
        from modules.ai.application.agent import citation
        from modules.relations.application import registry
        from modules.relations.application.rollups import rollup_for
        from modules.relations.application.services import links_for_entity
        found = found or self._find_entity(owner, text)
        if found is None:
            return Reply(
                "موجودیت مشخصی در سؤالت پیدا نکردم؛ اسم دقیق تسک/پروژه/"
                "هدف/شخص/یادداشت را بگو تا روابطش را نشان بدهم." if fa else
                "I could not find a named entity in your question; "
                "give me the exact task/project/goal/person/note title "
                "and I will show its links.",
                {"matched_intent": "graph", "citations": []})
        entity_type, obj = found
        links = links_for_entity(owner, entity_type, obj.id)
        rollup = rollup_for(owner, entity_type, obj)
        citations = [citation(entity_type, obj)]
        lines = [f"{registry.title_of(entity_type, obj)} "
                 f"({entity_type}) [1]"]
        for direction in ("outgoing", "incoming"):
            for link in links[direction]:
                other = link["target"] if direction == "outgoing" \
                    else link["source"]
                if not other:
                    continue
                citations.append({**other, "label": other["title"],
                                  "url": f"/{other['type']}s/{other['id']}"})
                arrow = "->" if direction == "outgoing" else "<-"
                lines.append(
                    f"- {link['relation_type']} {arrow} "
                    f"{other['title']} ({other['type']}) "
                    f"[{len(citations)}]")
        if len(lines) == 1:
            lines.append("هیچ رابطه‌ای ثبت نشده." if fa
                         else "No links recorded yet.")
        if rollup:
            lines.append(f"rollup: {rollup}")
        return Reply("\n".join(lines), {
            "matched_intent": "graph", "entity": citations[0],
            "links": links, "rollup": rollup, "citations": citations})

    # -- intents ---------------------------------------------------------
    def _today(self, owner, text, fa) -> Reply:
        from modules.analytics.application.services import dashboard

        data = dashboard(owner, timezone.localdate())
        tasks = data["tasks"]
        lines = []
        header = (
            f"امروز {tasks['due_today_count']} کار سررسید دارد"
            if fa else
            f"You have {tasks['due_today_count']} task(s) due today"
        )
        lines.append(header + (f" و {tasks['overdue_count']} کار عقب‌افتاده." if fa
                               else f" and {tasks['overdue_count']} overdue."))
        for task in tasks["due_today"][:10]:
            lines.append(f"- {task['title']} ({task['priority']})")
        if data["events_today"]:
            lines.append("رویدادهای امروز:" if fa else "Today's events:")
            for event in data["events_today"][:10]:
                lines.append(f"- {event['title']} {event['start']}")
        habits = data["habits"]
        lines.append(
            (f"عادت‌ها: {habits['completed_today_count']} از "
             f"{habits['due_today_count']} انجام شده.")
            if fa else
            (f"Habits: {habits['completed_today_count']} of "
             f"{habits['due_today_count']} due today are done.")
        )
        return Reply("\n".join(lines), {"dashboard": data})

    def _overdue(self, owner, text, fa) -> Reply:
        from modules.planner.infrastructure.models import Task

        overdue = list(
            Task.objects.for_owner(owner)
            .filter(status__in=("inbox", "todo", "in_progress"),
                    due_date__lt=timezone.now())
            .order_by("due_date")[:20]
        )
        if not overdue:
            return Reply(
                "هیچ کار عقب‌افتاده‌ای نداری. 🎉" if fa
                else "No overdue tasks. 🎉",
                {"overdue": []},
            )
        header = (f"{len(overdue)} کار عقب‌افتاده:" if fa
                  else f"{len(overdue)} overdue task(s):")
        lines = [header] + [
            f"- {t.title} (due {t.due_date.date().isoformat()}, {t.priority})"
            for t in overdue
        ]
        return Reply("\n".join(lines), {
            "overdue": [
                {"id": str(t.id), "title": t.title,
                 "due_date": t.due_date.isoformat(), "priority": t.priority}
                for t in overdue
            ]
        })

    def _habits(self, owner, text, fa) -> Reply:
        from modules.habits.infrastructure.models import Habit

        habits = list(
            Habit.objects.for_owner(owner).filter(status="active")
            .order_by("-current_streak")[:10]
        )
        if not habits:
            return Reply("عادت فعالی نداری." if fa else "No active habits.",
                         {"habits": []})
        lines = ["عادت‌های فعال:" if fa else "Active habits:"]
        for habit in habits:
            lines.append(
                f"- {habit.title}: streak {habit.current_streak} "
                f"(best {habit.longest_streak})"
            )
        return Reply("\n".join(lines), {
            "habits": [
                {"id": str(h.id), "title": h.title,
                 "current_streak": h.current_streak,
                 "longest_streak": h.longest_streak}
                for h in habits
            ]
        })

    def _finance(self, owner, text, fa) -> Reply:
        from modules.analytics.application.services import _finance_snapshot

        today = timezone.localdate()
        snapshot = _finance_snapshot(owner, today.replace(day=1), today)
        lines = ["خلاصه مالی این ماه:" if fa else "Finance snapshot (month to date):"]
        for account in snapshot["accounts_by_currency"]:
            lines.append(
                f"- Balance: {account['total_balance']} "
                f"{account['currency_code']} "
                f"({account['account_count']} account(s))"
            )
        for flow in snapshot["cash_flow_by_currency"]:
            lines.append(
                f"- {flow['currency_code']}: income {flow['income']}, "
                f"expenses {flow['expenses']}, net {flow['net']}"
            )
        if len(lines) == 1:
            lines.append("داده مالی ثبت نشده." if fa else "No finance data yet.")
        return Reply("\n".join(lines), {"finance": snapshot})

    def _projects(self, owner, text, fa) -> Reply:
        from modules.analytics.application.services import _project_summary

        summary = _project_summary(owner)
        lines = ["پروژه‌های فعال:" if fa else "Active projects:"]
        for project in summary["active"]:
            lines.append(f"- {project['name']} ({project['status']})")
        if not summary["active"]:
            lines.append("پروژه فعالی نداری." if fa else "No active projects.")
        return Reply("\n".join(lines), {"projects": summary})

    def _goals(self, owner, text, fa) -> Reply:
        from modules.analytics.application.services import _goal_summary

        summary = _goal_summary(owner)
        lines = ["هدف‌های در حال انجام:" if fa else "Goals in progress:"]
        for goal in summary["active"]:
            lines.append(
                f"- {goal['title']}: {goal['progress']['percentage']}% "
                f"({goal['progress']['completed']}/{goal['progress']['total']})"
            )
        if not summary["active"]:
            lines.append("هدفی در حال انجام نیست." if fa
                         else "No goals in progress.")
        return Reply("\n".join(lines), {"goals": summary})

    def _notes(self, owner, text, fa) -> Reply:
        from modules.notes.infrastructure.models import Note

        count = Note.objects.for_owner(owner).filter(
            archived_at__isnull=True
        ).count()
        pinned = list(
            Note.objects.for_owner(owner)
            .filter(is_pinned=True, archived_at__isnull=True)[:10]
        )
        lines = [
            (f"{count} یادداشت داری." if fa else f"You have {count} note(s).")
        ]
        for note in pinned:
            lines.append(f"- 📌 {note.title or '(untitled)'}")
        return Reply("\n".join(lines), {
            "note_count": count,
            "pinned": [{"id": str(n.id), "title": n.title} for n in pinned],
        })

    def _help(self, owner, text, fa) -> Reply:
        content = (
            "می‌توانم درباره کارهای امروز و عقب‌افتاده، عادت‌ها و رکوردها، "
            "خلاصه مالی، پروژه‌ها، هدف‌ها و یادداشت‌هایت از داده‌های واقعی "
            "خودت جواب بدهم. مثلاً بپرس: «امروز چه کارهایی دارم؟»"
            if fa else
            "I answer from your own data: today's and overdue tasks, habit "
            "streaks, finance snapshot, projects, goals and notes. "
            "Try: \"What do I have today?\""
        )
        return Reply(content, {"capabilities": [
            "today", "overdue", "habits", "finance",
            "projects", "goals", "notes",
        ]})

    def _greeting(self, owner, text, fa) -> Reply:
        name = (owner.first_name or "").strip()
        if fa:
            content = f"سلام{' ' + name if name else ''}! درباره امروز، کارها، عادت‌ها یا مالی بپرس."
        else:
            content = (
                f"Hello{' ' + name if name else ''}! Ask me about today, "
                "tasks, habits or finance."
            )
        return Reply(content, {})

    def _fallback(self, owner, text, fa) -> Reply:
        # Honest boundary: no LLM is configured, so say what is covered
        # instead of fabricating a general answer.
        content = (
            "برای این سؤال پاسخ آماده‌ای ندارم؛ فعلاً فقط از داده‌های خودت "
            "درباره امروز، کارهای عقب‌افتاده، عادت‌ها، مالی، پروژه‌ها، "
            "هدف‌ها و یادداشت‌ها جواب می‌دهم."
            if fa else
            "I don't have a prepared answer for that yet. For now I answer "
            "from your own data about today, overdue tasks, habits, "
            "finance, projects, goals and notes."
        )
        return Reply(content, {"matched_intent": None})


_CITATION_KEYS = {
    "overdue": "task", "due_today": "task", "events_today": "event",
    "habits": "habit", "pinned": "note", "top_streaks": "habit",
}


def _extract_citations(data: dict) -> list:
    """Collect {type,id,title,url} refs from a handler's structured
    data (dashboard / overdue / habits / projects / goals / notes)."""
    found, seen = [], set()

    def add(entity_type, item):
        if not isinstance(item, dict) or not item.get("id"):
            return
        title = item.get("title") or item.get("name") or ""
        key = (entity_type, str(item["id"]))
        if key in seen or not title:
            return
        seen.add(key)
        found.append({"type": entity_type, "entity_type": entity_type,
                      "id": str(item["id"]), "entity_id": str(item["id"]),
                      "title": title, "label": title,
                      "url": f"/{entity_type}s/{item['id']}"})

    def walk(node, key_hint=None):
        if isinstance(node, dict):
            if key_hint in ("projects", "goals") and isinstance(
                    node.get("active"), list):
                entity = "project" if key_hint == "projects" else "goal"
                for item in node["active"]:
                    add(entity, item)
            for key, value in node.items():
                if key in _CITATION_KEYS and isinstance(value, list):
                    for item in value:
                        add(_CITATION_KEYS[key], item)
                else:
                    walk(value, key)
        elif isinstance(node, list):
            for item in node:
                walk(item, key_hint)

    walk(data or {})
    return found[:20]
