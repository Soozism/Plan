from django.apps import AppConfig


class CoreConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "modules.core"
    verbose_name = "Core"

    def ready(self):
        import modules.core.signals  # noqa
