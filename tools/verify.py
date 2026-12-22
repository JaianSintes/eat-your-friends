#!/usr/bin/env python3
"""Single verification command: the same one locally and in CI.

    python tools/verify.py          check everything
    python tools/verify.py --fix    format the code first
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import sys
import time
import xml.etree.ElementTree as ET
from collections.abc import Callable
from concurrent.futures import Future, ThreadPoolExecutor
from dataclasses import dataclass, field

import instances
from lib import common, content_checks
from lib.engine_log import Allowlist, split_problems

IMPORT_TIMEOUT = 300
LOAD_TIMEOUT = 120
TEST_TIMEOUT = 600
TESTS_START = "Scanning for test suites"
REPORTS = common.BUILDS / "test_reports"
USER_DATA = common.BUILDS / "test_user_data"
TRANSLATIONS = "data/localization/translations.csv"


@dataclass
class Result:
    summary: str
    problems: list[str] = field(default_factory=list)
    ignored: list[str] = field(default_factory=list)
    skipped: list[str] = field(default_factory=list)


def scripts(files: list[str]) -> list[str]:
    return [name for name in files if name.endswith(".gd") and not name.startswith("addons/")]


def check_format(files: list[str]) -> Result:
    return _gdtoolkit("gdformat", ["--check"], scripts(files))


def check_lint(files: list[str]) -> Result:
    return _gdtoolkit("gdlint", [], scripts(files))


def _gdtoolkit(program: str, options: list[str], targets: list[str]) -> Result:
    if not targets:
        return Result("no scripts")
    result = common.run(common.gdtoolkit(program, *options, *targets), 120)
    problems = [] if result.code == 0 else [result.output.strip() or f"exit code {result.code}"]
    return Result(f"{len(targets)} scripts", problems)


def check_texts(files: list[str]) -> Result:
    if TRANSLATIONS not in files:
        # Texts arrive with the first screen. Any other table would escape this check.
        strays = [name for name in files if name.endswith("translations.csv")]
        return Result("no translation table yet", [f"{name}: must be {TRANSLATIONS}" for name in strays])
    text = (common.ROOT / TRANSLATIONS).read_text(encoding="utf-8")
    return Result(f"{max(len(text.splitlines()) - 1, 0)} keys", content_checks.check_translations(text))


def check_licenses(files: list[str]) -> Result:
    def read(name: str) -> str:
        return (common.ROOT / name).read_text(encoding="utf-8")

    problems = content_checks.check_licenses(files, read, read("CREDITS.md"))
    return Result(f"{sum(name.startswith('assets/') for name in files)} files in assets/", problems)


def check_tools(_files: list[str]) -> Result:
    command = [sys.executable, "-m", "unittest", "discover", "-s", "tests", "-t", "."]
    result = common.run([sys.executable, "-c", _IN_TOOLS, *command[1:]], 120)
    match = re.search(r"Ran (\d+) tests?", result.output)
    count = int(match.group(1)) if match else 0
    failed = result.code != 0 or count == 0
    return Result(f"{count} tests", [result.output.strip()] if failed else [])


# Runs a module from tools/, where the `lib` package lives.
_IN_TOOLS = (
    "import os, runpy, sys; os.chdir('tools'); sys.path.insert(0, os.getcwd());"
    "sys.argv = sys.argv[2:]; runpy.run_module('unittest', run_name='__main__', alter_sys=True)"
)


def run_import() -> common.Run:
    command = [common.godot(), "--headless", "--language", "en", "--path", ".", "--import"]
    return common.run(command, IMPORT_TIMEOUT)


def run_load() -> common.Run:
    script = (common.TOOLS / "godot" / "load_all.gd").as_posix()
    command = [common.godot(), "--headless", "--language", "en", "--path", ".", "--script", script]
    return common.run(command, LOAD_TIMEOUT)


def judge_import(imported: common.Run, loaded: common.Run) -> Result:
    text = (common.TOOLS / "import_allowlist.txt").read_text(encoding="utf-8")
    allowlist = Allowlist.parse(text)
    problems, ignored = split_problems(f"{imported.output}\n{loaded.output}", allowlist)
    problems += [f"import_allowlist.txt: needs 3 fields: {line}" for line in allowlist.invalid]
    problems += [f"import_allowlist.txt: matches nothing: {line}" for line in allowlist.unused()]
    for name, result in (("import", imported), ("load", loaded)):
        if result.timed_out:
            problems.append(f"{name}: time limit exceeded")
        elif result.code != 0:
            problems.append(f"{name}: exit code {result.code}")
    # Without this line the check never ran, whatever the exit code says.
    done = re.search(r"LOAD_ALL_DONE loaded=(\d+) failed=(\d+)", loaded.output)
    if not done:
        problems.append("load: the check did not finish")
    return Result(f"{done.group(1) if done else 0} resources loaded", problems, ignored)


def errors_during_tests(output: str) -> list[str]:
    """Engine errors since the tests start. A test can pass and still cause one."""
    # Before that line, the engine complains about the debug options of `run_tests`.
    start = max(output.find(TESTS_START), 0)
    return split_problems(output[start:], Allowlist())[0]


def run_tests() -> Result:
    shutil.rmtree(REPORTS, ignore_errors=True)
    # The debug options come from addons/gdUnit4/runtest.cmd: without them a parse
    # error leaves the engine waiting for input. -c runs every test after a failure.
    command = [common.godot(), "--headless", "--language", "en", "--path", ".", "-s", "-d"]
    command += ["--remote-debug", "tcp://127.0.0.1:0", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd"]
    command += ["-a", "res://tests", "--ignoreHeadlessMode", "-c", "-rd", "res://builds/test_reports"]
    # Its own user:// folder: the tests never touch the settings of the player, and two
    # verifications at the same time do not delete the files of each other.
    USER_DATA.mkdir(parents=True, exist_ok=True)
    folder = {"APPDATA" if os.name == "nt" else "XDG_DATA_HOME": str(USER_DATA)}
    result = common.run(command, TEST_TIMEOUT, folder)
    problems: list[str] = []
    if result.timed_out:
        problems.append("time limit exceeded")
    elif result.code != 0:
        problems.append(f"gdUnit4 exit code {result.code}")
    problems += errors_during_tests(result.output)
    reports = sorted(REPORTS.glob("report_*/results.xml"))
    if not reports:
        problems.append("gdUnit4 wrote no report")
        return Result("0 tests", [*problems, result.output[-3000:]])
    cases = list(ET.parse(reports[-1]).iter("testcase"))
    if not cases:
        problems.append("no tests were run")
    skipped = [f"{case.get('classname')} > {case.get('name')}" for case in cases if _is_skipped(case)]
    if cases and len(skipped) == len(cases):
        problems.append("every test was skipped")
    for case in cases:
        for fault in [*case.findall("failure"), *case.findall("error")]:
            detail = (fault.text or fault.get("message") or "").strip()
            problems.append(f"{case.get('classname')} > {case.get('name')}\n{detail}")
    return Result(f"{len(cases) - len(skipped)} tests run", problems, skipped=skipped)


def _is_skipped(case: ET.Element) -> bool:
    return case.find("skipped") is not None


def run_instances() -> Result:
    count = instances.MAX_INSTANCES
    problems = instances.open_session(count, headless=True, keep_open=False)
    return Result(f"{count} instances in one session", problems)


def timed(check: Callable[[], Result]) -> tuple[Result, float]:
    start = time.monotonic()
    try:
        return check(), time.monotonic() - start
    except Exception as error:  # A check that crashes is a check that fails.
        return Result("crashed", [f"{type(error).__name__}: {error}"]), time.monotonic() - start


def report(name: str, result: Result, seconds: float) -> bool:
    print(f"{'FAIL' if result.problems else ' OK '}  {name:<9} {result.summary} ({seconds:.1f} s)")
    for message in result.ignored:
        print(f"      ignored: {message}")
    for name_of_test in result.skipped:
        print(f"      skipped: {name_of_test}")
    for problem in result.problems:
        print("      " + problem.replace("\n", "\n      "))
    if result.problems and os.environ.get("GITHUB_ACTIONS"):
        first = result.problems[0].splitlines()[0].replace("%", "%25")
        print(f"::error title=verify {name}::{first}")
    return not result.problems


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify the whole project.")
    parser.add_argument("--fix", action="store_true", help="format the scripts before checking")
    args = parser.parse_args()
    common.use_utf8_output()
    common.check_godot_version()
    common.declare_extensions()
    common.BUILDS.mkdir(exist_ok=True)
    (common.BUILDS / ".gdignore").touch()
    files = common.project_files()
    if args.fix and scripts(files):
        formatted = common.run(common.gdtoolkit("gdformat", *scripts(files)), 120)
        print(formatted.output.strip())
        if formatted.code != 0:
            raise common.ToolError("gdformat could not format the scripts")

    static = {
        "format": check_format,
        "lint": check_lint,
        "texts": check_texts,
        "licences": check_licenses,
        "tools": check_tools,
    }
    with ThreadPoolExecutor() as pool:
        futures: dict[str, Future[tuple[Result, float]]] = {
            name: pool.submit(timed, lambda check=check: check(files)) for name, check in static.items()
        }
        start = time.monotonic()
        imported = run_import()
        # Both only read the imported project, so they can share it.
        futures["tests"] = pool.submit(timed, run_tests)
        loaded = run_load()
        import_result = judge_import(imported, loaded), time.monotonic() - start
        results = {name: future.result() for name, future in futures.items()}
    results["import"] = import_result
    # Alone: the tests of the network have short limits, and five engines would slow them down.
    results["instances"] = timed(run_instances)
    order = [*static, "import", "tests", "instances"]
    passed = [report(name, *results[name]) for name in order]
    print("\nVERIFY PASSED" if all(passed) else "\nVERIFY FAILED")
    return 0 if all(passed) else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"VERIFY FAILED: {problem}")
