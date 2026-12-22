import unittest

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
