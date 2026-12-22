"""The project settings must not bring back what stopped the unattended sessions."""

import json
import unittest

from lib.common import ROOT


class ProjectPermissions(unittest.TestCase):
    def test_nothing_asks_nor_replaces_the_auto_mode(self) -> None:
        settings = json.loads((ROOT / ".claude/settings.json").read_text(encoding="utf-8"))
        # An `ask` rule stops the session even in auto mode, also inside a compound command.
        self.assertNotIn("ask", settings["permissions"])
        self.assertNotIn("defaultMode", settings["permissions"])
