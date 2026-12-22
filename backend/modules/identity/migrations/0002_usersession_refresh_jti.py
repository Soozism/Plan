"""Add UserSession.refresh_jti so session revocation can blacklist the
SimpleJWT refresh token issued for the session."""
from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ("identity", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="usersession",
            name="refresh_jti",
            field=models.CharField(blank=True, db_index=True, default="", max_length=255),
        ),
    ]
