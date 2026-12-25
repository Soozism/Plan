"""Materialize CELERY_BEAT_SCHEDULE into django-celery-beat rows (60)."""
import json

from django.conf import settings
from django.core.management.base import BaseCommand


class Command(BaseCommand):
    help = "Create/update PeriodicTask rows from CELERY_BEAT_SCHEDULE"

    def handle(self, *args, **options):
        from django_celery_beat.models import CrontabSchedule, PeriodicTask

        for name, entry in settings.CELERY_BEAT_SCHEDULE.items():
            schedule = entry["schedule"]
            crontab, _ = CrontabSchedule.objects.get_or_create(
                minute=str(schedule._orig_minute),
                hour=str(schedule._orig_hour),
                day_of_week=str(schedule._orig_day_of_week),
                day_of_month=str(schedule._orig_day_of_month),
                month_of_year=str(schedule._orig_month_of_year),
                timezone=settings.CELERY_TIMEZONE,
            )
            PeriodicTask.objects.update_or_create(
                name=name,
                defaults={
                    "task": entry["task"],
                    "crontab": crontab,
                    "args": json.dumps(entry.get("args", [])),
                    "kwargs": json.dumps(entry.get("kwargs", {})),
                    "enabled": True,
                },
            )
            self.stdout.write(f"seeded {name} -> {entry['task']}")
