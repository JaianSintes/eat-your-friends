"""The parts of the barrier that talk to Git and GitHub, with both replaced."""

import json
import unittest
from unittest import mock

import merge_pr
from lib.common import ToolError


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
