from django.apps import AppConfig


class PlannerConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "modules.planner"
    verbose_name = "Planner"

    def ready(self):
        import modules.planner.signals  # noqa
