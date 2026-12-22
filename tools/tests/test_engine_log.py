import unittest

from lib.engine_log import Allowlist, split_problems


class EngineLog(unittest.TestCase):
    def test_errors_and_warnings_are_found(self) -> None:
        log = 'loading\nERROR: broken\n   at: load (x.cpp:1)\nWARNING: odd\nSCRIPT ERROR: Parse Error: x\n'
        problems, ignored = split_problems(log, Allowlist())
        self.assertEqual(len(problems), 3)
        self.assertIn("x.cpp:1", problems[0])
        self.assertEqual(ignored, [])

    def test_progress_mentioning_errors_is_not_a_problem(self) -> None:
        self.assertEqual(split_problems("0 errors | reimport error_icon.png", Allowlist())[0], [])

    def test_allowlist_ignores_only_its_message(self) -> None:
        allowlist = Allowlist.parse("# comment\nknown noise | Godot 4.7.2 | harmless\n")
        problems, ignored = split_problems("ERROR: known noise\nERROR: other", allowlist)
        self.assertEqual((len(problems), len(ignored)), (1, 1))
        self.assertEqual(allowlist.unused(), [])

    def test_entry_without_reason_is_invalid(self) -> None:
        self.assertEqual(len(Allowlist.parse("known noise | Godot 4.7.2\n").invalid), 1)

    def test_entry_that_matches_nothing_is_reported(self) -> None:
        allowlist = Allowlist.parse("gone | Godot 4.7.2 | fixed upstream")
        split_problems("fine", allowlist)
        self.assertEqual(allowlist.unused(), ["gone"])
