"""Rules that decide whether a pull request can be merged without the author.

Pure functions over plain data: docs/CODING_GUIDELINES.md section 9.5 is the source.
"""

from __future__ import annotations

import re
from collections.abc import Mapping
from dataclasses import dataclass, field

CI_CHECK = "verify"
CONTROL_FOLDERS = (".claude/", ".github/", "tools/")
CONTROL_FILES = ("CLAUDE.md", "gdlintrc", "docs/CODING_GUIDELINES.md")
TITLE = re.compile(r"(feat|fix|chore|docs|test|refactor|perf|build|ci|style|revert)(\([\w-]+\))?!?: .+")
DECISION = re.compile(r"^\|\s*(B\d+-D\d+)\s*\|")
TEST_FUNCTION = re.compile(r"^\s*(?:static\s+)?func\s+(test_\w+)", re.MULTILINE)
SHARE_ALIKE = re.compile(r"^license:.*\bSA\b", re.MULTILINE | re.IGNORECASE)


@dataclass(frozen=True)
class Change:
    """One changed file. `old` and `new` are None when it did not or does not exist."""

    path: str
    old: str | None = None
    new: str | None = None
    previous_path: str | None = None


@dataclass(frozen=True)
class PullRequest:
    title: str
    is_open: bool
    is_draft: bool
    base: str
    head_sha: str
    behind_by: int
    # Conclusion of the CI check on the head commit. None: it never ran. "": not finished.
    ci_conclusion: str | None
    changes: tuple[Change, ...]


@dataclass(frozen=True)
class Review:
    sha: str
    verdict: str
    serious: int


@dataclass
class Decision:
    refusals: list[str] = field(default_factory=list)
    exceptions: list[str] = field(default_factory=list)

    @property
    def outcome(self) -> str:
        if self.refusals:
            return "REFUSED"
        return "WAITS FOR THE AUTHOR" if self.exceptions else "CAN BE MERGED"


def decide(pull: PullRequest, review: Review, tech_spec: str | None) -> Decision:
    """`tech_spec` is TECH_SPEC.md as it is in main, never the version of the branch."""
    return Decision(find_refusals(pull, review), find_exceptions(pull.changes, tech_spec))


def find_refusals(pull: PullRequest, review: Review) -> list[str]:
    problems: list[str] = []
    if not pull.is_open:
        problems.append("the pull request is not open")
    if pull.is_draft:
        problems.append("the pull request is a draft")
    if pull.base != "main":
        problems.append(f"the base branch is {pull.base}, not main")
    if not TITLE.fullmatch(pull.title):
        problems.append("the title is not a Conventional Commit")
    if review.sha != pull.head_sha:
        problems.append(f"the review is for {review.sha[:7]} and the last commit is {pull.head_sha[:7]}")
    if pull.behind_by > 0:
        problems.append(f"the branch is {pull.behind_by} commits behind main")
    if pull.ci_conclusion is None:
        problems.append(f"the CI check '{CI_CHECK}' does not exist on the last commit")
    elif pull.ci_conclusion == "":
        problems.append(f"the CI check '{CI_CHECK}' has not finished")
    elif pull.ci_conclusion != "success":
        problems.append(f"the CI check '{CI_CHECK}' ended in {pull.ci_conclusion}")
    if review.verdict == "reject":
        problems.append("the reviewer rejects the pull request")
    if review.serious > 0:
        problems.append(f"the reviewer reports {review.serious} serious problems")
    return problems


def find_exceptions(changes: tuple[Change, ...], tech_spec: str | None) -> list[str]:
    """Changes that always wait for the author."""
    found: list[str] = []
    paths = sorted({p for c in changes for p in (c.path, c.previous_path) if p})
    for path in paths:
        if path.startswith(CONTROL_FOLDERS) or path in CONTROL_FILES:
            found.append(f"changes the controls: {path}")
        elif path.startswith("addons/"):
            found.append(f"changes a dependency: {path}")
    found += _unapproved_names(changes, tech_spec)
    for change in changes:
        if change.path == "docs/DECISIONS.md":
            found += [
                f"changes a CERRADA decision: {identifier}"
                for identifier in closed_decisions_changed(change.old or "", change.new or "")
            ]
        if change.path == "docs/TECH_SPEC.md" and _approved(change.old) != _approved(change.new):
            # Otherwise one pull request could approve a name and the next one use it.
            found.append("changes the approved folders or autoloads: docs/TECH_SPEC.md §3, §4")
        if change.path == "project.godot" and _warnings(change.old) != _warnings(change.new):
            found.append("changes the GDScript warning levels")
        if change.path.endswith((".license.txt", "LICENSE_SOURCE.txt")):
            if SHARE_ALIKE.search(change.new or ""):
                found.append(f"uses an amber licence: {change.path}")
    return found + _weakened_tests(changes)


def _unapproved_names(changes: tuple[Change, ...], tech_spec: str | None) -> list[str]:
    folders = approved_folders(tech_spec or "")
    autoloads = approved_autoloads(tech_spec or "")
    if not folders or not autoloads:
        return ["the approved folders and autoloads could not be read from TECH_SPEC.md in main"]
    used = {c.path.split("/")[0] for c in changes if "/" in c.path and c.new is not None}
    found = [f"adds a top-level folder not in TECH_SPEC §3: {name}/" for name in sorted(used - folders)]
    for change in changes:
        if change.path == "project.godot":
            extra = declared_autoloads(change.new or "") - autoloads
            found += [f"adds an autoload not in TECH_SPEC §4: {name}" for name in sorted(extra)]
    return found


def _section(text: str, number: int) -> str:
    match = re.search(rf"^## {number}\. .*?(?=^## |\Z)", text, re.MULTILINE | re.DOTALL)
    return match.group(0) if match else ""


def approved_folders(tech_spec: str) -> set[str]:
    # Only the first level of the tree: deeper lines start with a vertical bar or spaces.
    return set(re.findall(r"^[├└]── ([\w.-]+)/", _section(tech_spec, 3), re.MULTILINE))


def approved_autoloads(tech_spec: str) -> set[str]:
    return set(re.findall(r"^\| `(\w+)` \|", _section(tech_spec, 4), re.MULTILINE))


def _approved(tech_spec: str | None) -> tuple[set[str], set[str]]:
    return approved_folders(tech_spec or ""), approved_autoloads(tech_spec or "")


def declared_autoloads(project: str) -> set[str]:
    match = re.search(r"^\[autoload\]$(.*?)(?=^\[|\Z)", project, re.MULTILINE | re.DOTALL)
    return set(re.findall(r"^(\w+)=", match.group(1), re.MULTILINE)) if match else set()


def _warnings(project: str | None) -> list[str]:
    return sorted(re.findall(r"^gdscript/warnings/.*$", project or "", re.MULTILINE))


def closed_decisions_changed(old: str, new: str) -> list[str]:
    before, after = _decision_rows(old), _decision_rows(new)
    return [
        identifier
        for identifier in sorted(before.keys() | after.keys())
        if before.get(identifier) != after.get(identifier)
        and any("CERRADA" in rows.get(identifier, ()) for rows in (before, after))
    ]


def _decision_rows(text: str) -> Mapping[str, tuple[str, ...]]:
    rows: dict[str, tuple[str, ...]] = {}
    for line in text.splitlines():
        match = DECISION.match(line)
        cells = tuple(cell.strip() for cell in line.strip().strip("|").split("|"))
        # The decision tables have 7 columns; the others only mention the identifiers.
        if match and len(cells) == 7:
            rows[match.group(1)] = cells
    return rows


def _weakened_tests(changes: tuple[Change, ...]) -> list[str]:
    before: dict[str, int] = {}
    after: dict[str, int] = {}
    found: list[str] = []
    for change in changes:
        if not any(p.startswith("tests/") for p in (change.path, change.previous_path or "")):
            continue
        for name in TEST_FUNCTION.findall(change.old or ""):
            before[name] = before.get(name, 0) + 1
        # A test moved out of tests/ no longer runs.
        for name in TEST_FUNCTION.findall(change.new or "") if change.path.startswith("tests/") else ():
            after[name] = after.get(name, 0) + 1
        if (change.new or "").count("do_skip") > (change.old or "").count("do_skip"):
            found.append(f"disables tests: {change.path}")
    found += [f"removes the test {n}" for n in sorted(before) if after.get(n, 0) < before[n]]
    return found
