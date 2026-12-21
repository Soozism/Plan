"""
Celery configuration for Personal OS.
"""
import os
from celery import Celery
from celery.schedules import crontab

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")

app = Celery("personal_os")

# Load config from Django settings
app.config_from_object("django.conf:settings", namespace="CELERY")

# Auto-discover tasks in all installed apps
app.autodiscover_tasks([
    "modules.core",
    "modules.identity",
    "modules.planner",
    "modules.projects",
    "modules.people",
    "modules.finance",
    "modules.goals",
    "modules.habits",
    "modules.notes",
    "modules.attachments",
    "modules.ai",
    "modules.voice",
    "modules.analytics",
    "modules.notifications",
    "modules.search",
    "shared.events",
])

# Beat schedule
app.conf.beat_schedule = {
    # Recurrence processing - every 5 minutes
    "process-recurring-tasks": {
        "task": "modules.planner.tasks.recurrence.process_recurring_tasks",
        "schedule": 300.0,
    },
    "process-recurring-events": {
        "task": "modules.planner.tasks.recurrence.process_recurring_events",
        "schedule": 300.0,
    },
    "process-recurring-habits": {
        "task": "modules.habits.tasks.process_recurring_habits",
        "schedule": 300.0,
    },

    # Notifications - every minute
    "send-scheduled-notifications": {
        "task": "modules.notifications.tasks.send_scheduled_notifications",
        "schedule": 60.0,
    },
    "process-reminders": {
        "task": "modules.planner.tasks.reminders.process_reminders",
        "schedule": 60.0,
    },

    # Analytics - daily at 01:00 UTC
    "generate-daily-analytics": {
        "task": "modules.analytics.tasks.generate_daily_analytics",
        "schedule": crontab(hour=1, minute=0),
    },
    "generate-weekly-analytics": {
        "task": "modules.analytics.tasks.generate_weekly_analytics",
        "schedule": crontab(hour=2, minute=0, day_of_week=1),
    },
    "generate-monthly-analytics": {
        "task": "modules.analytics.tasks.generate_monthly_analytics",
        "schedule": crontab(hour=3, minute=0, day_of_month=1),
    },

    # Search indexing - every 15 minutes
    "update-search-index": {
        "task": "modules.search.tasks.update_search_index",
        "schedule": 900.0,
    },

    # Finance - daily at 00:30 UTC
    "update-exchange-rates": {
        "task": "modules.finance.tasks.update_exchange_rates",
        "schedule": crontab(hour=0, minute=30),
    },
    "process-budget-alerts": {
        "task": "modules.finance.tasks.process_budget_alerts",
        "schedule": crontab(hour=6, minute=0),
    },

    # Maintenance - daily at 04:00 UTC
    "cleanup-expired-approvals": {
        "task": "modules.ai.tasks.cleanup_expired_approvals",
        "schedule": crontab(hour=4, minute=0),
    },
    "cleanup-old-audit-logs": {
        "task": "modules.core.tasks.cleanup_old_audit_logs",
        "schedule": crontab(hour=4, minute=30),
    },
    "cleanup-expired-idempotency-keys": {
        "task": "shared.database.tasks.cleanup_expired_idempotency_keys",
        "schedule": crontab(hour=5, minute=0),
    },

    # Event processing - every 30 seconds
    "dispatch-outbox-events": {
        "task": "shared.events.tasks.dispatch_outbox_events",
        "schedule": 30.0,
    },
    "retry-failed-events": {
        "task": "shared.events.tasks.retry_failed_events",
        "schedule": 300.0,
    },
}

# Task settings
app.conf.task_acks_late = True
app.conf.task_reject_on_worker_lost = True
app.conf.task_default_retry_delay = 60
app.conf.task_max_retries = 3

# Worker settings
app.conf.worker_prefetch_multiplier = 4
app.conf.worker_max_tasks_per_child = 1000

# Result settings
app.conf.result_expires = 86400  # 24 hours
app.conf.result_compression = "gzip"

# Timezone
app.conf.timezone = "UTC"
app.conf.enable_utc = True


@app.task(bind=True, ignore_result=True)
def debug_task(self):
    print(f"Request: {self.request!r}")
