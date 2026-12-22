import unittest
from dataclasses import replace

from lib.common import ROOT
from lib.merge_rules import (
    Change,
    PullRequest,
    Review,
    approved_autoloads,
    approved_folders,
    decide,
)

TECH_SPEC = (ROOT / "docs" / "TECH_SPEC.md").read_text(encoding="utf-8")
SHA = "a" * 40
GOOD = PullRequest(
    title="feat(chef): add grab",
    is_open=True,
    is_draft=False,
    base="main",
    head_sha=SHA,
    behind_by=0,
    ci_conclusion="success",
    changes=(Change("gameplay/capture/grab_rules.gd", new="extends RefCounted"),),
)
APPROVED = Review(SHA, "approve", 0)
ROW = "| B3-D13 | Agarre | {} | {} | GDD §5.2 | Autor | 2026-12-18 |\n"


class Refusals(unittest.TestCase):
    def outcome(self, review: Review = APPROVED, **changes: object) -> str:
        return decide(replace(GOOD, **changes), review, TECH_SPEC).outcome  # type: ignore[arg-type]

    def test_good_pull_request_can_be_merged(self) -> None:
        self.assertEqual(self.outcome(), "CAN BE MERGED")

    def test_red_ci_is_refused_even_with_a_favourable_review(self) -> None:
        self.assertEqual(self.outcome(ci_conclusion="failure"), "REFUSED")

    def test_missing_unfinished_or_skipped_ci_is_refused(self) -> None:
        for conclusion in (None, "", "cancelled", "skipped", "neutral"):
            with self.subTest(conclusion=conclusion):
                self.assertEqual(self.outcome(ci_conclusion=conclusion), "REFUSED")

    def test_unfavourable_review_is_refused(self) -> None:
        self.assertEqual(self.outcome(Review(SHA, "reject", 0)), "REFUSED")
        self.assertEqual(self.outcome(Review(SHA, "approve", 1)), "REFUSED")

    def test_commit_pushed_after_the_review_is_refused(self) -> None:
        self.assertEqual(self.outcome(Review("b" * 40, "approve", 0)), "REFUSED")

    def test_wrong_state_is_refused(self) -> None:
        for change in (
            {"is_open": False},
            {"is_draft": True},
            {"base": "other"},
            {"behind_by": 1},
            {"title": "Added things"},
        ):
            with self.subTest(change=change):
                self.assertEqual(self.outcome(**change), "REFUSED")


class Exceptions(unittest.TestCase):
    def outcome(self, *changes: Change, tech_spec: str | None = TECH_SPEC) -> str:
        return decide(replace(GOOD, changes=changes), APPROVED, tech_spec).outcome

    def assert_waits(self, *changes: Change) -> None:
        self.assertEqual(self.outcome(*changes), "WAITS FOR THE AUTHOR")

    def assert_merges(self, *changes: Change) -> None:
        self.assertEqual(self.outcome(*changes), "CAN BE MERGED")

    def test_controls_wait(self) -> None:
        for path in (
            ".claude/settings.json",
            "tools/verify.py",
            ".github/workflows/ci.yml",
            "CLAUDE.md",
            "gdlintrc",
            "docs/CODING_GUIDELINES.md",
        ):
            with self.subTest(path=path):
                self.assert_waits(Change(path, old="a", new="b"))

    def test_moving_a_control_away_waits(self) -> None:
        self.assert_waits(Change("core/utils/x.py", "a", "a", previous_path="tools/x.py"))

    def test_dependency_waits(self) -> None:
        self.assert_waits(Change("addons/other/plugin.gd", new="x"))

    def test_approved_folders_and_autoloads_do_not_wait(self) -> None:
        project = '[autoload]\n\nEventBus="*res://autoloads/event_bus.gd"\n'
        self.assert_merges(
            Change("project.godot", "", project),
            Change("autoloads/event_bus.gd", new="x"),
            Change("network/transport.gd", new="x"),
        )

    def test_unlisted_folder_waits(self) -> None:
        self.assert_waits(Change("scripts/thing.gd", new="x"))

    def test_unlisted_autoload_waits(self) -> None:
        project = '[autoload]\n\nScoreKeeper="*res://autoloads/score_keeper.gd"\n\n[debug]\n'
        self.assert_waits(Change("project.godot", "", project))

    def test_changing_the_approved_lists_waits(self) -> None:
        path = "docs/TECH_SPEC.md"
        folder = TECH_SPEC.replace("├── core/\n", "├── core/\n├── scripts/\n")
        autoload = TECH_SPEC.replace("| `EventBus` |", "| `ScoreKeeper` | x | y |\n| `EventBus` |", 1)
        self.assertNotIn(TECH_SPEC, (folder, autoload))
        self.assert_waits(Change(path, TECH_SPEC, folder))
        self.assert_waits(Change(path, TECH_SPEC, autoload))
        self.assert_waits(Change(path, TECH_SPEC, None))

    def test_other_changes_in_the_tech_spec_do_not_wait(self) -> None:
        edited = TECH_SPEC.replace("100 ms de retraso", "120 ms de retraso")
        self.assertNotEqual(edited, TECH_SPEC)
        self.assert_merges(Change("docs/TECH_SPEC.md", TECH_SPEC, edited))

    def test_nothing_is_approved_without_the_lists(self) -> None:
        change = Change("network/transport.gd", new="x")
        self.assertEqual(self.outcome(change, tech_spec=None), "WAITS FOR THE AUTHOR")

    def test_closed_decision_waits_and_initial_one_does_not(self) -> None:
        closed = ROW.format("1,8 m", "CERRADA")
        initial = ROW.format("1,8 m", "INICIAL")
        path = "docs/DECISIONS.md"
        self.assert_waits(Change(path, closed, ROW.format("2,5 m", "CERRADA")))
        self.assert_waits(Change(path, closed, ""))
        self.assert_waits(Change(path, initial, closed))
        self.assert_merges(Change(path, initial, ROW.format("2,5 m", "INICIAL")))

    def test_removed_or_disabled_tests_wait(self) -> None:
        test = "func test_grab_range() -> void:\n\tpass\n"
        path = "tests/unit/test_grab.gd"
        self.assert_waits(Change(path, test, None))
        self.assert_waits(Change(path, test, ""))
        self.assert_waits(Change(path, test, test.replace("()", "(do_skip := true)")))
        self.assert_waits(Change("core/test_grab.gd", test, test, previous_path=path))
        self.assert_merges(Change(path, test, test + test.replace("range", "angle")))
        self.assert_merges(Change("tests/unit/test_hold.gd", test, test, previous_path=path))

    def test_relaxed_warnings_wait(self) -> None:
        level = "gdscript/warnings/untyped_declaration={}\n"
        self.assert_waits(Change("project.godot", level.format(2), level.format(0)))

    def test_share_alike_licence_waits(self) -> None:
        path = "assets/art/sm_pan.glb.license.txt"
        self.assert_waits(Change(path, new="title: Pan\nlicense: CC-BY-SA 4.0\n"))
        self.assert_merges(Change(path, new="title: Sand\nlicense: CC-BY 4.0\n"))


class TechSpecLists(unittest.TestCase):
    def test_lists_are_read_from_the_real_document(self) -> None:
        self.assertEqual(len(approved_autoloads(TECH_SPEC)), 6)
        folders = approved_folders(TECH_SPEC)
        self.assertTrue({"autoloads", "gameplay", "network", "tests", "assets"} <= folders)
        self.assertNotIn("state_machine", folders)
