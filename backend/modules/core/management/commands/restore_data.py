"""Phase 6 (68/69): restore a ``backup_data`` fixture.

  python manage.py restore_data --input backups/personal-os.json

Verifies the sidecar manifest checksum when present, then loaddata.
Restore into a migrated database (``manage.py migrate`` first on a
fresh install). Existing rows with the same PK are overwritten.
"""
import hashlib
import json
from pathlib import Path

from django.core.management import call_command
from django.core.management.base import BaseCommand, CommandError


def restore_backup(input_path: str) -> dict:
    path = Path(input_path)
    if not path.exists():
        raise CommandError(f"backup file not found: {input_path}")
    content = path.read_text()
    manifest_path = Path(f"{input_path}.manifest.json")
    manifest = None
    if manifest_path.exists():
        manifest = json.loads(manifest_path.read_text())
        digest = hashlib.sha256(content.encode()).hexdigest()
        if manifest.get("sha256") and manifest["sha256"] != digest:
            raise CommandError(
                "backup checksum mismatch: file is corrupted or was "
                "modified after backup; refusing to restore.")
    call_command("loaddata", str(path))
    rows = json.loads(content)
    return {"restored_rows": len(rows), "manifest": manifest}


class Command(BaseCommand):
    help = "Restore a backup_data fixture (checksum-verified)."

    def add_arguments(self, parser):
        parser.add_argument("--input", required=True)

    def handle(self, *args, **options):
        result = restore_backup(options["input"])
        self.stdout.write(self.style.SUCCESS(
            f"restored {result['restored_rows']} rows"))
