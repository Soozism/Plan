import django.db.models.deletion
import uuid
from django.conf import settings
from django.db import migrations, models
from shared.database.migration_guards import GuardedCreateModel


class Migration(migrations.Migration):
    dependencies = [("identity", "0003_personal_access_token")]
    operations = [
        GuardedCreateModel(
            name="McpAuditLog",
            fields=[
                ("id", models.UUIDField(default=uuid.uuid4, editable=False, primary_key=True, serialize=False)),
                ("created_at", models.DateTimeField(auto_now_add=True, db_index=True)),
                ("updated_at", models.DateTimeField(auto_now=True)),
                ("tool", models.CharField(max_length=160)),
                ("kind", models.CharField(max_length=16)),
                ("entity", models.CharField(blank=True, default="", max_length=255)),
                ("status", models.CharField(default="ok", max_length=16)),
                ("detail", models.CharField(blank=True, default="", max_length=255)),
                ("token", models.ForeignKey(blank=True, null=True, on_delete=django.db.models.deletion.SET_NULL, related_name="audit_logs", to="identity.personalaccesstoken")),
                ("user", models.ForeignKey(on_delete=django.db.models.deletion.CASCADE, related_name="mcp_audit_logs", to=settings.AUTH_USER_MODEL)),
            ],
            options={
                "db_table": "identity_mcp_audit_logs",
                "ordering": ["-created_at"],
                "indexes": [models.Index(fields=["user", "-created_at"], name="identity_mc_user_id_audit_idx")],
            },
        ),
    ]
