import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from lib import common


class DeclareExtensions(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.listed = self.root / ".godot" / "extension_list.cfg"
        patch = mock.patch.object(common, "ROOT", self.root)
        patch.start()
        self.addCleanup(patch.stop)

    def add(self, name: str) -> None:
        path = self.root / "addons" / name / f"{Path(name).name}.gdextension"
        path.parent.mkdir(parents=True)
        path.touch()

    def test_a_clean_clone_gets_the_list(self) -> None:
        self.add("b")
        self.add("a")
        common.declare_extensions()
        expected = "res://addons/a/a.gdextension\nres://addons/b/b.gdextension\n"
        self.assertEqual(self.listed.read_text(encoding="utf-8"), expected)

    def test_a_new_extension_is_added_to_an_old_project(self) -> None:
        self.add("a")
        common.declare_extensions()
        self.add("b")
        common.declare_extensions()
        self.assertIn("b.gdextension", self.listed.read_text(encoding="utf-8"))

    def test_a_correct_list_is_not_touched(self) -> None:
        self.add("a")
        common.declare_extensions()
        before = self.listed.stat().st_mtime_ns
        common.declare_extensions()
        self.assertEqual(self.listed.stat().st_mtime_ns, before)

    def test_it_finds_extensions_in_deeper_folders(self) -> None:
        self.add("a/bin")
        common.declare_extensions()
        self.assertIn("res://addons/a/bin/bin.gdextension", self.listed.read_text(encoding="utf-8"))

    def test_without_extensions_nothing_is_written(self) -> None:
        common.declare_extensions()
        self.assertFalse(self.listed.exists())


class CheckEnd(unittest.TestCase):
    def test_a_normal_end(self) -> None:
        self.assertEqual(common.check_end(common.Run(0, "")), [])

    def test_an_error_code(self) -> None:
        self.assertEqual(common.check_end(common.Run(3, "")), ["the game ended with code 3"])

    def test_a_game_that_does_not_close(self) -> None:
        result = common.Run(-1, "", timed_out=True)
        self.assertEqual(common.check_end(result), ["the game did not close on time"])


class RunWithLimit(unittest.TestCase):
    def python(self, code: str, timeout: float) -> common.Run:
        return common.run([sys.executable, "-u", "-c", code], timeout)

    def test_it_gives_everything_that_was_written_and_the_code(self) -> None:
        code = "import sys; print('a' * 300000); print('b', file=sys.stderr); sys.exit(3)"
        result = self.python(code, 30)
        self.assertEqual((result.code, result.timed_out), (3, False))
        self.assertEqual(result.output, "a" * 300000 + "\nb\n")

    def test_one_that_stops_is_cut_and_says_for_how_long(self) -> None:
        result = self.python("import time; print('here'); time.sleep(60)", 3)
        self.assertEqual((result.code, result.timed_out, result.output), (-1, True, "here\n"))
        self.assertGreater(result.silent_for, 1.5)
        self.assertIn(f"{result.silent_for:.0f} s after", result.limit_message())

    def test_one_that_is_only_slow_was_not_silent(self) -> None:
        code = "import time\nwhile True: print('step'); time.sleep(0.05)"
        result = self.python(code, 3)
        self.assertTrue(result.timed_out)
        self.assertLess(result.silent_for, 1.5)
