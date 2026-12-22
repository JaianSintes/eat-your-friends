#!/usr/bin/env python3
"""Prepare a fresh clone. Safe to repeat.

Installs the Python tools, declares the Godot extensions and activates the versioned Git hooks, which block direct
pushes to main and keep Git LFS working.
"""

from __future__ import annotations

import shutil
import subprocess
import sys

from lib import common


def main() -> int:
    common.use_utf8_output()
    common.check_godot_version()
    common.git("lfs", "version")
    uv = shutil.which("uv")
    if not uv:
        raise common.ToolError("uv was not found. See README.md.")
    subprocess.run([uv, "sync", "--frozen", "--project", str(common.TOOLS)], check=True)
    common.git("config", "core.hooksPath", "tools/git_hooks")
    common.declare_extensions()
    print("Ready. Run `python tools/verify.py`.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"SETUP FAILED: {problem}")
