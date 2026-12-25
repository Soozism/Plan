"""Copy legacy shared tags/categories into canonical core rows and link
them (feature 3). Legacy tables/fields stay untouched (dead)."""
from django.db import migrations


def copy_assignments(apps, schema_editor):
    CoreTag = apps.get_model("core", "Tag")
    CoreCategory = apps.get_model("core", "Category")
    Model = apps.get_model("habits", "Habit")
    category_map = {}
    for obj in Model.objects.all():
        for legacy_tag in obj.legacy_tags.all():
            tag, _ = CoreTag.objects.get_or_create(
                owner_id=legacy_tag.owner_id, name=legacy_tag.name,
                defaults={"color": legacy_tag.color,
                           "description": legacy_tag.description})
            obj.tags.add(tag)
        legacy_category = obj.legacy_category
        if legacy_category is not None:
            if legacy_category.id not in category_map:
                category, _ = CoreCategory.objects.get_or_create(
                    owner_id=legacy_category.owner_id,
                    name=legacy_category.name, parent=None,
                    defaults={"color": legacy_category.color,
                              "icon": legacy_category.icon,
                              "description": legacy_category.description})
                category_map[legacy_category.id] = category
            obj.category = category_map[legacy_category.id]
            obj.save(update_fields=["category"])

def noop(apps, schema_editor):
    pass


class Migration(migrations.Migration):
    dependencies = [
        ("habits", "0002_habit_area_habit_legacy_category_habit_legacy_tags_and_more"),
        ("core", "0004_tag_kind_area"),
    ]
    operations = [migrations.RunPython(copy_assignments, noop)]
