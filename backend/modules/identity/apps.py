from django.apps import AppConfig


class IdentityConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "modules.identity"
    verbose_name = "Identity"

    def ready(self):
        import modules.identity.signals  # noqa
