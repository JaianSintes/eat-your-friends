"""The parts of the barrier that talk to Git and GitHub, with both replaced."""

import io
import json
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest import mock

import merge_pr
from lib.common import ROOT, ToolError
from lib.merge_rules import Change, PullRequest, Review, published_reviews

SHA = "a" * 40
FIRST = Review(SHA, "approve", 0, "review-5-aaaaaa")


class BarrierFromMain(unittest.TestCase):
    def check(self, changed: str, untracked: str) -> None:
        with mock.patch.object(merge_pr.common, "git", side_effect=[changed, untracked]):
            merge_pr.check_barrier_is_from_main()

    def test_identical_folders_pass(self) -> None:
        self.check("", "")

    def test_changed_or_new_files_are_refused(self) -> None:
        for outputs in (("tools/merge_pr.py\n", ""), ("", ".claude/hooks/new.py\n")):
            with self.subTest(outputs=outputs), self.assertRaises(ToolError):
                self.check(*outputs)


class Approval(unittest.TestCase):
    def load(self, description: str, *labels: str) -> int | None:
        answer = json.dumps({"labels": [{"name": name} for name in labels]})
        with mock.patch.object(merge_pr, "gh", return_value=answer):
            return merge_pr.load_approval(description)

    def test_the_issue_needs_the_label(self) -> None:
        self.assertEqual(self.load("Author approval: #4", "task", "author-approved"), 4)
        self.assertIsNone(self.load("Author approval: #4", "task", "needs-author"))

    def test_without_reference_there_is_no_approval(self) -> None:
        self.assertIsNone(self.load("Closes #4", "author-approved"))


class CompleteRun(unittest.TestCase):
    """main() with a pull request that changes the tools."""

    def run_barrier(self, verdict: str, reviewer: str, *earlier: Review) -> tuple[int, list[tuple]]:
        change = Change("tools/verify.py", "a", "b")
        pull = PullRequest("fix: x", True, False, "main", SHA, 0, "success", (change,), None, earlier)
        calls: list[tuple] = []

        def gh(*args: str, text: str | None = None) -> str:
            calls.append((*args, text))
            return '{"state": "MERGED"}'

        options = ["--sha", SHA, "--verdict", verdict, "--serious", "0", "--reviewer", reviewer]
        spec = (ROOT / "docs/TECH_SPEC.md").read_text(encoding="utf-8")
        with (
            mock.patch.object(merge_pr, "gh", gh),
            mock.patch.object(merge_pr, "load_pull", return_value=pull),
            mock.patch.object(merge_pr, "show", return_value=spec),
            mock.patch.object(merge_pr.common, "use_utf8_output"),
            mock.patch("sys.argv", ["merge_pr.py", "5", *options]),
            mock.patch("sys.stdin", mock.Mock(buffer=io.BytesIO(b"report"))),
            redirect_stdout(io.StringIO()),
        ):
            return merge_pr.main(), calls

    def test_first_review_is_published_and_does_not_merge(self) -> None:
        code, calls = self.run_barrier("approve", FIRST.reviewer)
        self.assertEqual((code, len(calls)), (4, 1))
        self.assertEqual(published_reviews([calls[0][-1]]), (FIRST,))

    def test_second_reviewer_merges_the_reviewed_commit(self) -> None:
        code, calls = self.run_barrier("approve", "review-5-bbbbbb", FIRST)
        self.assertEqual(code, 0)
        self.assertEqual(calls[1][:2], ("pr", "merge"))
        self.assertIn(SHA, calls[1])

    def test_the_same_reviewer_twice_does_not_merge(self) -> None:
        code, calls = self.run_barrier("approve", FIRST.reviewer, FIRST)
        self.assertEqual((code, len(calls)), (4, 1))

    def test_asking_for_the_author_does_not_merge(self) -> None:
        code, calls = self.run_barrier("author", "review-5-bbbbbb", FIRST)
        self.assertEqual((code, len(calls)), (3, 1))

    def test_the_reviewer_needs_its_own_folder_of_this_pull_request(self) -> None:
        for name in ("review", "review-6-aaaaaa", "review-5-"):
            with self.subTest(name=name), redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                self.run_barrier("approve", name)
