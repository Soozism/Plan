"""Tests for habits module."""
import pytest
from datetime import date, timedelta, time
from decimal import Decimal
from django.utils import timezone
from modules.habits.infrastructure.models import Habit, HabitCompletionRecord
from modules.habits.domain.enums import (
    HabitFrequency,
    HabitScheduleType,
    HabitGoalType,
    CompletionStatus,
)
from shared.domain.enums import HabitStatus
from modules.habits.application.services import HabitService
from modules.habits.application.commands import *
from modules.habits.application.queries import *
from modules.habits.domain.exceptions import (
    HabitNotFoundError,
    HabitStatusError,
    HabitScheduleError,
    HabitCompletionError,
    DuplicateCompletionError,
    HabitNotDueError,
)


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpass123",
    )


class TestHabitModel:
    """Test Habit model."""

    def test_create_habit(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Exercise Daily",
            description="30 minutes of exercise",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )
        assert habit.id is not None
        assert habit.title == "Exercise Daily"
        assert habit.status == HabitStatus.ACTIVE.value
        assert habit.schedule_type == HabitScheduleType.DAILY.value

    def test_create_weekly_habit(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Weekly Review",
            schedule_type=HabitScheduleType.WEEKLY.value,
            weekdays=[0, 2, 4],  # Mon, Wed, Fri
        )
        assert habit.weekdays == [0, 2, 4]

    def test_create_monthly_habit(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Monthly Budget Review",
            schedule_type=HabitScheduleType.MONTHLY.value,
            month_days=[1, 15],
        )
        assert habit.month_days == [1, 15]

    def test_habit_activate(self, user):
        habit = Habit.objects.create(owner=user, title="Test", status=HabitStatus.PAUSED.value)
        habit.activate()
        habit.refresh_from_db()
        assert habit.status == HabitStatus.ACTIVE.value

    def test_habit_pause(self, user):
        habit = Habit.objects.create(owner=user, title="Test")
        habit.pause()
        habit.refresh_from_db()
        assert habit.status == HabitStatus.PAUSED.value

    def test_habit_archive(self, user):
        habit = Habit.objects.create(owner=user, title="Test")
        habit.archive()
        habit.refresh_from_db()
        assert habit.status == HabitStatus.ARCHIVED.value
        assert habit.archived_at is not None

    def test_habit_unarchive(self, user):
        habit = Habit.objects.create(owner=user, title="Test", status=HabitStatus.ARCHIVED.value)
        habit.unarchive()
        habit.refresh_from_db()
        assert habit.status == HabitStatus.ACTIVE.value
        assert habit.archived_at is None

    def test_habit_is_due_today_daily(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Daily Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )
        assert habit.is_due_today() is True

    def test_habit_is_due_today_weekly(self, user):
        today_weekday = date.today().weekday()
        habit = Habit.objects.create(
            owner=user,
            title="Weekly Habit",
            schedule_type=HabitScheduleType.WEEKLY.value,
            weekdays=[today_weekday],
            start_date=date.today() - timedelta(days=today_weekday),
        )
        assert habit.is_due_today() is True

        # Not due on other days
        habit.weekdays = [(today_weekday + 1) % 7]
        habit.save()
        assert habit.is_due_today() is False

    def test_habit_is_due_today_monthly(self, user):
        today_day = date.today().day
        habit = Habit.objects.create(
            owner=user,
            title="Monthly Habit",
            schedule_type=HabitScheduleType.MONTHLY.value,
            month_days=[today_day],
            start_date=date.today().replace(day=1),
        )
        assert habit.is_due_today() is True

    def test_habit_not_due_before_start(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Future Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() + timedelta(days=1),
        )
        assert habit.is_due_today() is False

    def test_habit_not_due_after_end(self, user):
        habit = Habit.objects.create(
            owner=user,
            title="Ended Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=10),
            end_date=date.today() - timedelta(days=1),
        )
        assert habit.is_due_today() is False


class TestHabitCompletionRecordModel:
    """Test HabitCompletionRecord model."""

    def test_create_completion_record(self, user):
        habit = Habit.objects.create(owner=user, title="Test Habit")
        record = HabitCompletionRecord.objects.create(
            owner=user,
            habit=habit,
            completion_date=date.today(),
            status=CompletionStatus.COMPLETED.value,
        )
        assert record.id is not None
        assert record.status == CompletionStatus.COMPLETED.value

    def test_mark_completed(self, user):
        habit = Habit.objects.create(owner=user, title="Test Habit")
        record = HabitCompletionRecord.objects.create(
            owner=user,
            habit=habit,
            completion_date=date.today(),
            status=CompletionStatus.PENDING.value,
        )
        record.mark_completed()
        record.refresh_from_db()
        assert record.status == CompletionStatus.COMPLETED.value
        assert record.completed_at is not None


class TestHabitService:
    """Test HabitService."""

    def test_create_daily_habit(self, user):
        service = HabitService()
        command = CreateHabitCommand(
            owner_id=user.id,
            title="Daily Exercise",
            schedule_type=HabitScheduleType.DAILY,
            start_date=date.today(),
        )
        habit = service.create_habit(command)
        assert habit.title == "Daily Exercise"
        assert habit.schedule.schedule_type == HabitScheduleType.DAILY.value
        assert habit.status == HabitStatus.ACTIVE.value

    def test_create_weekly_habit(self, user):
        service = HabitService()
        command = CreateHabitCommand(
            owner_id=user.id,
            title="Weekly Review",
            schedule_type=HabitScheduleType.WEEKLY,
            weekdays=[0, 2, 4],  # Mon, Wed, Fri
            start_date=date.today(),
        )
        habit = service.create_habit(command)
        assert habit.schedule.weekdays == [0, 2, 4]

    def test_create_monthly_habit(self, user):
        service = HabitService()
        command = CreateHabitCommand(
            owner_id=user.id,
            title="Monthly Review",
            schedule_type=HabitScheduleType.MONTHLY,
            month_days=[1, 15],
            start_date=date.today().replace(day=1),
        )
        habit = service.create_habit(command)
        assert habit.schedule.month_days == [1, 15]

    def test_create_habit_with_goal(self, user):
        service = HabitService()
        command = CreateHabitCommand(
            owner_id=user.id,
            title="Exercise Goal",
            schedule_type=HabitScheduleType.DAILY,
            goal_type=HabitGoalType.STREAK,
            goal_target_value=30,
            start_date=date.today(),
        )
        habit = service.create_habit(command)
        assert habit.goal is not None
        assert habit.goal.goal_type == HabitGoalType.STREAK.value
        assert habit.goal.target_value == 30

    def test_create_habit_invalid_weekly(self, user):
        service = HabitService()
        command = CreateHabitCommand(
            owner_id=user.id,
            title="Invalid Weekly",
            schedule_type=HabitScheduleType.WEEKLY,
            weekdays=[],  # No weekdays
            start_date=date.today(),
        )
        with pytest.raises(HabitScheduleError):
            service.create_habit(command)

    def test_complete_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Test Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )

        command = CompleteHabitCommand(
            habit_id=habit.id,
            owner_id=user.id,
            completion_date=date.today(),
        )
        completion = service.complete_habit(command)
        assert completion.status == CompletionStatus.COMPLETED.value
        assert completion.completion_date == date.today()

    def test_complete_habit_duplicate(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Test Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )

        command = CompleteHabitCommand(
            habit_id=habit.id,
            owner_id=user.id,
            completion_date=date.today(),
        )
        service.complete_habit(command)

        # Try to complete again
        with pytest.raises(DuplicateCompletionError):
            service.complete_habit(command)

    def test_skip_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Test Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )

        command = SkipHabitCommand(
            habit_id=habit.id,
            owner_id=user.id,
            completion_date=date.today(),
        )
        completion = service.skip_habit(command)
        assert completion.status == CompletionStatus.SKIPPED.value

    def test_activate_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(owner=user, title="Test", status=HabitStatus.PAUSED.value)
        command = ActivateHabitCommand(habit_id=habit.id, owner_id=user.id)
        activated = service.activate_habit(command)
        assert activated.status == HabitStatus.ACTIVE

    def test_pause_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(owner=user, title="Test")
        command = PauseHabitCommand(habit_id=habit.id, owner_id=user.id)
        paused = service.pause_habit(command)
        assert paused.status == HabitStatus.PAUSED

    def test_archive_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(owner=user, title="Test")
        command = ArchiveHabitCommand(habit_id=habit.id, owner_id=user.id)
        archived = service.archive_habit(command)
        assert archived.status == HabitStatus.ARCHIVED
        assert archived.archived_at is not None

    def test_unarchive_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(owner=user, title="Test", status=HabitStatus.ARCHIVED.value)
        command = UnarchiveHabitCommand(habit_id=habit.id, owner_id=user.id)
        unarchived = service.unarchive_habit(command)
        assert unarchived.status == HabitStatus.ACTIVE
        assert unarchived.archived_at is None

    def test_delete_habit(self, user):
        service = HabitService()
        habit = Habit.objects.create(owner=user, title="Test")
        command = DeleteHabitCommand(habit_id=habit.id, owner_id=user.id)
        service.delete_habit(command)
        from modules.habits.infrastructure.models import Habit as HabitModel
        # Soft delete - check is_deleted flag
        habit.refresh_from_db()
        assert habit.is_deleted is True
        # Should not appear in default queryset when using repository
        repo = service.habit_repo
        assert not repo.for_owner(user).filter(id=habit.id).exists()

    def test_complete_habit_not_due(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Weekly Habit",
            schedule_type=HabitScheduleType.WEEKLY.value,
            weekdays=[(date.today().weekday() + 1) % 7],  # Not today
            start_date=date.today() - timedelta(days=7),
        )

        command = CompleteHabitCommand(
            habit_id=habit.id,
            owner_id=user.id,
            completion_date=date.today(),
        )
        with pytest.raises(HabitNotDueError):
            service.complete_habit(command)

    def test_complete_habit_not_active(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Test",
            status=HabitStatus.PAUSED.value,
        )

        command = CompleteHabitCommand(
            habit_id=habit.id,
            owner_id=user.id,
        )
        with pytest.raises(HabitStatusError):
            service.complete_habit(command)

    def test_list_habits(self, user):
        service = HabitService()
        Habit.objects.create(owner=user, title="Habit 1", schedule_type=HabitScheduleType.DAILY.value)
        Habit.objects.create(owner=user, title="Habit 2", schedule_type=HabitScheduleType.DAILY.value)

        query = ListHabitsQuery(owner_id=user.id)
        response = service.list_habits(query)
        assert response.total == 2

    def test_get_due_habits(self, user):
        service = HabitService()
        # Create a daily habit due today
        Habit.objects.create(
            owner=user,
            title="Due Today",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )
        # Create a weekly habit not due today
        Habit.objects.create(
            owner=user,
            title="Not Due",
            schedule_type=HabitScheduleType.WEEKLY.value,
            weekdays=[(date.today().weekday() + 1) % 7],
            start_date=date.today(),
        )

        query = GetDueHabitsQuery(owner_id=user.id, date=date.today())
        summary = service.get_due_habits(query)
        assert summary.total_due == 1
        assert len(summary.due_habits) == 1
        assert summary.due_habits[0].habit.title == "Due Today"

    def test_complete_habit_updates_streak(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Streak Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=5),
        )

        # Complete for past 3 days
        for i in range(3):
            completion_date = date.today() - timedelta(days=2-i)
            command = CompleteHabitCommand(
                habit_id=habit.id,
                owner_id=user.id,
                completion_date=completion_date,
            )
            service.complete_habit(command)

        # Check streak updated
        habit.refresh_from_db()
        assert habit.current_streak >= 3

    def test_get_habit_statistics(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Stats Habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=10),
        )

        # Add some completions
        for i in range(5):
            HabitCompletionRecord.objects.create(
                owner=user,
                habit=habit,
                completion_date=date.today() - timedelta(days=i),
                status=CompletionStatus.COMPLETED.value,
            )

        query = GetHabitStatisticsQuery(habit_id=habit.id, owner_id=user.id)
        stats = service.get_habit_statistics(query)
        assert stats.total_completions >= 5
        assert stats.current_streak >= 0


class TestHabitSummaryService:
    """Test habit summary queries."""

    def test_get_habits_summary_aggregates_all_habits(self, user):
        # Summary is aggregate across the owner's habits, not per-habit.
        service = HabitService()
        Habit.objects.create(
            owner=user,
            title="Summary Test",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )
        Habit.objects.create(
            owner=user,
            title="Paused Test",
            status=HabitStatus.PAUSED.value,
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )

        query = GetHabitsSummaryQuery(owner_id=user.id)
        summary = service.get_habits_summary(query)
        assert summary.total_habits == 2
        assert summary.active_habits == 1
        assert summary.paused_habits == 1
        assert summary.due_today == 1
        assert summary.completed_today == 0

    def test_get_habit_completions(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Completions Test",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=10),
        )

        for i in range(5):
            HabitCompletionRecord.objects.create(
                owner=user,
                habit=habit,
                completion_date=date.today() - timedelta(days=i),
                status=CompletionStatus.COMPLETED.value,
            )

        query = GetHabitCompletionsQuery(
            habit_id=habit.id,
            owner_id=user.id,
            start_date=date.today() - timedelta(days=7),
            end_date=date.today(),
        )
        response = service.get_habit_completions(query)
        assert response.total >= 5

    def test_get_habit_streaks(self, user):
        service = HabitService()
        Habit.objects.create(
            owner=user,
            title="Streak 1",
            schedule_type=HabitScheduleType.DAILY.value,
            current_streak=10,
            longest_streak=15,
        )
        Habit.objects.create(
            owner=user,
            title="Streak 2",
            schedule_type=HabitScheduleType.DAILY.value,
            current_streak=5,
            longest_streak=20,
        )

        query = GetHabitStreaksQuery(owner_id=user.id, min_streak=8)
        streaks = service.get_habit_streaks(query)
        assert len(streaks) == 1
        assert streaks[0].current_streak == 10

    def test_update_habit_statistics(self, user):
        service = HabitService()
        habit = Habit.objects.create(
            owner=user,
            title="Stats Update",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=10),
        )

        for i in range(5):
            HabitCompletionRecord.objects.create(
                owner=user,
                habit=habit,
                completion_date=date.today() - timedelta(days=i),
                status=CompletionStatus.COMPLETED.value,
            )

        command = UpdateHabitStatisticsCommand(habit_id=habit.id, owner_id=user.id)
        stats = service.update_statistics(command)
        assert stats.total_completions >= 5


class TestHabitsUrls:
    """Regression: habits must live at /api/v1/habits/... (no double prefix)."""

    def test_canonical_path_resolves(self):
        from django.urls import resolve

        match = resolve("/api/v1/habits/habits/")
        assert match.url_name == "habit-list"

    def test_doubled_prefix_no_longer_resolves(self):
        from django.urls import Resolver404, resolve

        with pytest.raises(Resolver404):
            resolve("/api/v1/habits/api/v1/habits/habits/")


@pytest.mark.django_db
class TestHabitsApiRegression:
    """Regressions: retrieve shape and delete error handling."""

    def test_retrieve_returns_nested_schedule_goal_statistics(self, user):
        # Regression: retrieve serialized the flat model instance with a
        # serializer expecting nested schedule/goal/statistics -> 500.
        from rest_framework.test import APIClient

        habit = Habit.objects.create(
            owner=user,
            title="Morning run",
            description="5k",
            schedule_type=HabitScheduleType.WEEKLY.value,
            frequency=HabitFrequency.WEEKLY.value,
            weekdays=[0, 2, 4],
            goal_type=HabitGoalType.STREAK.value,
            goal_target_value=30,
            total_completions=12,
            current_streak=4,
            longest_streak=9,
            start_date=date.today(),
        )
        client = APIClient()
        client.force_authenticate(user=user)

        response = client.get(f"/api/v1/habits/habits/{habit.id}/")

        assert response.status_code == 200, response.content
        assert response.data["id"] == str(habit.id)
        assert response.data["owner_id"] == str(user.id)
        assert response.data["schedule"]["schedule_type"] == "weekly"
        assert response.data["schedule"]["weekdays"] == [0, 2, 4]
        assert response.data["goal"]["goal_type"] == "streak"
        assert response.data["goal"]["target_value"] == 30
        assert response.data["statistics"]["total_completions"] == 12
        assert response.data["statistics"]["current_streak"] == 4

    def test_delete_validation_error_returns_400(self, user, monkeypatch):
        # Regression: destroy caught an unimported ValidationError, so the
        # error path raised NameError (500) instead of returning 400.
        from rest_framework.test import APIClient
        from shared.domain.exceptions import ValidationError

        habit = Habit.objects.create(owner=user, title="Undeletable")

        def raise_validation_error(self, command):
            raise ValidationError("Habit cannot be deleted")

        monkeypatch.setattr(HabitService, "delete_habit", raise_validation_error)
        client = APIClient()
        client.force_authenticate(user=user)

        response = client.delete(f"/api/v1/habits/habits/{habit.id}/")

        assert response.status_code == 400, response.content
        assert response.data["error"] == "Habit cannot be deleted" 


@pytest.mark.django_db
class TestHabitsSummaryApi:
    """GET /api/v1/habits/habits/summary/ is an aggregate over the
    requester's habits (regression: it built a per-habit query without
    habit_id and always TypeErrored)."""

    SUMMARY_URL = "/api/v1/habits/habits/summary/"

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def test_summary_empty_state_returns_zeros(self, user):
        response = self._client(user).get(self.SUMMARY_URL)

        assert response.status_code == 200, response.content
        assert response.data["owner_id"] == str(user.id)
        assert response.data["date"] == date.today().isoformat()
        for key in (
            "total_habits", "active_habits", "paused_habits",
            "completed_habits", "archived_habits", "due_today",
            "completed_today", "skipped_today", "total_completions",
            "total_scheduled", "max_current_streak", "longest_streak",
        ):
            assert response.data[key] == 0, key
        assert Decimal(response.data["today_completion_rate"]) == Decimal("0")
        assert Decimal(response.data["completion_rate"]) == Decimal("0")

    def test_summary_aggregates_multiple_habits(self, user):
        today = date.today()
        # A: 10 scheduled days, completed today/yesterday/day before (streak 3).
        habit_a = Habit.objects.create(
            owner=user, title="A",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=today - timedelta(days=9),
        )
        for offset in (0, 1, 2):
            HabitCompletionRecord.objects.create(
                owner=user, habit=habit_a,
                completion_date=today - timedelta(days=offset),
                status=CompletionStatus.COMPLETED.value,
            )
        # B: 5 scheduled days, skipped today, completed yesterday.
        habit_b = Habit.objects.create(
            owner=user, title="B",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=today - timedelta(days=4),
        )
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit_b, completion_date=today,
            status=CompletionStatus.SKIPPED.value,
        )
        HabitCompletionRecord.objects.create(
            owner=user, habit=habit_b,
            completion_date=today - timedelta(days=1),
            status=CompletionStatus.COMPLETED.value,
        )
        # C/D: paused/archived, 1 scheduled day each, never due.
        Habit.objects.create(
            owner=user, title="C", status=HabitStatus.PAUSED.value,
            schedule_type=HabitScheduleType.DAILY.value, start_date=today,
        )
        Habit.objects.create(
            owner=user, title="D", status=HabitStatus.ARCHIVED.value,
            schedule_type=HabitScheduleType.DAILY.value, start_date=today,
        )

        response = self._client(user).get(self.SUMMARY_URL)

        assert response.status_code == 200, response.content
        assert response.data["total_habits"] == 4
        assert response.data["active_habits"] == 2
        assert response.data["paused_habits"] == 1
        assert response.data["completed_habits"] == 0
        assert response.data["archived_habits"] == 1
        assert response.data["due_today"] == 2
        assert response.data["completed_today"] == 1
        assert response.data["skipped_today"] == 1
        assert Decimal(response.data["today_completion_rate"]) == Decimal("50.00")
        assert response.data["total_completions"] == 4
        assert response.data["total_scheduled"] == 17
        assert Decimal(response.data["completion_rate"]) == Decimal("23.53")
        assert response.data["max_current_streak"] == 3
        assert response.data["longest_streak"] == 3

        # ?date= moves the due/completed window to that day.
        yesterday = (today - timedelta(days=1)).isoformat()
        response = self._client(user).get(self.SUMMARY_URL, {"date": yesterday})
        assert response.status_code == 200, response.content
        assert response.data["date"] == yesterday
        assert response.data["due_today"] == 2
        assert response.data["completed_today"] == 2
        assert response.data["skipped_today"] == 0
        assert Decimal(response.data["today_completion_rate"]) == Decimal("100.00")

    def test_summary_excludes_other_users_habits(self, user):
        from django.contrib.auth import get_user_model

        other = get_user_model().objects.create_user(
            email="other@example.com", password="testpass123",
        )
        other_habit = Habit.objects.create(
            owner=other, title="Other's habit",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today() - timedelta(days=6),
        )
        HabitCompletionRecord.objects.create(
            owner=other, habit=other_habit, completion_date=date.today(),
            status=CompletionStatus.COMPLETED.value,
        )
        Habit.objects.create(
            owner=user, title="Mine",
            schedule_type=HabitScheduleType.DAILY.value,
            start_date=date.today(),
        )

        response = self._client(user).get(self.SUMMARY_URL)

        assert response.status_code == 200, response.content
        assert response.data["total_habits"] == 1
        assert response.data["due_today"] == 1
        assert response.data["completed_today"] == 0
        assert response.data["total_completions"] == 0
        assert response.data["total_scheduled"] == 1
        assert response.data["max_current_streak"] == 0

    def test_summary_invalid_date_returns_400(self, user):
        response = self._client(user).get(self.SUMMARY_URL, {"date": "not-a-date"})

        assert response.status_code == 400, response.content


# ---------------------------------------------------------------------------
# Slice B regression tests (2026-12-23)
# ---------------------------------------------------------------------------


def _api_client(user):
    from rest_framework.test import APIClient

    client = APIClient()
    client.force_authenticate(user=user)
    return client


@pytest.mark.django_db
class TestHabitsApiRegressions:
    def test_create_frontend_draft_and_actions(self, user):
        """Frontend draft strings crashed .value access (500)."""
        client = _api_client(user)
        today = timezone.now().date().isoformat()
        response = client.post(
            "/api/v1/habits/habits/",
            {
                "title": "Run",
                "description": "",
                "schedule_type": "daily",
                "frequency": "daily",
                "interval": 1,
                "weekdays": [],
                "month_days": [],
                "goal_type": "target_count",
                "start_date": today,
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        habit_id = response.data["id"]

        response = client.get("/api/v1/habits/habits/?status=active")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1

        response = client.post(
            f"/api/v1/habits/habits/{habit_id}/complete/",
            {"completion_date": today, "notes": ""},
            format="json",
        )
        assert response.status_code == 201, response.content

        response = client.get("/api/v1/habits/habits/streaks/?min_streak=abc")
        assert response.status_code == 400, response.content

    def test_weekly_without_weekdays_rejected_on_create_and_update(self, user):
        client = _api_client(user)
        today = timezone.now().date().isoformat()
        response = client.post(
            "/api/v1/habits/habits/",
            {
                "title": "Gym",
                "schedule_type": "weekly",
                "frequency": "weekly",
                "weekdays": [],
                "start_date": today,
            },
            format="json",
        )
        assert response.status_code == 400, response.content

        response = client.post(
            "/api/v1/habits/habits/",
            {
                "title": "Read",
                "schedule_type": "daily",
                "frequency": "daily",
                "start_date": today,
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        habit_id = response.data["id"]
        response = client.patch(
            f"/api/v1/habits/habits/{habit_id}/",
            {"schedule_type": "weekly", "weekdays": []},
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_skip_paused_habit_rejected(self, user):
        client = _api_client(user)
        today = timezone.now().date().isoformat()
        response = client.post(
            "/api/v1/habits/habits/",
            {
                "title": "Meditate",
                "schedule_type": "daily",
                "frequency": "daily",
                "start_date": today,
            },
            format="json",
        )
        habit_id = response.data["id"]
        response = client.post(
            f"/api/v1/habits/habits/{habit_id}/pause/", {}, format="json"
        )
        assert response.status_code == 200, response.content

        response = client.post(
            f"/api/v1/habits/habits/{habit_id}/skip/",
            {"completion_date": today, "notes": ""},
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_pagination_and_ordering_params(self, user):
        client = _api_client(user)
        today = timezone.now().date().isoformat()
        for title in ("Alpha", "Beta"):
            response = client.post(
                "/api/v1/habits/habits/",
                {
                    "title": title,
                    "schedule_type": "daily",
                    "frequency": "daily",
                    "start_date": today,
                },
                format="json",
            )
            assert response.status_code == 201, response.content

        response = client.get("/api/v1/habits/habits/?page=1&page_size=1")
        assert response.status_code == 200, response.content
        assert response.data["total"] == 2
        assert len(response.data["items"]) == 1

        response = client.get("/api/v1/habits/habits/?ordering=-title")
        assert response.status_code == 200, response.content
        assert response.data["items"][0]["title"] == "Beta"

        response = client.get("/api/v1/habits/habits/?ordering=bogus")
        assert response.status_code == 400, response.content
