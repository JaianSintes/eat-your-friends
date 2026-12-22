#!/usr/bin/env python3
"""Open several instances of the game that join the same local session, without Steam.

    python tools/instances.py 5            open 5 windows in the lobby; Ctrl+C or closing them ends it
    python tools/instances.py 5 --start    the same, and the match starts on its own
    python tools/instances.py 5 --check    without windows: check that all of them reach the match

The logs go to builds/instances/.
"""

from __future__ import annotations

import argparse
import re
import socket
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path

from lib import common
from lib.engine_log import Allowlist, split_problems

LOGS = common.BUILDS / "instances"
MAX_INSTANCES = 5
START_TIMEOUT = 40.0
LOBBY = "lobby"
MATCH = "match"
COLUMNS = 3
WINDOW = (620, 400)


@dataclass(frozen=True)
class Instance:
    name: str
    process: subprocess.Popen[bytes]
    log: Path

    def output(self) -> str:
        return common.clean(self.log.read_bytes())


def free_port() -> int:
    """Several checks can run at the same time on one PC."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return int(probe.getsockname()[1])


def game_command(index: int, port: int, headless: bool, start_at: int = 0) -> list[str]:
    """The first instance is the host. It starts the match with `start_at` players, unless it is 0."""
    command = [common.godot(), "--language", "en", "--path", "."]
    if headless:
        command.append("--headless")
    else:
        width, height = WINDOW
        position = f"{40 + index % COLUMNS * width},{60 + index // COLUMNS * (height + 40)}"
        command += ["--windowed", "--resolution", f"{width}x{height}", "--position", position]
    role = "host" if index == 0 else "join"
    options = ["--no-steam", f"--local={role}", f"--local-port={port}"]
    if start_at and index == 0:
        options.append(f"--local-start={start_at}")
    return [*command, "--", *options]


def last_count(output: str) -> int:
    """Players that an instance sees now, according to its log."""
    counts = re.findall(r"^\[net\] players=(\d+)$", output, re.MULTILINE)
    return int(counts[-1]) if counts else 0


def last_scene(output: str) -> str:
    """Scene that an instance shows now, according to its log."""
    scenes = re.findall(r"^\[scene\] (\w+)$", output, re.MULTILINE)
    return scenes[-1] if scenes else ""


def find_problems(name: str, output: str, expected: int, scene: str) -> list[str]:
    problems, _ = split_problems(output, Allowlist())
    if last_scene(output) != scene:
        problems.append(f"is in the scene '{last_scene(output)}', '{scene}' expected")
    if last_count(output) != expected:
        problems.append(f"sees {last_count(output)} players, {expected} expected")
    return [f"{name}: {problem}" for problem in problems]


def start(index: int, port: int, headless: bool, start_at: int) -> Instance:
    name = "host" if index == 0 else f"client{index}"
    log = LOGS / f"{name}.log"
    with log.open("wb") as output:
        return Instance(name, common.launch(game_command(index, port, headless, start_at), output), log)


def wait_for(instances: list[Instance], players: int, scene: str) -> bool:
    """Wait until every instance sees that many players in that scene. An error or a closed one ends it."""
    limit = time.monotonic() + START_TIMEOUT
    while time.monotonic() < limit:
        outputs = [item.output() for item in instances]
        if all(last_count(output) == players and last_scene(output) == scene for output in outputs):
            return True
        if any(split_problems(output, Allowlist())[0] for output in outputs):
            return False
        if any(item.process.poll() is not None for item in instances):
            return False
        time.sleep(0.1)
    return False


def open_session(count: int, headless: bool, keep_open: bool, starts: bool = True) -> list[str]:
    """Return the problems found. It always closes the instances that it opened."""
    LOGS.mkdir(parents=True, exist_ok=True)
    (common.BUILDS / ".gdignore").touch()
    port = free_port()
    start_at = count if starts else 0
    scene = MATCH if starts else LOBBY
    instances: list[Instance] = []
    try:
        instances.append(start(0, port, headless, start_at))
        if wait_for(instances, 1, LOBBY):
            instances += [start(index, port, headless, start_at) for index in range(1, count)]
            wait_for(instances, count, scene)
        problems = [
            problem
            for item in instances
            for problem in find_problems(item.name, item.output(), count, scene)
        ]
        if keep_open and not problems:
            print(f"{count} instances in the same session. Close the windows or press Ctrl+C.")
            for item in instances:
                item.process.wait()
        return problems
    except KeyboardInterrupt:
        return []
    finally:
        for item in instances:
            if item.process.poll() is None:
                common.kill_tree(item.process)
                item.process.wait()


def main() -> int:
    parser = argparse.ArgumentParser(description="Open several local instances.")
    parser.add_argument("count", type=int, choices=range(2, MAX_INSTANCES + 1), help="instances")
    parser.add_argument("--check", action="store_true", help="check without windows and finish")
    parser.add_argument("--start", action="store_true", help="start the match when all are in")
    args = parser.parse_args()
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()
    imported = common.run([common.godot(), "--headless", "--path", ".", "--import"], 300)
    if imported.code != 0:
        raise common.ToolError(f"the import failed:\n{imported.output[-2000:]}")
    problems = open_session(
        args.count, headless=args.check, keep_open=not args.check, starts=args.check or args.start
    )
    for problem in problems:
        print(f"      {problem}")
    print(f"Logs: {LOGS}")
    print("INSTANCES FAILED" if problems else "INSTANCES DONE")
    return 1 if problems else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"INSTANCES FAILED: {problem}")
