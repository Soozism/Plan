"""Copy legacy shared tags/categories into canonical core rows and link
them (feature 3). Legacy tables/fields stay untouched (dead)."""
from django.db import migrations


def copy_assignments(apps, schema_editor):
    CoreTag = apps.get_model("core", "Tag")
    CoreCategory = apps.get_model("core", "Category")
    Model = apps.get_model("finance", "Category")
    category_map = {}
    for obj in Model.objects.all():
        for legacy_tag in obj.legacy_tags.all():
            tag, _ = CoreTag.objects.get_or_create(
                owner_id=legacy_tag.owner_id, name=legacy_tag.name,
                defaults={"color": legacy_tag.color,
                           "description": legacy_tag.description})
            obj.tags.add(tag)


def noop(apps, schema_editor):
    pass


class Migration(migrations.Migration):
    dependencies = [
        ("finance", "0005_budget_area_category_legacy_tags_alter_category_tags"),
        ("core", "0004_tag_kind_area"),
    ]
    operations = [migrations.RunPython(copy_assignments, noop)]
