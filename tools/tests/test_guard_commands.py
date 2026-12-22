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
    "git push --force origin feat/x",
    "git push origin feat/x --force-with-lease",
    "git push -uf origin feat/x",
    "git push origin +feat/x",
    "git push --mirror",
    "git push --no-verify origin feat/x",
    "git commit --no-verify -m x",
    "git commit -n -m x",
    "git config core.hooksPath /dev/null",
    "git -c core.hooksPath=x push origin feat/x",
    "gh pr merge 5 --squash",
    "gh pr view 5 && gh pr merge 5",
    "gh api -X PUT repos/o/r/pulls/5/merge",
    "gh api graphql -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'",
    "gh api graphql -f query='mutation { enablePullRequestAutoMerge(input: {}) { clientMutationId } }'",
    "gh api graphql -f query='mutation { updateRef(input: {}) { clientMutationId } }'",
    "gh api -X PUT repos/{owner}/{repo}/pulls/5/merge",
    "gh api -X PUT 'repos/{owner}/{repo}/pulls/5/merge'",
    "gh api -X PATCH repos/{owner}/{repo}/git/refs/heads/main -f sha=abc",
    "gh api -X PUT repos/{owner}/{repo}/contents/a.md -f message=x",
    "gh api -X PUT repos/o/r/pulls/$N/merge",
    "gh api -X PUT repos/o/r/pulls/${N}/merge",
    "gh pr -R o/r merge 5",
    "gh -R o/r pr merge 5",
    "gh pr --repo=o/r merge 5",
    "{ git push origin main; }",
    "& {git push origin main}",
    "gh api graphql -F query=@merge.graphql",
    'gh api graphql -f query="$(cat merge.graphql)"',
    'gh api graphql -f query="$QUERY"',
    "gh api graphql --input merge.json",
    "gh api -X PATCH repos/o/r/git/refs/heads/main -f sha=abc",
    "gh api repos/o/r/git/refs/heads/main -f sha=abc",
    "gh api --method=DELETE repos/o/r/git/refs/heads/main",
    "gh api -XPUT repos/o/r/contents/a.md -f message=x",
    "gh api /graphql -f query='mutation { mergePullRequest(input: {}) { clientMutationId } }'",
    "gh api https://api.github.com/graphql -f query='{ viewer { login } }'",
    "gh api graphql -f query='{ viewer { login } }'",
    "gh api -X POST repos/o/r/branches/main/rename -f new_name=x",
    "gh api repos/o/r/issues/5/comments -f body=heads",
    "gh api repos/o/r/issues/5/comments --raw-field=body=x",
    "gh api repos/o/r/issues/5/comments --input body.json",
    "gh api -X GET --input body.json repos/o/r/issues",
    "gh api -X patch repos/o/r",
    "gh api -X=DELETE repos/o/r",
    "gh api -iXPUT repos/o/r/pulls/5/merge",
    "gh api -if a=b repos/o/r/issues",
    "gh api --method $METHOD repos/o/r",
    "gh api $OPTIONS repos/o/r",
    "gh api @options",
    "gh api -X GET -X PUT repos/o/r/pulls/5/merge",
    "gh api -H 'X-HTTP-Method-Override: PUT' repos/o/r/pulls/5/merge",
    "gh api --jq -X --method PUT repos/o/r/pulls/5/merge",
    "gh api repos/o/r \\\n  -X PUT",
    "gh api repos/o/r `\n  -X PUT",
    "gh api repos/o/r `\r\n  -X PUT",
    'gh api repos/o/r --jq "a \\"|\\" b" -X PUT',
    'gh api repos/o/r --jq "a `"|`" b" -X PUT',
    "gh api repos/o/r --jq 'a -X PUT",
    'bash -c "gh api -X PUT repos/o/r/pulls/5/merge"',
    "gh pr \\\n  merge 5",
    "git push \\\n  origin main",
    "cd C:\\dir\\\ngit push origin main",
    'R="$(gh api -X PUT repos/o/r/pulls/5/merge)"',
    'echo "$(gh api -X PUT repos/o/r/pulls/5/merge)"',
    'echo "a `gh api -X PUT repos/o/r/pulls/5/merge` b"',
    "if true; then gh api -X PATCH repos/o/r/git/refs/heads/main -f sha=abc; fi",
    "for n in 5; do gh api -X PUT repos/o/r/pulls/$n/merge; done",
    "$r = gh api -X PUT repos/o/r/pulls/5/merge",
    "$r = git push origin main",
    "! gh api -X PUT repos/o/r/pulls/5/merge",
    "echo 5 | xargs -n1 gh api -X PUT repos/o/r/pulls/5/merge",
    "env -u X gh api -X PUT repos/o/r/pulls/5/merge",
    "timeout -k 5 60 gh api -X PUT repos/o/r/pulls/5/merge",
    "eval 'gh api -X PUT repos/o/r/pulls/5/merge'",
    'pwsh -NoProfile -Command "git push origin main"',
    "cmd /c gh api -X PUT repos/o/r/pulls/5/merge",
    'cmd /c "gh api -X PUT repos/o/r/pulls/5/merge"',
    "for n in 5; do gh pr merge $n; done",
    "if true; then git push origin main; fi",
    "while true; do git push origin main; done",
    "python tools/merge_pr.py 5 --dry-run",
    "python tools\\merge_pr.py 5",
    "timeout 60 python3 ./tools/merge_pr.py 5",
    "uv run --project tools python tools/merge_pr.py 5",
    "cd tools && python -m merge_pr 5",
    "python -m tools.merge_pr 5",
    "python -mmerge_pr 5",
    "git push --repo=origin main",
    "git push --repo origin main",
    "git push origin heads/main",
    "git push origin HEAD:heads/main",
    "git switch main && git push",
    "git checkout main; git push origin",
    "git -C . switch main && git push",
    "git switch - && git push",
    "git checkout @{-1} && git push",
    "git switch main 2>/dev/null; git push",
    "git checkout main -- && git push",
    "git switch --create=main && git push",
    "git switch -cmain && git push",
    "git push -o ci.skip origin main",
    "git switch main && git switch feat/y; git push",
)
ALLOWED = (
    "git push -u origin feat/12-main-menu",
    "git push origin main-menu",
    "git push",
    "git commit -m 'docs: explain why git push origin main is blocked'",
    "git commit -F - <<'EOF'\nfix: block gh pr merge\n\ngit push origin main; it's blocked\nEOF",
    "git log origin/main..HEAD",
    "git config core.hooksPath",
    "git config --get core.hooksPath",
    "git push --follow-tags origin feat/x",
    "git switch main && git pull --ff-only",
    "gh pr view 5 --json state",
    "gh api repos/o/r/pulls/5/files",
    "gh api repos/o/r/git/refs/heads/main",
    "gh api repos/{owner}/{repo}/pulls/5/files",
    "gh pr -R o/r view 5",
    "gh api repos/o/r/contents/a.md --jq .sha",
    "gh api -i repos/o/r",
    'R="$(gh api repos/o/r --jq .id)"; echo "$R"',
    "for n in 5 6; do gh api repos/o/r/pulls/$n --jq .state; done",
    'git commit -m "docs: gh api only reads"',
    "if true; then git push -u origin feat/x; fi",
    "gh api --method=get repos/o/r/issues -f state=all",
    "gh api -X HEAD repos/o/r/contents/a.md",
    "gh api repos/o/r/pulls --paginate --jq '.[] | select(.draft) | .number'",
    "gh api repos/o/r/pulls \\\n  --jq '.[].title'",
    "gh api -H 'Accept: application/vnd.github.raw' repos/o/r/contents/a.md",
    "gh api repos/o/r/commits -q '.[0].sha' && gh pr view 5 -X",
    "gh issue comment 5 --body-file - <<'EOF'\nUse \"gh api -X PUT\" and it's \\\"done\\\"\nEOF",
    "gh api -X GET search/issues -f q=main",
    "cat tools/merge_pr.py",
    "git add tools/merge_pr.py",
    "git log -n 5",
    "git switch main && git switch -c feat/y && git push -u origin feat/y",
    "git checkout main -- docs/a.md && git push origin feat/x",
    "git switch -c feat/y main && git push -u origin feat/y",
    "git push origin feat/x 2>&1 | tail -1",
    "git push > out.txt",
    "git switch feat/y && git push origin HEAD",
    "git push --repo=origin feat/x",
    "git push --repo origin feat/x",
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
        for command in (
            "git push",
            "git push origin",
            "git push origin HEAD",
            "git push origin @",
            "git push origin 2>&1",
            "git push origin > out.txt",
            "git push -o ci.skip origin",
            "git push --repo origin",
            "git push -u --repo origin --tags",
            "git push --repo=origin",
            "git push --repo=origin origin",
            "git push origin --repo=origin",
            "git push --repo origin origin HEAD",
            "git push --recurse-submodules check origin",
        ):
            with self.subTest(command=command):
                self.assertIsNotNone(guard.problem_in(command, "", "main"))
                self.assertIsNone(guard.problem_in(command, "", "feat/x"))

    def test_main_is_not_forgotten_before_a_plain_push(self) -> None:
        for command in (
            "git checkout -- README.md && git push",
            "git checkout README.md; git push",
            "git checkout HEAD~1 -- a.txt && git push",
            "git commit -m switch && git push",
            "git add checkout x && git push",
            "git switch feat/none; git push",
            "git checkout feat/none || git push origin HEAD",
        ):
            with self.subTest(command=command):
                self.assertIsNotNone(guard.problem_in(command, "", "main"))

    def test_naming_the_task_branch_always_works(self) -> None:
        command = "git switch -c feat/y && git push -u origin feat/y"
        self.assertIsNone(guard.problem_in(command, "", "main"))

    def test_only_the_reviewer_runs_the_merge_barrier(self) -> None:
        command = "python tools/merge_pr.py 5 --sha x <<'EOF'\nIt's fine\nEOF"
        self.assertIsNotNone(guard.problem_in(command, "", "feat/x"))
        self.assertIsNotNone(guard.problem_in(command, "general-purpose", "feat/x"))
        self.assertIsNone(guard.problem_in(command, "pr-reviewer", "feat/x"))

    def test_the_reviewer_cannot_skip_the_barrier_either(self) -> None:
        self.assertIsNotNone(guard.problem_in("gh pr merge 5", "pr-reviewer", "feat/x"))
        self.assertIsNotNone(guard.problem_in("git push origin main", "pr-reviewer", "feat/x"))
