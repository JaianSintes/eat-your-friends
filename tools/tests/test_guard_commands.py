import importlib.util
import unittest

from lib.common import ROOT

_spec = importlib.util.spec_from_file_location("guard", ROOT / ".claude/hooks/guard_commands.py")
guard = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(guard)

BLOCKED = (
    "git push origin main",
    "git push origin HEAD:main",
    "git push origin feat/x:refs/heads/main",
    "git push -f origin +main",
    "git -C . push origin main",
    "git -c a.b=c push origin main",
    "git status && git push origin main",
    "git add .; git push -u origin main",
    "(git push origin main)",
    "GIT_TRACE=1 git push origin main",
    'bash -c "git push origin main"',
    "bash <<'EOF'\ngit push origin main\nEOF",
    '& "C:\\Program Files\\Git\\cmd\\git.exe" push origin main',
    "git push --all origin",
    "git push --mirror",
    "git push --no-verify origin feat/x",
    "git commit --no-verify -m x",
    "git commit -n -m x",
    "git config core.hooksPath /dev/null",
    "git -c core.hooksPath=x push origin feat/x",
    "gh pr merge 5 --squash",
    "gh pr view 5 && gh pr merge 5",
    "gh api -X PUT repos/o/r/pulls/5/merge",
    "python tools/merge_pr.py 5 --dry-run",
    "python tools\\merge_pr.py 5",
    "timeout 60 python3 ./tools/merge_pr.py 5",
    "uv run --project tools python tools/merge_pr.py 5",
)
ALLOWED = (
    "git push -u origin feat/12-main-menu",
    "git push origin main-menu",
    "git push",
    "git commit -m 'docs: explain why git push origin main is blocked'",
    "git commit -F - <<'EOF'\nfix: block gh pr merge\n\ngit push origin main; it's blocked\nEOF",
    "git log origin/main..HEAD",
    "git config core.hooksPath",
    "git switch main && git pull --ff-only",
    "gh pr view 5 --json state",
    "gh api repos/o/r/pulls/5/files",
    "cat tools/merge_pr.py",
    "git add tools/merge_pr.py",
    "git log -n 5",
)


class Guard(unittest.TestCase):
    def test_dangerous_commands_are_blocked(self) -> None:
        for command in BLOCKED:
            with self.subTest(command=command):
                self.assertIsNotNone(guard.problem_in(command, "", "feat/x"))

    def test_normal_commands_are_allowed(self) -> None:
        for command in ALLOWED:
            with self.subTest(command=command):
                self.assertIsNone(guard.problem_in(command, "", "feat/x"))

    def test_plain_push_depends_on_the_branch(self) -> None:
        for command in ("git push", "git push origin", "git push origin HEAD"):
            with self.subTest(command=command):
                self.assertIsNotNone(guard.problem_in(command, "", "main"))
                self.assertIsNone(guard.problem_in(command, "", "feat/x"))

    def test_only_the_reviewer_runs_the_merge_barrier(self) -> None:
        command = "python tools/merge_pr.py 5 --sha x <<'EOF'\nIt's fine\nEOF"
        self.assertIsNotNone(guard.problem_in(command, "", "feat/x"))
        self.assertIsNotNone(guard.problem_in(command, "general-purpose", "feat/x"))
        self.assertIsNone(guard.problem_in(command, "pr-reviewer", "feat/x"))

    def test_the_reviewer_cannot_skip_the_barrier_either(self) -> None:
        self.assertIsNotNone(guard.problem_in("gh pr merge 5", "pr-reviewer", "feat/x"))
        self.assertIsNotNone(guard.problem_in("git push origin main", "pr-reviewer", "feat/x"))
