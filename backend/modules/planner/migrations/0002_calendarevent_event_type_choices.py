# Adds the Flutter calendar event types (work/deadline/blocked) to the
# CalendarEvent.event_type choices so they round-trip through the API.

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("planner", "0001_initial"),
    ]

    operations = [
        migrations.AlterField(
            model_name="calendarevent",
            name="event_type",
            field=models.CharField(
                choices=[
                    ("personal", "Personal"),
                    ("work", "Work"),
                    ("meeting", "Meeting"),
                    ("deadline", "Deadline"),
                    ("appointment", "Appointment"),
                    ("reminder", "Reminder"),
                    ("blocked", "Blocked"),
                    ("task_block", "Task Block"),
                    ("habit", "Habit"),
                    ("other", "Other"),
                ],
                default="personal",
                max_length=20,
            ),
        ),
    ]
