"""Runs the real Git hook against a throwaway remote in a temporary folder."""

import subprocess
import tempfile
import unittest
from pathlib import Path

from lib.common import TOOLS


class PrePushHook(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(folder.cleanup)
        self.work = Path(folder.name) / "work"
        remote = Path(folder.name) / "remote.git"
        self.git("init", "-q", "--bare", str(remote), cwd=Path(folder.name))
        self.git("init", "-q", "-b", "feat/x", str(self.work), cwd=Path(folder.name))
        self.git("config", "core.hooksPath", (TOOLS / "git_hooks").as_posix())
        self.git("remote", "add", "origin", remote.as_posix())
        identity = ("-c", "user.name=t", "-c", "user.email=t@example.invalid")
        self.git(*identity, "commit", "-q", "--allow-empty", "-m", "x")

    def git(self, *args: str, cwd: Path | None = None) -> None:
        subprocess.run(["git", *args], cwd=cwd or self.work, check=True, capture_output=True)

    def push(self, target: str) -> subprocess.CompletedProcess[str]:
        command = ["git", "push", "origin", target]
        return subprocess.run(command, cwd=self.work, capture_output=True, text=True, check=False)

    def test_push_to_main_is_blocked(self) -> None:
        result = self.push("HEAD:refs/heads/main")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("BLOCKED", result.stderr)

    def test_push_to_a_task_branch_is_allowed(self) -> None:
        result = self.push("feat/x")
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
