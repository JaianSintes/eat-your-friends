"""Shared helpers: paths, processes with a time limit and the Godot executable."""

from __future__ import annotations

import contextlib
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import IO

ROOT = Path(__file__).resolve().parents[2]
TOOLS = ROOT / "tools"
BUILDS = ROOT / "builds"
GODOT_VERSION = "4.7.2.stable"
GDTOOLKIT_MODULES = {"gdformat": "gdtoolkit.formatter", "gdlint": "gdtoolkit.linter"}

ANSI = re.compile(r"\x1b\[[0-9;]*m")


class ToolError(Exception):
    """A problem with the environment, not with the project."""


@dataclass(frozen=True)
class Run:
    code: int
    output: str
    timed_out: bool = False
    # Seconds without writing anything until the end. Minutes are a strong hint that it had
    # stopped, and not that it was slow.
    silent_for: float = 0.0

    def limit_message(self) -> str:
        return f"time limit exceeded, {self.silent_for:.0f} s after the last thing it wrote"


def launch(
    command: list[str], output: int | IO[bytes], env: dict[str, str] | None = None
) -> subprocess.Popen[bytes]:
    """Start a command from the root without waiting for it. Close it with `kill_tree`."""
    return subprocess.Popen(
        command,
        cwd=ROOT,
        env={**os.environ, **(env or {})},
        stdin=subprocess.DEVNULL,
        stdout=output,
        stderr=subprocess.STDOUT,
        start_new_session=os.name != "nt",
    )


def run(command: list[str], timeout: float, env: dict[str, str] | None = None) -> Run:
    """Run a command, merge its output and never wait longer than `timeout` seconds."""
    end = time.monotonic() + timeout
    process = launch(command, subprocess.PIPE, env)
    pieces: list[bytes] = []
    last = time.monotonic()

    def read() -> None:
        nonlocal last
        while piece := os.read(process.stdout.fileno(), 65536):
            pieces.append(piece)
            last = time.monotonic()

    with process.stdout:
        reader = threading.Thread(target=read, daemon=True)
        reader.start()
        try:
            reader.join(timeout)
            process.wait(max(end - time.monotonic(), 0.0))
            timed_out = reader.is_alive()
        except subprocess.TimeoutExpired:
            timed_out = True
        silent_for = time.monotonic() - last
        if timed_out:
            kill_tree(process)
        reader.join()
        process.wait()
    code = -1 if timed_out else process.returncode
    return Run(code, clean(b"".join(pieces)), timed_out, silent_for)


def clean(raw: bytes) -> str:
    return ANSI.sub("", raw.decode("utf-8", "replace")).replace("\r\n", "\n")


def kill_tree(process: subprocess.Popen[bytes]) -> None:
    # On Windows `godot` can be a .cmd launcher: killing it would leave the engine running.
    if os.name == "nt":
        subprocess.run(
            ["taskkill", "/T", "/F", "/PID", str(process.pid)], capture_output=True, check=False
        )
    else:
        # It can end by itself just before.
        with contextlib.suppress(ProcessLookupError):
            os.killpg(process.pid, 9)


def godot() -> str:
    path = os.environ.get("GODOT_BIN") or shutil.which("godot")
    if not path:
        raise ToolError("Godot was not found. Add `godot` to PATH or set GODOT_BIN.")
    return path


def check_godot_version() -> None:
    version = run([godot(), "--version"], 30).output.strip().splitlines()
    if not version or not version[-1].startswith(GODOT_VERSION):
        raise ToolError(f"Godot {GODOT_VERSION} is required, found: {version[-1:] or 'nothing'}")


def declare_extensions() -> None:
    """Tell Godot which extensions exist before its first import.

    Godot 4.7.2 can crash when it finds a new one in the middle of the first import of a
    clean clone. It depends on the content: small projects always crash, and this one only
    without gdUnit4. With the list already written it loads them at the start.
    """
    found = sorted(path.relative_to(ROOT).as_posix() for path in ROOT.glob("addons/**/*.gdextension"))
    listed = ROOT / ".godot" / "extension_list.cfg"
    text = "".join(f"res://{path}\n" for path in found)
    if not found or (listed.is_file() and listed.read_text(encoding="utf-8").split() == text.split()):
        return
    listed.parent.mkdir(exist_ok=True)
    listed.write_text(text, encoding="utf-8", newline="\n")


def gdtoolkit(program: str, *args: str) -> list[str]:
    """Command for `gdformat` or `gdlint`, run as a module.

    The .exe launchers that pip and uv generate are unsigned, and Smart App Control
    blocks them on Windows. The Python executable is signed.
    """
    python = TOOLS / ".venv" / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
    if not python.is_file():
        raise ToolError("The Python tools are not installed. Run `python tools/setup.py`.")
    return [str(python), "-m", GDTOOLKIT_MODULES[program], *args]


def git(*args: str) -> str:
    result = subprocess.run(
        ["git", *args], cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=False
    )
    if result.returncode != 0:
        raise ToolError(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout


def project_files() -> list[str]:
    """Versioned files plus new ones that Git does not ignore, relative to the root."""
    listed = git("ls-files", "-z", "--cached", "--others", "--exclude-standard")
    return sorted({name for name in listed.split("\0") if name and (ROOT / name).is_file()})


def check_end(result: Run) -> list[str]:
    """Problems in how the game ended, whatever it wrote before."""
    if result.timed_out:
        return ["the game did not close on time"]
    return [f"the game ended with code {result.code}"] if result.code != 0 else []


def use_utf8_output() -> None:
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[union-attr]
