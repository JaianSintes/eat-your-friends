import unittest
from dataclasses import replace

from lib.common import ROOT
from lib.merge_rules import (
    Change,
    PullRequest,
    Review,
    approval_reference,
    approved_addons,
    approved_autoloads,
    approved_folders,
    count_reviews,
    decide,
    review_marker,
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

    def test_a_rejected_commit_cannot_be_rescued_by_another_review(self) -> None:
        self.assertEqual(self.outcome(earlier_rejections=1, earlier_approvals=1), "REFUSED")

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


class SpecialChanges(unittest.TestCase):
    def outcome(self, *changes: Change, tech_spec: str | None = TECH_SPEC, **state: int) -> str:
        return decide(replace(GOOD, changes=changes, **state), APPROVED, tech_spec).outcome

    def assert_waits(self, *changes: Change) -> None:
        """Waits for the author, and stops waiting with the approval."""
        self.assertEqual(self.outcome(*changes), "WAITS FOR THE AUTHOR")
        approved = self.outcome(*changes, approval_issue=9, earlier_approvals=1)
        self.assertEqual(approved, "CAN BE MERGED")

    def assert_two_reviews(self, *changes: Change) -> None:
        self.assertEqual(self.outcome(*changes), "NEEDS A SECOND REVIEW")
        self.assertEqual(self.outcome(*changes, earlier_approvals=1), "CAN BE MERGED")

    def assert_merges(self, *changes: Change) -> None:
        self.assertEqual(self.outcome(*changes), "CAN BE MERGED")

    def test_controls_need_two_reviews(self) -> None:
        for path in (
            ".claude/settings.json",
            "tools/verify.py",
            ".github/workflows/ci.yml",
            "CLAUDE.md",
            "gdlintrc",
            "docs/CODING_GUIDELINES.md",
        ):
            with self.subTest(path=path):
                self.assert_two_reviews(Change(path, old="a", new="b"))

    def test_moving_a_control_away_needs_two_reviews(self) -> None:
        self.assert_two_reviews(Change("core/utils/x.py", "a", "a", previous_path="tools/x.py"))

    def test_only_unapproved_dependencies_wait(self) -> None:
        for path in ("addons/other/plugin.gd", "addons/other.gdextension", "addons/gdUnit4.gd"):
            with self.subTest(path=path):
                self.assert_waits(Change(path, new="x"))
        self.assert_two_reviews(Change("addons/godotsteam/godotsteam.gdextension", new="x"))

    def test_approval_of_the_author_does_not_replace_the_reviews(self) -> None:
        change = Change("tools/verify.py", "a", "b")
        self.assertEqual(self.outcome(change, approval_issue=9), "NEEDS A SECOND REVIEW")

    def test_the_summary_keeps_what_the_author_approved(self) -> None:
        pull = replace(GOOD, changes=(Change("addons/other/a.gd", new="x"),), approval_issue=9)
        self.assertEqual(len(decide(pull, APPROVED, TECH_SPEC).approved), 1)

    def test_a_second_review_does_not_replace_the_author(self) -> None:
        change = Change("addons/other/plugin.gd", new="x")
        self.assertEqual(self.outcome(change, earlier_approvals=5), "WAITS FOR THE AUTHOR")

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
        addon = TECH_SPEC.replace("godotsteam/, gdUnit4/", "godotsteam/, gdUnit4/, other/")
        autoload = TECH_SPEC.replace("| `EventBus` |", "| `ScoreKeeper` | x | y |\n| `EventBus` |", 1)
        self.assertNotIn(TECH_SPEC, (folder, autoload, addon))
        self.assert_waits(Change(path, TECH_SPEC, folder))
        self.assert_waits(Change(path, TECH_SPEC, autoload))
        self.assert_waits(Change(path, TECH_SPEC, addon))
        self.assert_waits(Change(path, TECH_SPEC, None))

    def test_other_changes_in_the_tech_spec_do_not_wait(self) -> None:
        edited = TECH_SPEC.replace("100 ms de retraso", "120 ms de retraso")
        self.assertNotEqual(edited, TECH_SPEC)
        self.assert_merges(Change("docs/TECH_SPEC.md", TECH_SPEC, edited))

    def test_nothing_is_approved_without_the_lists(self) -> None:
        change = Change("network/transport.gd", new="x")
        self.assertEqual(self.outcome(change, tech_spec=None, approval_issue=9), "REFUSED")

    def test_closed_decision_waits_and_initial_one_does_not(self) -> None:
        closed = ROW.format("1,8 m", "CERRADA")
        initial = ROW.format("1,8 m", "INICIAL")
        path = "docs/DECISIONS.md"
        self.assert_waits(Change(path, closed, ROW.format("2,5 m", "CERRADA")))
        self.assert_waits(Change(path, closed, ""))
        self.assert_waits(Change(path, initial, closed))
        self.assert_merges(Change(path, initial, ROW.format("2,5 m", "INICIAL")))

    def test_removed_or_disabled_tests_need_two_reviews(self) -> None:
        test = "func test_grab_range() -> void:\n\tpass\n"
        path = "tests/unit/test_grab.gd"
        self.assert_two_reviews(Change(path, test, None))
        self.assert_two_reviews(Change(path, test, ""))
        self.assert_two_reviews(Change(path, test, test.replace("()", "(do_skip := true)")))
        self.assert_two_reviews(Change("core/test_grab.gd", test, test, previous_path=path))
        self.assert_merges(Change(path, test, test + test.replace("range", "angle")))
        self.assert_merges(Change("tests/unit/test_hold.gd", test, test, previous_path=path))

    def test_relaxed_warnings_need_two_reviews(self) -> None:
        level = "gdscript/warnings/untyped_declaration={}\n"
        self.assert_two_reviews(Change("project.godot", level.format(2), level.format(0)))

    def test_share_alike_licence_waits(self) -> None:
        path = "assets/art/sm_pan.glb.license.txt"
        self.assert_waits(Change(path, new="title: Pan\nlicense: CC-BY-SA 4.0\n"))
        self.assert_merges(Change(path, new="title: Sand\nlicense: CC-BY 4.0\n"))


class PublishedReviews(unittest.TestCase):
    def test_only_favourable_reviews_of_the_same_commit_count(self) -> None:
        comments = [
            "good\n\n" + review_marker(SHA, "approve", 0) + "\n",
            review_marker("b" * 40, "approve", 0),
            review_marker(SHA, "reject", 1),
            review_marker(SHA, "approve", 2),
            f"quoted {review_marker(SHA, 'approve', 0)} in the middle",
        ]
        self.assertEqual(count_reviews(comments, SHA), (1, 2))

    def test_approval_reference_must_be_its_own_line(self) -> None:
        self.assertEqual(approval_reference("Closes #3\nAuthor approval: #12\n"), 12)
        self.assertIsNone(approval_reference("No Author approval: #12 is needed"))
        self.assertIsNone(approval_reference("Author approval: #…"))


class TechSpecLists(unittest.TestCase):
    def test_lists_are_read_from_the_real_document(self) -> None:
        self.assertEqual(len(approved_autoloads(TECH_SPEC)), 6)
        self.assertEqual(approved_addons(TECH_SPEC), {"godotsteam", "gdUnit4"})
        folders = approved_folders(TECH_SPEC)
        self.assertTrue({"autoloads", "gameplay", "network", "tests", "assets"} <= folders)
        self.assertNotIn("state_machine", folders)
