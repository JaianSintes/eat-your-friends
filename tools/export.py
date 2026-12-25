#!/usr/bin/env python3
"""Export the game for 64-bit Windows and check that it starts.

    python tools/export.py            release build
    python tools/export.py --debug    debug build, with the local transport and the debug options

The result goes to builds/windows/<version>-<kind>/, and it only replaces the previous build
if everything went well: until then it is in a folder ending in .new. It needs the export
templates of this Godot version, and it does not run in CI.
"""

from __future__ import annotations

import argparse
import configparser
import os
import re
import shutil
import sys
import time
from pathlib import Path

from lib import common
from lib.engine_log import Allowlist, split_problems

PRESET = "Windows"
EXECUTABLE = "EatYourFriends.exe"
# TECH_SPEC §11.1.
MAX_SIZE_MIB = 1024.0
SEMVER = re.compile(r'^config/version="(\d+\.\d+\.\d+)"$', re.MULTILINE)
APP_ID = re.compile(r"^const APP_ID: int = (\d+)$", re.MULTILINE)
BYTES_PER_MIB = 1024 * 1024
# The game has just been closed, and Windows can take a moment to let its files go.
RELEASE_TIMEOUT = 5.0


def read_version(project: str) -> str:
    match = SEMVER.search(project)
    if not match:
        raise common.ToolError("project.godot has no config/version like 0.1.0")
    return match.group(1)


def read_app_id(service: str) -> str:
    match = APP_ID.search(service)
    if not match:
        raise common.ToolError("steam_service.gd has no APP_ID")
    return match.group(1)


def check_preset(text: str) -> list[str]:
    """Nothing can be encrypted: the CC-BY licences do not allow it (B4-D22). And the .exe is the
    one of Godot, without changes (B5-D42)."""
    preset = configparser.ConfigParser(strict=False, interpolation=None)
    preset.read_string(text)
    problems = []
    for section in preset.sections():
        for name in ("encrypt_pck", "encrypt_directory"):
            if preset.get(section, name, fallback="false") != "false":
                problems.append(f"export_presets.cfg: {name} must be false")
    architecture = preset.get("preset.0.options", "binary_format/architecture", fallback="")
    if architecture != '"x86_64"':
        problems.append("export_presets.cfg: the architecture must be x86_64")
    modifies = preset.get("preset.0.options", "application/modify_resources", fallback="true")
    if modifies != "false":
        problems.append("export_presets.cfg: application/modify_resources must be false")
    return problems


def size_in_mib(folder: Path) -> float:
    return sum(path.stat().st_size for path in folder.rglob("*") if path.is_file()) / BYTES_PER_MIB


def sibling(folder: Path, suffix: str) -> Path:
    return folder.with_name(f"{folder.name}.{suffix}")


def remove_leftover(folder: Path) -> None:
    """Delete what an export that did not finish left behind."""
    if folder.exists():
        try:
            shutil.rmtree(folder)
        except OSError as error:
            raise common.ToolError(f"close the game or what is using {folder}") from error


def move(source: Path, target: Path) -> None:
    """Windows does not move a folder with an open file, so it is all or nothing."""
    limit = time.monotonic() + RELEASE_TIMEOUT
    while True:
        try:
            source.rename(target)
            return
        except OSError as error:
            if time.monotonic() > limit:
                raise common.ToolError(f"close the game or what is using {source}") from error
            time.sleep(0.2)


def restore_previous(folder: Path) -> None:
    """Undo an export that was interrupted between its two moves: the only build is in `.old`."""
    old = sibling(folder, "old")
    if old.exists() and not folder.exists():
        move(old, folder)


def replace_build(new: Path, folder: Path) -> None:
    """Put the new build in the place of the previous one, or change nothing."""
    old = sibling(folder, "old")
    remove_leftover(old)
    if folder.exists():
        move(folder, old)
    try:
        move(new, folder)
    except common.ToolError:
        if old.exists():
            move(old, folder)
        raise
    shutil.rmtree(old, ignore_errors=True)


def can_start() -> bool:
    return os.name == "nt"


def check_start(folder: Path) -> list[str]:
    log = folder.with_name(f"{folder.name.removesuffix('.new')}.log")
    log.unlink(missing_ok=True)
    command = [str(folder / EXECUTABLE), "--windowed", "--quit-after", "120", "--log-file", str(log)]
    run = common.run([*command, "--", "--no-steam"], 60)
    text = log.read_text(encoding="utf-8", errors="replace") if log.is_file() else ""
    problems, _ = split_problems(text, Allowlist())
    if "Godot Engine" not in text:
        problems.append("the game wrote no log: did Windows block it?")
    return problems + common.check_end(run)


def main() -> int:
    parser = argparse.ArgumentParser(description="Export the game for Windows.")
    parser.add_argument("--debug", action="store_true", help="debug build")
    args = parser.parse_args()
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()
    version = read_version((common.ROOT / "project.godot").read_text(encoding="utf-8"))
    kind = "debug" if args.debug else "release"
    folder = common.BUILDS / "windows" / f"{version}-{kind}"
    # First of all: whatever happens next, the previous build is in its place.
    restore_previous(folder)
    service = (common.ROOT / "autoloads" / "steam_service.gd").read_text(encoding="utf-8")
    app_id = read_app_id(service)
    invalid = check_preset((common.ROOT / "export_presets.cfg").read_text(encoding="utf-8"))
    if invalid:
        raise common.ToolError("; ".join(invalid))

    new = sibling(folder, "new")
    remove_leftover(new)
    new.mkdir(parents=True)
    (common.BUILDS / ".gdignore").touch()
    base = [common.godot(), "--headless", "--language", "en", "--path", "."]
    common.run([*base, "--import"], 300)
    exported = common.run([*base, f"--export-{kind}", PRESET, str(new / EXECUTABLE)], 600)
    problems, _ = split_problems(exported.output, Allowlist())
    if exported.code != 0 or not (new / EXECUTABLE).is_file():
        problems.append(f"the export failed with code {exported.code}")
    else:
        # Development and playtest builds carry it. The one of the store must not (TECH_SPEC §13).
        (new / "steam_appid.txt").write_text(app_id, encoding="ascii")
        size = size_in_mib(new)
        print(f"{size:.0f} MiB")
        if size > MAX_SIZE_MIB:
            problems.append(f"{size:.0f} MiB, the limit is {MAX_SIZE_MIB:.0f}")
        if can_start():
            problems += check_start(new)
        else:
            print("The start is not checked: it needs Windows")
    for problem in problems:
        print(f"      {problem}")
    if problems:
        print(f"The previous build, if there was one, has not changed. The rejected one is in {new}")
    else:
        replace_build(new, folder)
        print(folder)
    print("EXPORT FAILED" if problems else "EXPORT DONE")
    return 1 if problems else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"EXPORT FAILED: {problem}")
