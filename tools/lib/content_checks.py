"""Text and licence checks. Pure functions: they receive contents and return problems."""

from __future__ import annotations

import csv
import io
import re
from collections.abc import Callable, Iterable

LICENSE_FIELDS = (
    "title",
    "author",
    "source_url",
    "license",
    "license_url",
    "origin",
    "downloaded_on",
    "modifications",
    "ai_tool",
)
ORIGINS = ("third_party", "original", "original_ai")
LANGUAGES = ("en", "es")
KEY = re.compile(r"[A-Z][A-Z0-9]*(_[A-Z0-9]+)*")
# Files that accompany an asset but are not assets.
SIDECARS = (".import", ".uid", ".license.txt", ".gdignore")
PACK_LICENSE = "LICENSE_SOURCE.txt"


def check_translations(text: str) -> list[str]:
    rows = list(csv.reader(io.StringIO(text.removeprefix("\ufeff"))))
    if not rows:
        return ["translations.csv is empty"]
    header = [cell.strip() for cell in rows[0]]
    if header[0] != "keys" or any(language not in header for language in LANGUAGES):
        return [f"the header must be keys,en,es and is {','.join(header)}"]
    problems: list[str] = []
    seen: set[str] = set()
    for number, row in enumerate(rows[1:], start=2):
        if not any(cell.strip() for cell in row):
            continue
        key = row[0].strip()
        if not KEY.fullmatch(key):
            problems.append(f"line {number}: invalid key '{key}'")
        if key in seen:
            problems.append(f"line {number}: repeated key '{key}'")
        seen.add(key)
        for language in LANGUAGES:
            column = header.index(language)
            if column >= len(row) or not row[column].strip():
                problems.append(f"line {number}: '{key}' has no '{language}' text")
    return problems


def parse_license(text: str) -> dict[str, str]:
    fields: dict[str, str] = {}
    for line in text.splitlines():
        name, separator, value = line.partition(":")
        if separator and name.strip() in LICENSE_FIELDS:
            fields[name.strip()] = value.strip()
    return fields


def check_licenses(files: Iterable[str], read: Callable[[str], str], credits: str) -> list[str]:
    """`files` are all the project files; only those under assets/ need a licence file."""
    known = set(files)
    problems: list[str] = []
    checked: dict[str, dict[str, str]] = {}
    for path in sorted(name for name in known if name.startswith("assets/")):
        folder, _, name = path.rpartition("/")
        if name.endswith(SIDECARS) or name == PACK_LICENSE:
            continue
        candidates = (f"{path}.license.txt", f"{folder}/{PACK_LICENSE}")
        license_path = next((item for item in candidates if item in known), None)
        if license_path is None:
            problems.append(f"{path}: no licence file ({name}.license.txt or {PACK_LICENSE})")
            continue
        if license_path not in checked:
            checked[license_path] = parse_license(read(license_path))
            problems += _check_fields(license_path, checked[license_path])
        if checked[license_path].get("origin") == "third_party":
            # A pack is credited once, by folder.
            credited = path if license_path == candidates[0] else folder
            if credited not in credits:
                problems.append(f"{credited}: third-party asset missing from CREDITS.md")
    return problems


def _check_fields(path: str, fields: dict[str, str]) -> list[str]:
    problems = [f"{path}: empty field '{name}'" for name in LICENSE_FIELDS if not fields.get(name)]
    if fields.get("origin") and fields["origin"] not in ORIGINS:
        problems.append(f"{path}: origin must be one of {', '.join(ORIGINS)}")
    return problems
