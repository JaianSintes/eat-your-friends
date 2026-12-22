"""Rules that decide whether a pull request can be merged.

Pure functions over plain data: docs/CODING_GUIDELINES.md section 9.5 is the source.
"""

from __future__ import annotations

import re
from collections.abc import Iterable, Mapping
from dataclasses import dataclass, field

CI_CHECK = "verify"
CONTROL_FOLDERS = (".claude/", ".github/", "tools/")
CONTROL_FILES = ("CLAUDE.md", "gdlintrc", "docs/CODING_GUIDELINES.md")
TITLE = re.compile(r"(feat|fix|chore|docs|test|refactor|perf|build|ci|style|revert)(\([\w-]+\))?!?: .+")
DECISION = re.compile(r"^\|\s*(B\d+-D\d+)\s*\|")
TEST_FUNCTION = re.compile(r"^\s*(?:static\s+)?func\s+(test_\w+)", re.MULTILINE)
MARKER = re.compile(
    r"<!-- merge-barrier sha=(?P<sha>\w+) verdict=(?P<verdict>\w+) serious=(?P<serious>\d+)"
    r" approval=(?P<approval>\d+) reviewer=(?P<reviewer>[\w-]+) -->\Z"
)
AUTHOR_DOCUMENTS = ("docs/DECISIONS.md", "docs/TECH_SPEC.md")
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
    # Issue with the approval of the author that the description names, if it is valid.
    approval_issue: int | None = None
    # Reviews already published, for any commit.
    earlier_reviews: tuple[Review, ...] = ()


@dataclass(frozen=True)
class Review:
    sha: str
    verdict: str
    serious: int
    # Name of the temporary folder of the reviewer: different for each one.
    reviewer: str
    # Approval that the description named at the time. 0: none.
    approval: int = 0

    @property
    def is_favourable(self) -> bool:
        return self.verdict == "approve" and self.serious == 0


@dataclass
class Decision:
    refusals: list[str] = field(default_factory=list)
    for_author: list[str] = field(default_factory=list)
    # Matters of the author that an issue already approves.
    approved: list[str] = field(default_factory=list)
    controls: list[str] = field(default_factory=list)
    has_second_review: bool = False

    @property
    def outcome(self) -> str:
        if self.refusals:
            return "REFUSED"
        if self.for_author:
            return "WAITS FOR THE AUTHOR"
        if self.controls and not self.has_second_review:
            return "NEEDS A SECOND REVIEW"
        return "CAN BE MERGED"


def decide(pull: PullRequest, review: Review, tech_spec: str | None) -> Decision:
    """`tech_spec` is TECH_SPEC.md as it is in main, never the version of the branch."""
    refusals = find_refusals(pull, review)
    if not all(_approved(tech_spec or "")):
        refusals.append("the approved lists could not be read from TECH_SPEC.md in main")
    matters = find_author_matters(pull.changes, tech_spec)
    return Decision(
        refusals=refusals,
        for_author=([] if pull.approval_issue else matters) + find_author_requests(pull, review),
        approved=matters if pull.approval_issue else [],
        controls=find_control_changes(pull.changes, tech_spec),
        has_second_review=bool(other_approvals(pull, review)),
    )


def review_marker(review: Review) -> str:
    """Hidden line that lets the next review find this one."""
    return (
        f"<!-- merge-barrier sha={review.sha} verdict={review.verdict} serious={review.serious}"
        f" approval={review.approval} reviewer={review.reviewer} -->"
    )


def published_reviews(comments: Iterable[str]) -> tuple[Review, ...]:
    matches = (MARKER.search(comment.rstrip()) for comment in comments)
    return tuple(
        Review(m["sha"], m["verdict"], int(m["serious"]), m["reviewer"], int(m["approval"]))
        for m in matches
        if m
    )


def other_approvals(pull: PullRequest, review: Review) -> set[str]:
    """Other reviewers that approve this commit. Repeating a review does not add one."""
    same_commit = (r for r in pull.earlier_reviews if r.sha == pull.head_sha and r.is_favourable)
    return {r.reviewer for r in same_commit} - {review.reviewer}


def find_author_requests(pull: PullRequest, review: Review) -> list[str]:
    """Reviews of this commit that ask for the author and have no later approval."""
    if review.verdict == "author":
        return ["the reviewer asks for the author, see the report"]
    for earlier in pull.earlier_reviews:
        # The same approval does not answer whoever already found it insufficient.
        answered = pull.approval_issue and pull.approval_issue != earlier.approval
        if earlier.sha == pull.head_sha and earlier.verdict == "author" and not answered:
            return ["another review of this commit asks for the author, see its report"]
    return []


def approval_reference(description: str) -> int | None:
    match = re.search(r"^Author approval: #(\d+)\s*$", description, re.MULTILINE)
    return int(match.group(1)) if match else None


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
    earlier = [r for r in pull.earlier_reviews if r.sha == pull.head_sha]
    if any(r.verdict == "reject" or r.serious > 0 for r in earlier):
        problems.append("another review rejects this same commit: it needs a new commit")
    if review.verdict == "reject":
        problems.append("the reviewer rejects the pull request")
    if review.serious > 0:
        problems.append(f"the reviewer reports {review.serious} serious problems")
    return problems


def find_control_changes(changes: tuple[Change, ...], tech_spec: str | None) -> list[str]:
    """Changes to what watches over the project. They need two independent reviews."""
    found: list[str] = []
    addons = approved_addons(tech_spec or "")
    for path in _paths(changes):
        if path.startswith(CONTROL_FOLDERS) or path in CONTROL_FILES:
            found.append(f"changes the controls: {path}")
        elif _addon(path) in addons:
            found.append(f"changes an approved dependency: {path}")
    for change in changes:
        if change.path == "project.godot" and _warnings(change.old) != _warnings(change.new):
            found.append("changes the GDScript warning levels")
    return found + _weakened_tests(changes)


def find_author_matters(changes: tuple[Change, ...], tech_spec: str | None) -> list[str]:
    """Changes that only the author can approve, in an issue."""
    folders = approved_folders(tech_spec or "")
    autoloads = approved_autoloads(tech_spec or "")
    addons = approved_addons(tech_spec or "")
    used = {c.path.split("/")[0] for c in changes if "/" in c.path and c.new is not None}
    found = [f"adds a top-level folder not in TECH_SPEC §3: {name}/" for name in sorted(used - folders)]
    new_addons = {_addon(path) for path in _paths(changes)} - addons - {None}
    found += [f"adds a dependency not in TECH_SPEC §3: {name}" for name in sorted(map(str, new_addons))]
    for change in changes:
        old, new = change.old or "", change.new or ""
        if change.previous_path in AUTHOR_DOCUMENTS:
            found.append(f"moves a document of the author: {change.previous_path}")
        elif change.path == "docs/DECISIONS.md":
            closed = closed_decisions_changed(old, new)
            found += [f"changes a CERRADA decision: {identifier}" for identifier in closed]
        elif change.path == "docs/TECH_SPEC.md" and _approved(old) != _approved(new):
            # Otherwise one pull request could approve a name and the next one use it.
            found.append("changes the approved lists: docs/TECH_SPEC.md §3, §4")
        elif change.path == "project.godot":
            extra = declared_autoloads(new) - autoloads
            found += [f"adds an autoload not in TECH_SPEC §4: {name}" for name in sorted(extra)]
        elif change.path.endswith((".license.txt", "LICENSE_SOURCE.txt")) and SHARE_ALIKE.search(new):
            found.append(f"uses an amber licence: {change.path}")
    return found


def _paths(changes: tuple[Change, ...]) -> list[str]:
    return sorted({path for c in changes for path in (c.path, c.previous_path) if path})


def _addon(path: str) -> str | None:
    """Name of the addon. A loose file counts as an addon with its own name."""
    parts = path.split("/")
    return parts[1] if parts[0] == "addons" and len(parts) > 1 else None


def _section(text: str, number: int) -> str:
    match = re.search(rf"^## {number}\. .*?(?=^## |\Z)", text, re.MULTILINE | re.DOTALL)
    return match.group(0) if match else ""


def approved_folders(tech_spec: str) -> set[str]:
    # Only the first level of the tree: deeper lines start with a vertical bar or spaces.
    return set(re.findall(r"^[├└]── ([\w.-]+)/", _section(tech_spec, 3), re.MULTILINE))


def approved_autoloads(tech_spec: str) -> set[str]:
    return set(re.findall(r"^\| `(\w+)` \|", _section(tech_spec, 4), re.MULTILINE))


def approved_addons(tech_spec: str) -> set[str]:
    line = re.search(r"^[├└]── addons/(.*)$", _section(tech_spec, 3), re.MULTILINE)
    return set(re.findall(r"([\w.-]+)/", line.group(1))) if line else set()


def _approved(tech_spec: str) -> tuple[set[str], ...]:
    return approved_folders(tech_spec), approved_autoloads(tech_spec), approved_addons(tech_spec)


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
