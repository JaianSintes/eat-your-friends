"""PostToolUse hook for Edit and Write: formats a GDScript file and reports lint problems."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COPIES = ("builds", "worktrees")
sys.path.insert(0, str(ROOT / "tools"))

from lib import common  # noqa: E402


def main() -> int:
    event = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    path = Path(event.get("tool_input", {}).get("file_path", "")).resolve()
    if path.suffix != ".gd" or not path.is_file() or not path.is_relative_to(ROOT):
        return 0
    parts = path.relative_to(ROOT).parts
    # The copies of the project for each task are inside the main one.
    if parts[:2] == COPIES:
        parts = parts[3:]
    if parts[0] == "addons":
        return 0
    messages: list[str] = []
    try:
        for program in ("gdformat", "gdlint"):
            result = common.run(common.gdtoolkit(program, str(path)), 30)
            if result.code != 0:
                messages.append(f"{program}:\n{result.output.strip()}")
    except common.ToolError as problem:
        messages.append(str(problem))
    if messages:
        print(json.dumps({"decision": "block", "reason": "\n".join(messages)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
