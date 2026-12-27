#!/usr/bin/env python3
"""Fetch real Vazirmatn + Inter font files into frontend/assets/fonts.

The committed .ttf files were identical placeholders (Inter Medium copied
under every name), so Persian text rendered as tofu boxes on web. Run
this once locally / in CI before building; it overwrites the placeholders
with the genuine upstream releases.
"""
import io
import pathlib
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEST = ROOT / "frontend" / "assets" / "fonts"
if not DEST.parent.exists():  # Docker web build: frontend copied to workdir
    DEST = pathlib.Path.cwd() / "assets" / "fonts"
DEST.mkdir(parents=True, exist_ok=True)
SOURCES = [
    (
        "https://github.com/rastikerdar/vazirmatn/releases/download/"
        "v33.003/vazirmatn-v33.003.zip",
        "fonts/ttf/Vazirmatn-{}.ttf",
        "Vazirmatn-{}.ttf",
    ),
    (
        "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip",
        "extras/ttf/Inter-{}.ttf",
        "Inter-{}.ttf",
    ),
]

for url, inner, outer in SOURCES:
    print("downloading", url)
    data = urllib.request.urlopen(url, timeout=120).read()
    archive = zipfile.ZipFile(io.BytesIO(data))
    for weight in ("Regular", "Medium", "SemiBold"):
        target = DEST / outer.format(weight)
        target.write_bytes(archive.read(inner.format(weight)))
        print("wrote", target)
print("done")
