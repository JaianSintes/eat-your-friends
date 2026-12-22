import tempfile
import unittest
from pathlib import Path
from unittest import mock

import export
from lib import common

PRESET = (common.ROOT / "export_presets.cfg").read_text(encoding="utf-8")


class Export(unittest.TestCase):
    def test_the_version_is_semantic(self) -> None:
        self.assertEqual(export.read_version('a=1\nconfig/version="0.12.3"\n'), "0.12.3")
        for text in ("", 'config/version="0.1"\n', 'config/version="v1.0.0"\n'):
            with self.assertRaises(common.ToolError):
                export.read_version(text)

    def test_the_project_has_a_version_and_an_app_id(self) -> None:
        project = (common.ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertTrue(export.read_version(project).startswith("0."))
        service = (common.ROOT / "autoloads" / "steam_service.gd").read_text(encoding="utf-8")
        self.assertEqual(export.read_app_id(service), "480")

    def test_the_preset_of_the_project_is_valid(self) -> None:
        self.assertEqual(export.check_preset(PRESET), [])

    def test_nothing_can_be_encrypted(self) -> None:
        for name in ("encrypt_pck", "encrypt_directory"):
            text = PRESET.replace(f"{name}=false", f"{name}=true")
            self.assertEqual(len(export.check_preset(text)), 1, name)

    def test_only_64_bits(self) -> None:
        self.assertEqual(len(export.check_preset(PRESET.replace("x86_64", "x86_32"))), 1)


class CheckStart(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name) / "0.1.0-release"

    def check(self, log: str, result: common.Run) -> list[str]:
        def run(command: list[str], _timeout: float) -> common.Run:
            Path(command[command.index("--log-file") + 1]).write_text(log, encoding="utf-8")
            return result

        with mock.patch.object(common, "run", run):
            return export.check_start(self.folder)

    def test_a_clean_start(self) -> None:
        self.assertEqual(self.check("Godot Engine v4\n", common.Run(0, "")), [])

    def test_an_error_in_the_log(self) -> None:
        problems = self.check("Godot Engine v4\nERROR: something\n", common.Run(0, ""))
        self.assertEqual(problems, ["ERROR: something"])

    def test_a_game_that_never_started(self) -> None:
        self.assertEqual(len(self.check("", common.Run(0, ""))), 1)

    def test_a_game_that_ends_badly(self) -> None:
        self.assertEqual(len(self.check("Godot Engine v4\n", common.Run(3, ""))), 1)

    def test_a_game_that_is_not_there_is_not_running(self) -> None:
        self.assertFalse(export.is_running(self.folder / export.EXECUTABLE))
