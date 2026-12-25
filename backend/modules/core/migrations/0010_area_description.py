"""Area description (guarded, idempotent).

The frontend area editor always sent ``description`` but the model
never stored it; the rich Area room header needs it editable.
"""
from django.db import migrations, models

from shared.database.migration_guards import GuardedAddField


class Migration(migrations.Migration):
    dependencies = [
        ("core", "0009_usersettings_dock_config"),
    ]

    operations = [
        GuardedAddField(
            model_name="area",
            name="description",
            field=models.TextField(blank=True, default=""),
        ),
    ]
