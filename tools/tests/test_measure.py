import os
import subprocess
import tempfile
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

    def test_the_memory_of_every_process_is_read(self) -> None:
        rows = '"Game.exe","1","Console","1","2.048 KB"\n"Game.exe","2","Console","1","4.096 KB"\n'
        for output, expected in ((rows, [2.0, 4.0]), ("INFO: no tasks\n", [])):
            answer = subprocess.CompletedProcess([], 0, output, "")
            with mock.patch.object(subprocess, "run", return_value=answer):
                self.assertEqual(measure.read_memory("IMAGENAME eq Game.exe"), expected)

    @unittest.skipUnless(os.name == "nt", "tasklist belongs to Windows")
    def test_windows_gives_the_memory_of_this_process(self) -> None:
        memory = measure.read_memory(f"PID eq {os.getpid()}")
        self.assertEqual(len(memory), 1)
        self.assertGreater(memory[0], 1.0)

    def test_a_game_that_ends_badly_does_not_pass(self) -> None:
        for code, expected in ((0, 0), (3, 1)):
            self.assertEqual(self.measure(common.Run(code, "")), expected, code)

    def measure(self, end: common.Run) -> int:
        """Run the whole tool with a game that only writes a good result."""
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        log = Path(folder.name) / "measure" / "measure.log"

        def run(command: list[str], _timeout: float) -> common.Run:
            if "--import" in command:
                return common.Run(0, "")
            values = {name: value for name, value in GOOD.items() if name != "ram_mib"}
            log.write_text(f"PERF_RESULT {measure.json.dumps(values)}\n", encoding="utf-8")
            return end

        watch = mock.Mock(highest=GOOD["ram_mib"])
        with (
            mock.patch("sys.argv", ["measure.py"]),
            mock.patch.object(measure, "LOG", log),
            mock.patch.object(measure, "check_platform"),
            mock.patch.object(measure, "MemoryWatch", return_value=watch),
            mock.patch.object(common, "BUILDS", Path(folder.name)),
            mock.patch.object(common, "check_godot_version"),
            mock.patch.object(common, "declare_extensions"),
            mock.patch.object(common, "godot", return_value="godot"),
            mock.patch.object(common, "run", run),
            mock.patch("builtins.print"),
        ):
            return measure.main()
