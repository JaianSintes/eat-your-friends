import unittest

from lib.content_checks import LICENSE_FIELDS, check_licenses, check_translations

LICENSE = "\n".join(f"{name}: x" for name in LICENSE_FIELDS if name != "origin")


class Translations(unittest.TestCase):
    def test_complete_table_passes(self) -> None:
        self.assertEqual(check_translations("keys,en,es\nUI_OK,Accept,Aceptar\n"), [])

    def test_missing_language_fails(self) -> None:
        self.assertIn("'es'", check_translations("keys,en,es\nUI_OK,Accept,\n")[0])
        self.assertIn("'es'", check_translations("keys,en,es\nUI_OK,Accept\n")[0])

    def test_repeated_or_invalid_key_fails(self) -> None:
        table = "keys,en,es\nUI_OK,a,b\nUI_OK,a,b\nbad key,a,b\n"
        self.assertEqual(len(check_translations(table)), 2)

    def test_wrong_header_or_empty_file_fails(self) -> None:
        self.assertTrue(check_translations("keys,en\nUI_OK,a\n"))
        self.assertTrue(check_translations(""))


class Licenses(unittest.TestCase):
    def check(self, files: dict[str, str], credits: str = "") -> list[str]:
        return check_licenses(files, files.__getitem__, credits)

    def test_asset_without_licence_fails(self) -> None:
        self.assertEqual(len(self.check({"assets/art/sm_pan.glb": ""})), 1)

    def test_sidecars_and_other_folders_are_ignored(self) -> None:
        self.assertEqual(self.check({"assets/a.png.import": "", "ui/icon.gd": ""}), [])

    def test_original_asset_needs_no_credit(self) -> None:
        files = {"assets/a.png": "", "assets/a.png.license.txt": f"{LICENSE}\norigin: original"}
        self.assertEqual(self.check(files), [])

    def test_third_party_asset_needs_credit(self) -> None:
        files = {"assets/a.png": "", "assets/a.png.license.txt": f"{LICENSE}\norigin: third_party"}
        self.assertIn("CREDITS.md", self.check(files)[0])
        self.assertEqual(self.check(files, "| assets/a.png |"), [])

    def test_pack_licence_covers_its_folder(self) -> None:
        files = {
            "assets/pack/a.png": "",
            "assets/pack/b.png": "",
            "assets/pack/LICENSE_SOURCE.txt": f"{LICENSE}\norigin: third_party",
        }
        self.assertEqual(self.check(files, "| assets/pack |"), [])

    def test_empty_field_or_unknown_origin_fails(self) -> None:
        files = {"assets/a.png": "", "assets/a.png.license.txt": "title:\norigin: found it"}
        problems = self.check(files)
        self.assertTrue(any("'title'" in problem for problem in problems))
        self.assertTrue(any("origin must be" in problem for problem in problems))
