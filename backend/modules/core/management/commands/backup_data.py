"""Phase 6 (68/69): database backup.

  python manage.py backup_data --output backups/personal-os.json
  python manage.py backup_data --output -          # stdout

Writes a Django fixture (all app data except contenttypes and auth
permissions, which migrations recreate) plus a sidecar manifest
``<output>.manifest.json`` with row counts and a SHA-256 checksum
that ``restore_data`` verifies before loading.
"""
import hashlib
import io
import json
from collections import Counter
from pathlib import Path

from django.core.management import call_command
from django.core.management.base import BaseCommand
from django.utils import timezone

EXCLUDE = ["contenttypes", "auth.permission"]


def dump_fixture() -> str:
    buffer = io.StringIO()
    call_command("dumpdata", exclude=EXCLUDE, stdout=buffer)
    return buffer.getvalue()


def write_backup(output: str) -> dict:
    content = dump_fixture()
    rows = json.loads(content)
    manifest = {
        "format": "personal-os-backup-v1",
        "created_at": timezone.now().isoformat(),
        "excluded": EXCLUDE,
        "total_rows": len(rows),
        "counts": dict(sorted(Counter(r["model"] for r in rows).items())),
        "sha256": hashlib.sha256(content.encode()).hexdigest(),
    }
    if output != "-":
        path = Path(output)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
        Path(f"{output}.manifest.json").write_text(
            json.dumps(manifest, indent=2))
        manifest["path"] = str(path)
    else:
        manifest["content"] = content
    return manifest


class Command(BaseCommand):
    help = "Back up all Personal OS data to a JSON fixture + manifest."

    def add_arguments(self, parser):
        parser.add_argument("--output", required=True,
                            help="Output file path, or - for stdout.")

    def handle(self, *args, **options):
        manifest = write_backup(options["output"])
        if options["output"] == "-":
            self.stdout.write(manifest.pop("content"))
        self.stderr.write(self.style.SUCCESS(
            f"backup: {manifest['total_rows']} rows, "
            f"sha256={manifest['sha256'][:16]}..."))
