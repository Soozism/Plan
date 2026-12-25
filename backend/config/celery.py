"""Celery application (Phase 2, feature 60).

Run:
  celery -A config worker -l info
  celery -A config beat -l info --scheduler django_celery_beat.schedulers:DatabaseScheduler

Beat schedule is declared in settings (CELERY_BEAT_SCHEDULE, Asia/Tehran)
and can be materialized into django-celery-beat rows with:
  python manage.py seed_periodic_tasks
"""
import os

from celery import Celery

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.base")

app = Celery("personal_os")
app.config_from_object("django.conf:settings", namespace="CELERY")
app.autodiscover_tasks()
