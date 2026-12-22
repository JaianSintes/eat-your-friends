#!/usr/bin/env python3
"""Measure the performance scene and compare it with the limits of TECH_SPEC §11.1.

    python tools/measure.py                 60 seconds at 1920x1080
    python tools/measure.py --no-outline    the same without the outline
    python tools/measure.py --exe <path>    a build made with tools/export.py

It opens a window and needs Windows and a GPU: it does not run in CI. Close other games
first, and do not cover the window.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import threading
from pathlib import Path

from lib import common
from lib.engine_log import Allowlist, split_problems

SCENE = "res://levels/dev/perf_reference.tscn"
LOG = common.BUILDS / "measure" / "measure.log"
# PC of the author (B5-D23). On the reference PC it is 8.33 ms.
LIMITS = {"average_ms": 5.0, "ram_mib": 2048.0, "vram_mib": 2048.0}


def parse_memory(row: str) -> float:
    """MiB in a row of `tasklist /FO CSV`: the last column, with any thousands separator."""
    digits = re.sub(r"\D", "", row.rpartition(",\"")[2])
    return int(digits) / 1024 if digits else 0.0


def parse_result(output: str) -> dict[str, float | str]:
    match = re.search(r"^PERF_RESULT (\{.*\})$", output, re.MULTILINE)
    return json.loads(match.group(1)) if match else {}


def find_problems(result: dict[str, float | str], size: str) -> list[str]:
    if not result:
        return ["the scene did not finish the measurement"]
    problems = []
    if result.get("size") != size:
        # Full screen uses the size of the monitor, and a small monitor shrinks the window.
        problems.append(f"size: {result.get('size')}, {size} expected")
    for name, limit in LIMITS.items():
        value = float(result.get(name, 0.0))
        if value <= 0.0:
            problems.append(f"{name}: not measured")
        elif value > limit:
            problems.append(f"{name}: {value:.2f}, the limit is {limit:g}")
    return problems


def find_process(exe: Path | None, log: str) -> str:
    """Filter of `tasklist` for the game, or empty if it is not known yet."""
    if exe:
        # A release build does not write its log until it closes.
        return f"IMAGENAME eq {exe.name}"
    match = re.search(r"^PERF_PID (\d+)", log, re.MULTILINE)
    return f"PID eq {match.group(1)}" if match else ""


def read_memory(process: str) -> list[float]:
    """MiB of each process that matches a filter of `tasklist`."""
    command = ["tasklist", "/FI", process, "/FO", "CSV", "/NH"]
    rows = subprocess.run(command, capture_output=True, text=True, check=False).stdout
    # Without a process there is only a message, without quotes.
    return [parse_memory(row) for row in rows.splitlines() if row.startswith('"')]


class MemoryWatch(threading.Thread):
    """Highest memory of the game while it runs, as Windows sees it."""

    def __init__(self, exe: Path | None) -> None:
        super().__init__(daemon=True)
        self.exe = exe
        self.highest = 0.0
        self.finished = threading.Event()

    def run(self) -> None:
        while not self.finished.wait(1.0):
            log = LOG.read_text(encoding="utf-8", errors="replace") if LOG.is_file() else ""
            process = find_process(self.exe, log)
            if process:
                self.highest = max([self.highest, *read_memory(process)])


def check_platform() -> None:
    if os.name != "nt":
        raise common.ToolError("it only runs on Windows")


def main() -> int:
    parser = argparse.ArgumentParser(description="Measure the performance scene.")
    parser.add_argument("--seconds", type=int, default=60)
    parser.add_argument("--size", default="1920x1080", help="window size")
    parser.add_argument("--no-outline", action="store_true")
    parser.add_argument("--exe", type=Path, help="exported build; its first scene must be this one")
    args = parser.parse_args()
    common.use_utf8_output()
    check_platform()
    if args.exe and not args.exe.is_file():
        raise common.ToolError(f"{args.exe} does not exist")
    if args.exe and read_memory(find_process(args.exe, "")):
        raise common.ToolError(f"close the game first: {args.exe.name} is already open")
    common.check_godot_version()
    common.declare_extensions()
    LOG.parent.mkdir(parents=True, exist_ok=True)
    (common.BUILDS / ".gdignore").touch()
    LOG.unlink(missing_ok=True)

    base = [common.godot(), "--language", "en", "--path", "."]
    options = ["--windowed", "--resolution", args.size, "--log-file", LOG.as_posix()]
    if args.exe:
        # An exported game does not accept a scene in the command line.
        command = [str(args.exe.resolve()), *options]
    else:
        common.run([*base, "--headless", "--import"], 300)
        command = [*base, *options, SCENE]
    values = ["--no-steam", f"--measure={args.seconds}", *(["--no-outline"] if args.no_outline else [])]
    watch = MemoryWatch(args.exe)
    watch.start()
    run = common.run([*command, "--", *values], args.seconds + 60)
    watch.finished.set()
    watch.join()

    # An exported game has no console: what it says is only in the log.
    output = LOG.read_text(encoding="utf-8", errors="replace") if LOG.is_file() else ""
    result = parse_result(output)
    if result:
        result["ram_mib"] = watch.highest
    problems, _ = split_problems(output, Allowlist())
    problems += find_problems(result, args.size)
    problems += common.check_end(run)
    for name, value in result.items():
        print(f"{name:<12} {value:.2f}" if isinstance(value, float) else f"{name:<12} {value}")
    for problem in problems:
        print(f"      {problem}")
    print("MEASURE FAILED" if problems else "MEASURE PASSED")
    return 1 if problems else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"MEASURE FAILED: {problem}")
