"""Remove the old auto-seeded life areas (data migration, idempotent).

Areas used to be seeded lazily per user with exactly these names:
کار، مهاجرت آلمان، یادگیری، سلامت، مالی، روابط، شخصی.
Seeding is gone from the code; this migration cleans existing rows.

Safety rule (deliberately conservative): a seed-named area is
soft-deleted ONLY when it has zero references, where a reference is
any row in any model whose ``area`` FK points at it (projects, goals,
tasks, events, habits, notes, contacts, finance accounts/categories/
transactions/budgets/envelopes, KPIs, canvas boards, ...), plus any
relations Link or Attachment pointing at it as ``area``. Referencing
rows count even if they are themselves soft-deleted: the FK still
exists in the database, so the area is kept. A referenced seed-named
area (which the user may well have adopted as their own) is left
completely untouched.

Idempotent: already soft-deleted areas are skipped, so re-running
(or running on a fresh database with no areas) is a no-op. Reverse is
a no-op: a soft-deleted seed-named area cannot be distinguished from
one the user deleted themselves, and the API restores it if the user
re-creates an area with the same name.
"""
from django.db import migrations
from django.utils import timezone

SEED_AREA_NAMES = [
    "کار",
    "مهاجرت آلمان",
    "یادگیری",
    "سلامت",
    "مالی",
    "روابط",
    "شخصی",
]


def _reference_count(apps, area):
    """Count every FK/Link/Attachment reference to ``area``."""
    total = 0
    for model in apps.get_models():
        for field in model._meta.fields:
            if not getattr(field, "is_relation", False):
                continue
            related = getattr(field, "related_model", None)
            if related is None or related._meta.label_lower != "core.area":
                continue
            total += model.objects.filter(**{field.name: area}).count()
    # Loose references (no FK): relations Link + attachments.
    try:
        Link = apps.get_model("relations", "Link")
    except LookupError:
        Link = None
    if Link is not None:
        total += Link.objects.filter(
            source_type="area", source_id=area.id).count()
        total += Link.objects.filter(
            target_type="area", target_id=area.id).count()
    try:
        Attachment = apps.get_model("attachments", "Attachment")
    except LookupError:
        Attachment = None
    if Attachment is not None:
        total += Attachment.objects.filter(
            entity_type="area", entity_id=area.id).count()
    return total


def cleanup_seed_areas(apps, schema_editor=None):
    """Soft-delete unreferenced seed-named areas. Returns counts."""
    Area = apps.get_model("core", "Area")
    removed = kept = 0
    candidates = Area.objects.filter(
        name__in=SEED_AREA_NAMES, is_deleted=False)
    for area in candidates:
        if _reference_count(apps, area) == 0:
            area.is_deleted = True
            area.deleted_at = timezone.now()
            area.save(update_fields=["is_deleted", "deleted_at",
                                     "updated_at"])
            removed += 1
        else:
            kept += 1
    return {"removed": removed, "kept_referenced": kept}


class Migration(migrations.Migration):

    dependencies = [
        ("core", "0007_usersettings_estimate_auto_pad_enabled_and_more"),
        # Depend on every app whose models can reference an area, so
        # the historical state includes all area FKs (incl. the new
        # planner/finance ones) when references are counted.
        ("planner", "0006_calendarevent_area_task_area_and_more"),
        ("finance", "0009_category_area_financialaccount_area_transaction_area_and_more"),
        ("projects", "0008_projecthealthcheckin_and_more"),
        ("goals", "0007_goal_horizon_goal_jalali_quarter_goal_jalali_year_and_more"),
        ("habits", "0005_habit_shrink_dismissed_until"),
        ("notes", "0003_note_para_bucket_note_project_note_template_data_and_more"),
        ("people", "0007_contact_birthday_calendar_and_more"),
        ("relations", "0004_boardsharelink"),
        ("attachments", "0001_initial"),
    ]

    operations = [
        migrations.RunPython(
            cleanup_seed_areas, migrations.RunPython.noop),
    ]
