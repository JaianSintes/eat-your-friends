import os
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
        for change in ("application/modify_resources=true", ""):
            text = PRESET.replace("application/modify_resources=false", change)
            self.assertEqual(len(export.check_preset(text)), 1, change)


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

    def test_the_log_has_the_name_of_the_final_build(self) -> None:
        self.folder = export.sibling(self.folder, "new")
        self.check("Godot Engine v4\n", common.Run(0, ""))
        logs = [path.name for path in self.folder.parent.iterdir()]
        self.assertEqual(logs, ["0.1.0-release.log"])

    def test_a_game_that_never_started(self) -> None:
        self.assertEqual(len(self.check("", common.Run(0, ""))), 1)

    def test_a_game_that_ends_badly(self) -> None:
        self.assertEqual(len(self.check("Godot Engine v4\n", common.Run(3, ""))), 1)


class PreviousBuild(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.folder = self.root / "windows" / "0.1.0-release"
        self.new = export.sibling(self.folder, "new")
        self.create(self.folder, "previous")
        patch = mock.patch.object(export, "RELEASE_TIMEOUT", 0.0)
        patch.start()
        self.addCleanup(patch.stop)

    def create(self, folder: Path, content: str) -> None:
        folder.mkdir(parents=True)
        for name in (export.EXECUTABLE, "EatYourFriends.pck"):
            (folder / name).write_text(content, encoding="ascii")

    def contents(self) -> set[str]:
        """Content of every file of the build. More than one is a mix of two builds."""
        files = [path for path in self.folder.iterdir() if path.name != "steam_appid.txt"]
        self.assertEqual(len(files), 2)
        return {path.read_text(encoding="ascii") for path in files}

    def folders(self) -> list[str]:
        return sorted(path.name for path in self.folder.parent.iterdir() if path.is_dir())

    def export(self, code: int = 0, start: tuple[str, ...] = ()) -> int:
        """Run the whole tool with an engine that only writes the files."""

        def check_start(folder: Path) -> list[str]:
            # The one that was just made, not the previous one.
            self.assertEqual((folder / export.EXECUTABLE).read_text(encoding="ascii"), "new")
            return list(start)

        def run(command: list[str], _timeout: float) -> common.Run:
            if "--import" in command:
                return common.Run(0, "")
            target = Path(command[-1]).parent
            for name in (export.EXECUTABLE, "EatYourFriends.pck"):
                (target / name).write_text("new", encoding="ascii")
            return common.Run(code, "")

        with (
            mock.patch("sys.argv", ["export.py"]),
            mock.patch.object(common, "BUILDS", self.root),
            mock.patch.object(common, "check_godot_version"),
            mock.patch.object(common, "declare_extensions"),
            mock.patch.object(common, "godot", return_value="godot"),
            mock.patch.object(common, "run", run),
            mock.patch.object(export, "read_version", return_value="0.1.0"),
            mock.patch.object(export, "check_start", check_start),
            mock.patch.object(export, "can_start", return_value=True),
            mock.patch("builtins.print"),
        ):
            return export.main()

    def test_a_good_export_replaces_it(self) -> None:
        self.assertEqual(self.export(), 0)
        self.assertEqual(self.contents(), {"new"})
        self.assertEqual(self.folders(), ["0.1.0-release"])

    def test_the_first_export_has_nothing_to_replace(self) -> None:
        self.create(self.new, "new")
        first = self.folder.with_name("0.2.0-release")
        export.replace_build(self.new, first)
        self.assertEqual(self.folders(), ["0.1.0-release", "0.2.0-release"])

    def test_a_failed_export_keeps_it(self) -> None:
        self.assertEqual(self.export(code=1), 1)
        self.assertEqual(self.contents(), {"previous"})

    def test_a_build_that_does_not_start_keeps_it(self) -> None:
        self.assertEqual(self.export(start=("ERROR: something",)), 1)
        self.assertEqual(self.contents(), {"previous"})

    def test_a_build_that_is_too_big_keeps_it(self) -> None:
        with mock.patch.object(export, "MAX_SIZE_MIB", 0.0):
            self.assertEqual(self.export(), 1)
        self.assertEqual(self.contents(), {"previous"})

    def test_what_an_interrupted_export_left_does_not_matter(self) -> None:
        for suffix in ("old", "new"):
            self.create(export.sibling(self.folder, suffix), "leftover")
            (export.sibling(self.folder, suffix) / "extra.txt").touch()
        self.assertEqual(self.export(), 0)
        self.assertEqual(self.contents(), {"new"})
        self.assertEqual(self.folders(), ["0.1.0-release"])

    def test_the_only_previous_build_comes_back_after_an_interrupted_export(self) -> None:
        self.folder.rename(export.sibling(self.folder, "old"))
        self.assertEqual(self.export(code=1), 1)
        self.assertEqual(self.contents(), {"previous"})
        self.folder.rename(export.sibling(self.folder, "old"))
        with (
            mock.patch.object(export, "check_preset", return_value=["encrypted"]),
            self.assertRaisesRegex(common.ToolError, "encrypted"),
        ):
            self.export()
        self.assertEqual(self.contents(), {"previous"})

    def test_an_export_works_after_a_failed_one(self) -> None:
        self.export(code=1)
        self.assertEqual(self.export(), 0)
        self.assertEqual(self.contents(), {"new"})

    def test_if_the_new_one_cannot_be_moved_the_previous_one_comes_back(self) -> None:
        self.create(self.new, "new")
        rename = Path.rename

        def fail(source: Path, target: Path) -> Path:
            if source == self.new:
                raise PermissionError
            return rename(source, target)

        with (
            mock.patch.object(Path, "rename", fail),
            self.assertRaisesRegex(common.ToolError, "release.new"),
        ):
            export.replace_build(self.new, self.folder)
        self.assertEqual(self.contents(), {"previous"})

    @unittest.skipUnless(os.name == "nt", "Only Windows protects open files")
    def test_nothing_changes_with_the_game_open(self) -> None:
        self.create(self.new, "new")
        for name in (export.EXECUTABLE, "EatYourFriends.pck"):
            with (
                (self.folder / name).open("rb"),
                self.assertRaisesRegex(common.ToolError, "0.1.0-release$"),
            ):
                export.replace_build(self.new, self.folder)
            self.assertEqual(self.contents(), {"previous"}, name)

    def test_the_message_names_the_leftover_folder_in_use(self) -> None:
        self.create(self.new, "new")
        for suffix in ("old", "new"):
            leftover = export.sibling(self.folder, suffix)
            leftover.mkdir(exist_ok=True)
            with (
                mock.patch.object(export.shutil, "rmtree", side_effect=PermissionError),
                self.assertRaisesRegex(common.ToolError, f"release.{suffix}$"),
            ):
                export.remove_leftover(leftover)

    def test_with_an_invalid_preset_nothing_is_touched(self) -> None:
        with (
            mock.patch.object(export, "check_preset", return_value=["encrypted"]),
            self.assertRaisesRegex(common.ToolError, "encrypted"),
        ):
            self.export()
        self.assertEqual(self.folders(), ["0.1.0-release"])
        self.assertEqual(self.contents(), {"previous"})
