import unittest
from pathlib import Path
from unittest import mock

import measure
from lib import common

SIZE = "1920x1080"
GOOD = {"size": SIZE, "average_ms": 2.0, "ram_mib": 500.0, "vram_mib": 300.0}


class Measure(unittest.TestCase):
    def test_memory_has_a_separator_that_depends_on_the_language(self) -> None:
        for number in ("204.800 KB", "204,800 K", "204\u00a0800 KB"):
            row = f'"godot.exe","1234","Console","1","{number}"'
            self.assertEqual(measure.parse_memory(row), 200.0)

    def test_the_process_is_found_by_its_number_or_by_its_name(self) -> None:
        self.assertEqual(measure.find_process(None, "Godot\nPERF_PID 12\n"), "PID eq 12")
        self.assertEqual(measure.find_process(None, "Godot\n"), "")
        self.assertEqual(measure.find_process(Path("a/Game.exe"), ""), "IMAGENAME eq Game.exe")

    def test_the_result_is_read_among_other_lines(self) -> None:
        output = 'Godot\nPERF_RESULT {"average_ms": 2.5}\nbye\n'
        self.assertEqual(measure.parse_result(output), {"average_ms": 2.5})

    def test_values_within_the_limits_pass(self) -> None:
        self.assertEqual(measure.find_problems(dict(GOOD), SIZE), [])

    def test_each_limit_is_checked(self) -> None:
        for name, limit in measure.LIMITS.items():
            self.assertEqual(len(measure.find_problems({**GOOD, name: limit + 0.1}, SIZE)), 1, name)

    def test_what_was_not_measured_is_a_problem(self) -> None:
        self.assertEqual(len(measure.find_problems({}, SIZE)), 1)
        self.assertEqual(len(measure.find_problems({**GOOD, "ram_mib": 0.0}, SIZE)), 1)

    def test_another_size_is_a_problem(self) -> None:
        self.assertEqual(len(measure.find_problems({**GOOD, "size": "2560x1440"}, SIZE)), 1)

    def test_it_does_not_measure_with_the_game_already_open(self) -> None:
        with (
            mock.patch("sys.argv", ["measure.py", "--exe", __file__]),
            mock.patch.object(measure, "check_platform"),
            mock.patch.object(measure, "read_memory", return_value=[300.0]),
            mock.patch.object(common, "check_godot_version"),
            mock.patch.object(common, "run") as run,
            self.assertRaisesRegex(common.ToolError, "already open"),
        ):
            measure.main()
        run.assert_not_called()
