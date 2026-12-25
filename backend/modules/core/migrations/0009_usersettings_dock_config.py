"""Orbit dock layout config on user settings (guarded, idempotent)."""
from django.db import migrations, models

from shared.database.migration_guards import GuardedAddField


class Migration(migrations.Migration):
    dependencies = [
        ("core", "0008_remove_seeded_areas"),
    ]

    operations = [
        GuardedAddField(
            model_name="usersettings",
            name="dock_config",
            field=models.JSONField(blank=True, default=dict),
        ),
    ]
