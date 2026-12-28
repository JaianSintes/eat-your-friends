#!/usr/bin/env python3
"""Calculate the light of the kitchen again. Do it after changing the level or its lamps.

    python tools/bake_light.py

It opens the editor for about a minute and closes it. Needs a GPU: it does not run in CI, where
a test only checks that the light is the one of the current level.
"""

from __future__ import annotations

import re
import sys

from lib import common

SCENE = "res://levels/dev/light_baker.tscn"
TIME_LIMIT = 600
# The editor writes these files again, without their comments or with the values by default.
REWRITTEN = (
    "project.godot",
    "entities/player_base/character_material.tres",
    "entities/player_base/hands_material.tres",
    "ui/theme/main_theme.tres",
)


def baked_meshes(output: str) -> int:
    """How many meshes have light, or 0 if it did not finish."""
    match = re.search(r"^BAKE_DONE (\d+) meshes", output, re.MULTILINE)
    return int(match.group(1)) if match else 0


def main() -> int:
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()
    base = [common.godot(), "--path", "."]
    common.run([*base, "--headless", "--import"], 300)
    before = {name: (common.ROOT / name).read_bytes() for name in REWRITTEN}
    try:
        result = common.run([*base, "--editor", SCENE, "--", "--bake-light"], TIME_LIMIT)
    finally:
        for name, content in before.items():
            (common.ROOT / name).write_bytes(content)
    meshes = baked_meshes(result.output)
    if not meshes:
        print(result.output)
        print("BAKE FAILED")
        return 1
    # The new picture has to be imported before the game uses it.
    common.run([*base, "--headless", "--import"], 300)
    print(f"BAKE DONE: {meshes} meshes. Commit levels/kitchen/.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"BAKE FAILED: {problem}")
