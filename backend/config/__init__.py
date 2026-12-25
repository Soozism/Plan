"""Expose the Celery app so workers/beat discover tasks (60)."""
from config.celery import app as celery_app

__all__ = ("celery_app",)
