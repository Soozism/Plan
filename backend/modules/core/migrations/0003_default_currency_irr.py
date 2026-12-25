from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ("core", "0002_initial"),
    ]

    operations = [
        migrations.AlterField(
            model_name="usersettings",
            name="default_currency",
            field=models.CharField(default="IRR", max_length=3),
        ),
    ]
