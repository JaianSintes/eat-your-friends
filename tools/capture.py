#!/usr/bin/env python3
"""Open a scene in a window and save screenshots and the log.

    python tools/capture.py res://levels/dev/example.tscn --at 0.5,2

Results go to builds/captures/. Needs a GPU: it does not run in CI.
"""

from __future__ import annotations

import argparse
import re
import sys
from datetime import datetime

from lib import common
from lib.engine_log import Allowlist, split_problems


def seconds(value: str) -> list[float]:
    times = sorted(float(item) for item in value.split(","))
    if times[0] < 0:
        raise argparse.ArgumentTypeError("times cannot be negative")
    return times


def main() -> int:
    parser = argparse.ArgumentParser(description="Capture a scene.")
    parser.add_argument("scene", help="res:// path of the scene")
    parser.add_argument("--at", type=seconds, default=[1.0], help="seconds, separated by commas")
    parser.add_argument("--size", default="1920x1080", help="window size")
    args = parser.parse_args()
    if not re.fullmatch(r"\d+x\d+", args.size):
        parser.error("--size must look like 1920x1080")
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()

    path = args.scene.removeprefix("res://")
    if not (common.ROOT / path).is_file():
        sys.exit(f"CAPTURE FAILED: {args.scene} does not exist")
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    output = common.BUILDS / "captures" / f"{stamp}-{path.rpartition('/')[2].removesuffix('.tscn')}"
    output.mkdir(parents=True)
    (common.BUILDS / ".gdignore").touch()

    # New files have no imported version until the editor sees them.
    base = [common.godot(), "--language", "en", "--path", "."]
    imported = common.run([*base, "--headless", "--import"], 300)
    script = (common.TOOLS / "godot" / "capture_scene.gd").as_posix()
    options = ["--windowed", "--resolution", args.size, "--script", script, "--"]
    times = ",".join(str(time) for time in args.at)
    # Without Steam: a capture must not show the author as playing.
    values = [f"res://{path}", output.as_posix(), times, "--no-steam"]
    result = common.run([*base, *options, *values], args.at[-1] + 60)

    log = output / "output.log"
    log.write_text(f"{imported.output}\n{result.output}", encoding="utf-8")
    problems, _ = split_problems(result.output, Allowlist())
    if result.timed_out:
        problems.append(result.limit_message())
    elif result.code != 0:
        problems.append(f"exit code {result.code}")
    if "CAPTURE_DONE" not in result.output:
        problems.append("the scene never finished: see the log")
    images = sorted(output.glob("*.png"))
    if len(images) != len(args.at):
        problems.append(f"{len(images)} captures saved, {len(args.at)} expected")
    for item in [*images, log]:
        print(item)
    for problem in problems:
        print(f"      {problem}")
    print("CAPTURE FAILED" if problems else "CAPTURE DONE")
    return 1 if problems else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"CAPTURE FAILED: {problem}")
