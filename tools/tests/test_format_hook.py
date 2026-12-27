import importlib.util
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from lib.common import ROOT, Run

_spec = importlib.util.spec_from_file_location("hook", ROOT / ".claude/hooks/format_script.py")
hook = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(hook)


class FormatHook(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve()

    def formats(self, name: str) -> bool:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.touch()
        event = json.dumps({"tool_input": {"file_path": str(path)}}).encode()
        with (
            mock.patch.object(hook, "ROOT", self.root),
            mock.patch.object(hook.sys, "stdin", io.TextIOWrapper(io.BytesIO(event))),
            mock.patch.object(hook.common, "gdtoolkit", return_value=[]),
            mock.patch.object(hook.common, "run", return_value=Run(0, "")) as run,
        ):
            self.assertEqual(hook.main(), 0)
        return run.called

    def test_it_formats_the_scripts_of_the_project_and_of_its_copies(self) -> None:
        for name in ("core/a.gd", "builds/worktrees/12/core/a.gd", "builds/worktrees/12/a.gd"):
            self.assertTrue(self.formats(name), name)

    def test_it_does_not_touch_what_is_not_ours(self) -> None:
        names = ("addons/x/a.gd", "builds/worktrees/12/addons/x/a.gd", "core/a.txt")
        for name in names:
            self.assertFalse(self.formats(name), name)
