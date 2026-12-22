#!/usr/bin/env python3
"""Merge barrier. Only the pr-reviewer subagent runs it.

    python tools/merge_pr.py 12 --sha <reviewed commit> --verdict approve --serious 0 \\
        --reviewer review-12-<random> < report

Reads the review report from standard input, publishes it with the result of the
automatic conditions of docs/CODING_GUIDELINES.md section 9.5, and merges only if
all of them hold. With --dry-run it neither publishes nor merges.

It must run with tools/ and .claude/ as they are in main, so that a pull request
cannot soften the barrier that judges it.

Exit codes: 0 merged (or it could be, with --dry-run), 2 refused, 3 waits for the
author, 4 needs a second independent review.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from typing import Any

from lib import common
from lib.merge_rules import (
    CI_CHECK,
    Change,
    Decision,
    PullRequest,
    Review,
    approval_reference,
    decide,
    other_approvals,
    published_reviews,
    review_marker,
)

APPROVED_LABEL = "author-approved"
EXIT_CODES = {
    "CAN BE MERGED": 0,
    "REFUSED": 2,
    "WAITS FOR THE AUTHOR": 3,
    "NEEDS A SECOND REVIEW": 4,
}


def gh(*args: str, text: str | None = None) -> str:
    result = subprocess.run(
        ["gh", *args], cwd=common.ROOT, input=text, capture_output=True, encoding="utf-8", check=False
    )
    if result.returncode != 0:
        raise common.ToolError(f"gh {' '.join(args[:3])}: {result.stderr.strip()}")
    return result.stdout


def check_barrier_is_from_main() -> None:
    folders = ("--", "tools", ".claude")
    changed = common.git("diff", "--name-only", "origin/main", *folders).split()
    changed += common.git("ls-files", "--others", "--exclude-standard", *folders).split()
    if changed:
        raise common.ToolError(
            f"the barrier must run from an updated main, and these differ: {', '.join(changed[:5])}"
        )


def load_approval(description: str) -> int | None:
    """The issue named in the description, only if it has the approval label."""
    issue = approval_reference(description)
    if issue is None:
        return None
    labels = json.loads(gh("issue", "view", str(issue), "--json", "labels"))["labels"]
    return issue if any(label["name"] == APPROVED_LABEL for label in labels) else None


def load_pull(number: int) -> PullRequest:
    fields = "title,state,isDraft,baseRefName,headRefOid,body,comments"
    info: dict[str, Any] = json.loads(gh("pr", "view", str(number), "--json", fields))
    sha = info["headRefOid"]
    common.git("fetch", "--quiet", "origin", "main", f"refs/pull/{number}/head")
    check_barrier_is_from_main()
    base = common.git("merge-base", "origin/main", sha).strip()
    behind = int(common.git("rev-list", "--count", f"{sha}..origin/main"))
    return PullRequest(
        title=info["title"],
        is_open=info["state"] == "OPEN",
        is_draft=info["isDraft"],
        base=info["baseRefName"],
        head_sha=sha,
        behind_by=behind,
        ci_conclusion=load_ci(sha),
        changes=load_changes(base, sha),
        approval_issue=load_approval(info["body"]),
        earlier_reviews=published_reviews(comment["body"] for comment in info["comments"]),
    )


def load_ci(sha: str) -> str | None:
    path = f"repos/{{owner}}/{{repo}}/commits/{sha}/check-runs?check_name={CI_CHECK}&filter=latest"
    runs = [r for r in json.loads(gh("api", path))["check_runs"] if r["app"]["slug"] == "github-actions"]
    if not runs:
        return None
    # Every run counts: one green run does not hide a red one on the same commit.
    conclusions = [run["conclusion"] or "" for run in runs]
    return next((c for c in conclusions if c != "success"), "success")


def load_changes(base: str, head: str) -> tuple[Change, ...]:
    fields = common.git("diff", "--name-status", "-z", "-M", base, head).split("\0")
    changes: list[Change] = []
    index = 0
    while index < len(fields) and fields[index]:
        status = fields[index][0]
        moved = status in "RC"
        old_path = fields[index + 1]
        path = fields[index + 2] if moved else old_path
        index += 3 if moved else 2
        changes.append(
            Change(
                path=path,
                old=None if status == "A" else show(base, old_path),
                new=None if status == "D" else show(head, path),
                previous_path=old_path if moved else None,
            )
        )
    return tuple(changes)


def show(revision: str, path: str) -> str:
    result = subprocess.run(
        ["git", "show", f"{revision}:{path}"], cwd=common.ROOT, capture_output=True, check=False
    )
    return result.stdout.decode("utf-8", "replace") if result.returncode == 0 else ""


def summary(decision: Decision, pull: PullRequest, review: Review) -> str:
    lines = [f"### Merge barrier: {decision.outcome}", f"Reviewed commit: {review.sha}"]
    lines += [f"- Refused: {reason}" for reason in decision.refusals]
    lines += [f"- For the author: {reason}" for reason in decision.for_author]
    lines += [f"- Approved by the author in #{pull.approval_issue}: {r}" for r in decision.approved]
    lines += [f"- Two reviews: {reason}" for reason in decision.controls[:20]]
    if len(decision.controls) > 20:
        lines.append(f"- … and {len(decision.controls) - 20} more")
    if decision.controls:
        lines.append(f"- Other reviewers that approve this commit: {len(other_approvals(pull, review))}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Merge a reviewed pull request.")
    parser.add_argument("number", type=int)
    parser.add_argument("--sha", required=True, help="full hash of the reviewed commit")
    parser.add_argument("--verdict", required=True, choices=["approve", "reject", "author"])
    parser.add_argument("--serious", required=True, type=int, help="unresolved serious problems")
    parser.add_argument("--reviewer", required=True, help="name of your own temporary folder")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    common.use_utf8_output()
    if not re.fullmatch(r"[0-9a-f]{40}", args.sha) or args.serious < 0:
        parser.error("--sha needs the 40 characters and --serious cannot be negative")
    if not re.fullmatch(rf"review-{args.number}-\w{{6,}}", args.reviewer):
        parser.error(f"--reviewer needs the name of your folder: review-{args.number}-<random>")
    report = "" if args.dry_run else sys.stdin.buffer.read().decode("utf-8").strip()
    if not args.dry_run and not report:
        parser.error("the review report is missing from standard input")

    pull = load_pull(args.number)
    review = Review(args.sha, args.verdict, args.serious, args.reviewer, pull.approval_issue or 0)
    decision = decide(pull, review, show("origin/main", "docs/TECH_SPEC.md"))
    text = summary(decision, pull, review)
    print(text)
    if not args.dry_run:
        body = f"{report}\n\n---\n{text}\n\n{review_marker(review)}\n"
        gh("pr", "comment", str(args.number), "--body-file", "-", text=body)
    if decision.outcome != "CAN BE MERGED":
        return EXIT_CODES[decision.outcome]
    if args.dry_run:
        print("Dry run: nothing was published or merged.")
        return 0
    subject = f"{pull.title} (#{args.number})"
    options = ["--squash", "--match-head-commit", args.sha, "--subject", subject]
    gh("pr", "merge", str(args.number), *options)
    state = json.loads(gh("pr", "view", str(args.number), "--json", "state"))["state"]
    if state != "MERGED":
        raise common.ToolError(f"GitHub accepted the merge but the state is {state}")
    print("MERGED")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except common.ToolError as problem:
        sys.exit(f"MERGE FAILED: {problem}")
