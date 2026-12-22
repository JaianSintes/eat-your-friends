"""Finds errors and warnings in a Godot log, minus the justified exceptions."""

from __future__ import annotations

import re
from dataclasses import dataclass, field

PROBLEM = re.compile(
    r"^\s*(SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR|SHADER ERROR|ERROR|USER WARNING|WARNING"
    r"|Parse Error|LOAD_FAILED)\b"
)


@dataclass
class Allowlist:
    entries: list[str] = field(default_factory=list)
    invalid: list[str] = field(default_factory=list)
    used: set[str] = field(default_factory=set)

    @classmethod
    def parse(cls, text: str) -> Allowlist:
        allowlist = cls()
        for line in text.splitlines():
            if not line.strip() or line.startswith("#"):
                continue
            parts = [part.strip() for part in line.split(" | ")]
            if len(parts) == 3 and all(parts):
                allowlist.entries.append(parts[0])
            else:
                allowlist.invalid.append(line)
        return allowlist

    def match(self, message: str) -> bool:
        for entry in self.entries:
            if entry in message:
                self.used.add(entry)
                return True
        return False

    def unused(self) -> list[str]:
        return [entry for entry in self.entries if entry not in self.used]


def split_problems(log: str, allowlist: Allowlist) -> tuple[list[str], list[str]]:
    """Return (problems, ignored). A message keeps the line after it: Godot puts the origin there."""
    problems: list[str] = []
    ignored: list[str] = []
    lines = log.splitlines()
    for index, line in enumerate(lines):
        if not PROBLEM.match(line):
            continue
        origin = lines[index + 1].strip() if index + 1 < len(lines) else ""
        message = line.strip() + (f"\n      {origin}" if origin.startswith(("at:", "GDScript")) else "")
        (ignored if allowlist.match(message) else problems).append(message)
    return problems, ignored
