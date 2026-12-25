from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ("projects", "0004_projectnode_workflow_stage"),
    ]

    operations = [
        migrations.AlterField(
            model_name="project",
            name="budget_currency",
            field=models.CharField(default="IRR", max_length=3),
        ),
    ]
