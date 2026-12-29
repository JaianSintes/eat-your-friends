#!/usr/bin/env python3
"""Open several instances of the game that join the same local session, without Steam.

    python tools/instances.py 5            open 5 windows in the lobby; Ctrl+C or closing them ends it
    python tools/instances.py 5 --start    the same, and the match starts on its own
    python tools/instances.py 5 --check    without windows: check that all of them reach the match
    python tools/instances.py 5 --start --latency 150
                                           the same windows with a round trip of 150 ms
    python tools/instances.py 5 --latency 150 --jitter 20 --measure 10
                                           without windows: everybody walks a route for 10 seconds,
                                           and it prints how the others move in each instance
    python tools/instances.py 5 --latency 150 --jitter 20 --tour
                                           the same, but everybody goes through the six zones of
                                           the kitchen, uses the test bell and throws an object
    python tools/instances.py 5 --latency 150 --jitter 20 --match
                                           the same, with a whole match: captures, a rescue,
                                           eliminations and the victory of the chef
    python tools/instances.py 5 --latency 150 --jitter 20 --tasks
                                           the same, but the ingredients do the four tasks and
                                           escape
    python tools/instances.py 5 --latency 150 --jitter 20 --abilities
                                           the same as --match, and everybody uses its ability
    python tools/instances.py 5 --latency 150 --jitter 20 --rounds 2
                                           the same as --match, twice in a row in the same session:
                                           everybody chooses its character in the lobby

    python tools/instances.py 5 --start --size 50
                                           the ingredients have 50 % of their size: 75, 65 or 50

The logs go to builds/instances/.
"""

from __future__ import annotations

import argparse
import json
import re
import socket
import subprocess
import sys
import time
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path

from lib import common
from lib.engine_log import Allowlist, split_problems
from lib.latency import LatencyRelay

LOGS = common.BUILDS / "instances"
MAX_INSTANCES = 5
START_TIMEOUT = 40.0
LOBBY = "lobby"
MATCH = "match"
COLUMNS = 3
WINDOW = (620, 400)
# Without windows nothing limits the frames, and the instances would take the CPU from each other.
MEASURE_FPS = 60
# Share of the frames without a position to go to: the other player seems to stop.
MAX_STARVED_PERCENT = 1.0
# GDD 8.1.
ZONES = ("main_kitchen", "storage", "cold_room", "dining_room", "staff_room", "loading_bay")
# Seconds. The tour takes a bit more than half of them.
TOUR_TIME = 60
# Seconds. The match ends before, and the results stay on the screen until after.
MATCH_TIME = 40
MATCH_EVENTS = ("grabbed", "placed", "rescued", "eliminated")
CHEF_WINS = "banquet"
# Seconds. Everybody has escaped before, and the results stay on the screen until after.
TASKS_TIME = 50
# The draw of the tasks that the route knows: the one of levels/dev/task_route.gd.
TASKS_SEED = 105
TASKS_EVENTS = (
    "taken fuse",
    "completed fuse",
    "completed grate",
    "completed freight_lift",
    "completed twin_switches",
    "opened",
    "escaped",
)
# The chef only ends like this if nobody is eliminated.
CHEF_LOSES = "hungry"
# Seconds. As in the match.
ABILITIES_TIME = 40
ABILITIES_EVENTS = (
    "used dash",
    "used camouflage",
    "smells",
    "used roll",
    "used vision",
    *MATCH_EVENTS,
)
# Seconds for each match, with what they do in the lobby.
ROUND_TIME = 45
MOST_ROUNDS = 5
# The four ingredients are in front of the chef, one of them in disguise.
SMELT = 4


@dataclass(frozen=True)
class Plan:
    count: int
    headless: bool = True
    starts: bool = True
    # Milliseconds.
    latency: float = 0.0
    jitter: float = 0.0
    # Seconds. 0 does not measure.
    measure: int = 0
    # Through the whole kitchen, instead of in circles.
    tour: bool = False
    # The keys of a whole match, instead of in circles.
    whole_match: bool = False
    # The keys of a match where the ingredients do the tasks and escape.
    tasks: bool = False
    # The whole match, where everybody uses its ability too.
    abilities: bool = False
    # That number of whole matches, choosing the characters in the lobby. 0 does not.
    rounds: int = 0
    # Of the ingredients, in percent. 0 is the one of the game.
    size: int = 0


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


def route_option(index: int, plan: Plan) -> str:
    if plan.whole_match or plan.rounds:
        return "--local-match"
    if plan.tasks:
        return "--local-tasks"
    if plan.abilities:
        return "--local-abilities"
    # Half of them go the other way round, so that they meet.
    return f"--local-tour={'back' if index % 2 else 'forward'}" if plan.tour else "--local-walk"


def game_command(index: int, port: int, plan: Plan) -> list[str]:
    """The first instance is the host."""
    command = [common.godot(), "--language", "en", "--path", "."]
    if plan.headless:
        command.append("--headless")
    else:
        width, height = WINDOW
        position = f"{40 + index % COLUMNS * width},{60 + index // COLUMNS * (height + 40)}"
        command += ["--windowed", "--resolution", f"{width}x{height}", "--position", position]
    role = "host" if index == 0 else "join"
    options = ["--no-steam", f"--local={role}", f"--local-port={port}"]
    if plan.size and index == 0:
        options.append(f"--local-size={plan.size}")
    if plan.rounds:
        options.append(f"--local-rounds={plan.rounds}")
    elif plan.starts and index == 0:
        options.append(f"--local-start={plan.count}")
        if plan.tour:
            # Its route starts where the ingredients appear, and goes through their gaps.
            options.append("--local-no-chef")
        if plan.tasks:
            options.append(f"--local-seed={TASKS_SEED}")
    if plan.measure:
        command += ["--max-fps", str(MEASURE_FPS)]
        options += [route_option(index, plan), f"--local-report={plan.measure}"]
    return [*command, "--", *options]


def last_count(output: str) -> int:
    """Players that an instance sees now, according to its log."""
    counts = re.findall(r"^\[net\] players=(\d+)$", output, re.MULTILINE)
    return int(counts[-1]) if counts else 0


def last_scene(output: str) -> str:
    """Scene that an instance shows now, according to its log."""
    scenes = re.findall(r"^\[scene\] (\w+)$", output, re.MULTILINE)
    return scenes[-1] if scenes else ""


def engine_problems(name: str, output: str) -> list[str]:
    """The errors of the engine, with the instance that printed them."""
    return [f"{name}: {problem}" for problem in split_problems(output, Allowlist())[0]]


def find_problems(name: str, output: str, expected: int, scene: str) -> list[str]:
    problems = []
    if last_scene(output) != scene:
        problems.append(f"is in the scene '{last_scene(output)}', '{scene}' expected")
    if last_count(output) != expected:
        problems.append(f"sees {last_count(output)} players, {expected} expected")
    return engine_problems(name, output) + [f"{name}: {problem}" for problem in problems]


def start(index: int, port: int, plan: Plan) -> Instance:
    name = "host" if index == 0 else f"client{index}"
    log = LOGS / f"{name}.log"
    with log.open("wb") as output:
        return Instance(name, common.launch(game_command(index, port, plan), output), log)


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


def parse_report(output: str) -> dict[str, float]:
    match = re.search(r"^MOVE_RESULT (\{.*\})$", output, re.MULTILINE)
    return json.loads(match.group(1)) if match else {}


def judge_report(name: str, report: dict[str, float]) -> list[str]:
    if not report:
        return [f"{name}: did not finish the measurement"]
    problems = []
    if report["starved_percent"] > MAX_STARVED_PERCENT:
        problems.append(f"{name}: the others stop in {report['starved_percent']:.1f} % of the frames")
    if report["corrections"] > 0:
        problems.append(f"{name}: {report['corrections']:.0f} valid movements were corrected")
    return problems


def missing_in_tour(output: str) -> list[str]:
    seen = re.findall(r"^TOUR_ZONE (\w+)$", output, re.MULTILINE)
    missing = [zone for zone in ZONES if zone not in seen]
    if not re.search(r"^TOUR_BELL$", output, re.MULTILINE):
        missing.append("the test bell")
    if not re.search(r"^TOUR_LOCKER$", output, re.MULTILINE):
        missing.append("a locker")
    if not re.search(r"^TOUR_THROW \w+$", output, re.MULTILINE):
        missing.append("a thrown object")
    return missing


def judge_tour(name: str, output: str) -> list[str]:
    missing = missing_in_tour(output)
    return [f"{name}: did not finish the tour, without {', '.join(missing)}"] if missing else []


def match_lines(output: str) -> list[str]:
    """What an instance has seen of the match, in order."""
    return re.findall(r"^MATCH_(?:EVENT|RESULT) .+$", output, re.MULTILINE)


def judge_match(
    outputs: dict[str, str], events: Sequence[str] = MATCH_EVENTS, ending: str = CHEF_WINS
) -> list[str]:
    """The first one is the host: the others have to see the same."""
    host, *others = outputs
    seen = match_lines(outputs[host])
    problems = [
        f"{host}: nothing was '{event}'"
        for event in events
        if not any(line.startswith(f"MATCH_EVENT {event} ") for line in seen)
    ]
    if not seen or not seen[-1].startswith("MATCH_RESULT ") or ending not in seen[-1]:
        problems.append(f"{host}: the match did not end with the chef as '{ending}'")
    for name in others:
        if match_lines(outputs[name]) != seen:
            problems.append(f"{name}: has not seen the same match as the host")
    return problems


def split_rounds(output: str) -> list[str]:
    """What an instance has printed in each match, from the moment when it starts."""
    return re.split(r"^(?=ROUND \d+ )", output, flags=re.MULTILINE)[1:]


def print_values(name: str, report: dict[str, float]) -> None:
    print(f"{name:<8} {'  '.join(f'{field} {value:.1f}' for field, value in report.items())}")


def judge_rounds(outputs: dict[str, str], rounds: int) -> list[str]:
    """Each match is a whole one, and everybody is what it has chosen."""
    played = {name: split_rounds(output) for name, output in outputs.items()}
    problems = [
        f"{name}: has played {len(matches)} matches, {rounds} expected"
        for name, matches in played.items()
        if len(matches) != rounds
    ]
    if problems:
        return problems
    for index in range(rounds):
        seen = {name: matches[index] for name, matches in played.items()}
        found = judge_match(seen)
        for name, output in seen.items():
            chosen = re.match(r"ROUND \d+ wanted (\w+) got (\w*)", output)
            if not chosen or chosen.group(1) != chosen.group(2):
                found.append(f"{name}: is not what it had chosen")
            found += judge_report(name, parse_report(output))
        problems += [f"match {index + 1}: {problem}" for problem in found]
    return problems


def play_rounds(instances: list[Instance], rounds: int) -> list[str]:
    limit = time.monotonic() + rounds * ROUND_TIME
    while time.monotonic() < limit:
        outputs = [item.output() for item in instances]
        if all(len(re.findall(r"^MOVE_RESULT ", text, re.MULTILINE)) == rounds for text in outputs):
            break
        if any(item.process.poll() is not None for item in instances):
            break
        time.sleep(0.2)
    outputs = {item.name: item.output() for item in instances}
    for name, output in outputs.items():
        for index, match in enumerate(split_rounds(output), 1):
            print_values(f"{name} {index}", parse_report(match))
    return judge_rounds(outputs, rounds)


def judge_abilities(outputs: dict[str, str]) -> list[str]:
    """What only some of them know: whom the dash pushes, and whom the chef finds."""
    host = next(iter(outputs))
    problems = []
    if not re.search(r"^\[ability\] \d+ is pushed$", outputs[host], re.MULTILINE):
        problems.append(f"{host}: the dash has pushed nobody")
    found = [
        line
        for output in outputs.values()
        for line in re.findall(r"^SMELL_FOUND (\w+ \d+)$", output, re.MULTILINE)
    ]
    if found != [f"chef {SMELT}"]:
        problems.append(f"the smell has found {found}: only the chef had to find {SMELT}")
    return judge_match(outputs, ABILITIES_EVENTS) + problems


def measure(instances: list[Instance], seconds: int) -> list[str]:
    # The report ignores the first 2 seconds.
    limit = time.monotonic() + seconds + 10.0
    while time.monotonic() < limit and not all(parse_report(item.output()) for item in instances):
        time.sleep(0.2)
    problems = []
    for item in instances:
        report = parse_report(item.output())
        print_values(item.name, report)
        problems += judge_report(item.name, report)
    return problems


def open_session(plan: Plan) -> list[str]:
    """Return the problems found. It always closes the instances that it opened."""
    LOGS.mkdir(parents=True, exist_ok=True)
    (common.BUILDS / ".gdignore").touch()
    port = free_port()
    scene = MATCH if plan.starts else LOBBY
    instances: list[Instance] = []
    relay = None
    try:
        instances.append(start(0, port, plan))
        if wait_for(instances, 1, LOBBY):
            if plan.latency or plan.jitter:
                relay = LatencyRelay(port, plan.latency / 1000.0, plan.jitter / 1000.0)
                relay.start()
            entrance = relay.port if relay else port
            instances += [start(index, entrance, plan) for index in range(1, plan.count)]
            wait_for(instances, plan.count, scene)
        problems = [
            problem
            for item in instances
            for problem in find_problems(item.name, item.output(), plan.count, scene)
        ]
        if plan.measure and not problems:
            if plan.rounds:
                problems = play_rounds(instances, plan.rounds)
            else:
                problems = measure(instances, plan.measure)
            for item in instances:
                output = item.output()
                problems += engine_problems(item.name, output)
                problems += judge_tour(item.name, output) if plan.tour else []
            if plan.whole_match:
                problems += judge_match({item.name: item.output() for item in instances})
            if plan.tasks:
                outputs = {item.name: item.output() for item in instances}
                problems += judge_match(outputs, TASKS_EVENTS, CHEF_LOSES)
            if plan.abilities:
                problems += judge_abilities({item.name: item.output() for item in instances})
        elif not plan.headless and not problems:
            print(f"{plan.count} instances in the same session. Close the windows or press Ctrl+C.")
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
        if relay:
            relay.stop()


def main() -> int:
    parser = argparse.ArgumentParser(description="Open several local instances.")
    parser.add_argument("count", type=int, choices=range(2, MAX_INSTANCES + 1), help="instances")
    parser.add_argument("--check", action="store_true", help="check without windows and finish")
    parser.add_argument("--start", action="store_true", help="start the match when all are in")
    parser.add_argument("--latency", type=float, default=0.0, help="round trip to the host, in ms")
    parser.add_argument("--jitter", type=float, default=0.0, help="random extra delay, in ms")
    measure_help = "walk without windows, in seconds; with a fixed route, not less than what it takes"
    parser.add_argument("--measure", type=int, default=0, help=measure_help)
    parser.add_argument("--tour", action="store_true", help="go through the kitchen and measure")
    parser.add_argument("--match", action="store_true", help="play a whole match and measure")
    parser.add_argument("--tasks", action="store_true", help="do the tasks, escape and measure")
    abilities_help = "play a whole match with the abilities and measure"
    parser.add_argument("--abilities", action="store_true", help=abilities_help)
    rounds_help = "choose in the lobby and play that number of whole matches in a row"
    parser.add_argument("--rounds", type=int, choices=range(1, MOST_ROUNDS + 1), help=rounds_help)
    size_help = "of the ingredients, in percent: 75, 65 or 50"
    parser.add_argument("--size", type=int, default=0, help=size_help)
    args = parser.parse_args()
    if args.tour + args.match + args.tasks + args.abilities + bool(args.rounds) > 1:
        parser.error("--tour, --match, --tasks, --abilities and --rounds do not go together")
    needs_all = args.match or args.tasks or args.abilities or args.rounds
    if needs_all and args.count != MAX_INSTANCES:
        parser.error(f"that route needs {MAX_INSTANCES} instances")
    route_time = (args.tour and TOUR_TIME) or (args.match and MATCH_TIME)
    route_time = route_time or (args.tasks and TASKS_TIME) or (args.abilities and ABILITIES_TIME)
    route_time = route_time or (args.rounds and ROUND_TIME) or 0
    if 0 < args.measure < route_time:
        parser.error(f"that route needs {route_time} seconds: leave --measure out, or give it more")
    seconds = args.measure or route_time
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()
    imported = common.run([common.godot(), "--headless", "--path", ".", "--import"], 300)
    if imported.code != 0:
        raise common.ToolError(f"the import failed:\n{imported.output[-2000:]}")
    headless = args.check or seconds > 0
    plan = Plan(
        args.count,
        headless=headless,
        starts=headless or args.start,
        latency=args.latency,
        jitter=args.jitter,
        measure=seconds,
        tour=args.tour,
        whole_match=args.match,
        tasks=args.tasks,
        abilities=args.abilities,
        rounds=args.rounds or 0,
        size=args.size,
    )
    problems = open_session(plan)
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
