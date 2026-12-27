---
name: close-pr
description: Finish the current task. Verifies the project, opens the pull request, launches the independent reviewer, acts on its result and records what the author must check. Use it when the work of an issue is complete.
---

Run it from the worktree of the task, never from `main`. Nothing here waits for the author.

1. **Definition of done.** Go through the acceptance criteria and the seven checks of `docs/CODING_GUIDELINES.md` §9.1. If one fails, finish the work first: that some do not block the merge is not a reason to skip them. If the change touches the network, it needs a test with 2 or more local instances. Do not claim what you have not checked.
2. **Verify.** `python tools/verify.py`. If it fails, fix the cause. Never relax a check, and never add to `tools/import_allowlist.txt` what can be fixed.
3. **Commit and push.** Conventional Commits, one purpose per commit, only files of the task. If another pull request is in review, stop here until it is merged or parked: the barrier asks for a branch up to date with main. If main has moved, merge it into the branch and verify again.
4. **Open the pull request** with `gh pr create --base main`, a Conventional Commit title and the sections of `.github/PULL_REQUEST_TEMPLATE.md` filled in. If it exists already, update its description. If the author approved something this pull request needs (§9.5), add a line `Author approval: #<issue>`; that issue must have the label `author-approved`. Add that label only when the author has approved it with their own words, and quote them in the issue.
5. **Launch the reviewer** at once, without waiting for the CI: it waits by itself. First bring the main checkout up to date (`git pull --ff-only` there, on `main`), because the barrier runs from it and the definition of the reviewer has to be the one of `main`, and do not touch it until the reviewer finishes. Then the `pr-reviewer` subagent, in a new context, with this prompt and nothing else: `Review pull request #<n>.` Do not explain, justify or anticipate anything. Never run `tools/merge_pr.py` yourself.
6. **Go on meanwhile.** In a work session, begin the next issue with `start-issue`, in its own worktree. Do not push to the branch in review, and do not measure performance until the reviewer finishes: it would spoil the result.
7. **Act on the result:**
   - **Merged:** go to 8.
   - **Needs a second review:** launch another new reviewer with the same prompt, on the same commit, after the first one has finished. Say nothing about the first one.
   - **Refused:** it comes before the issue in development. Go back to its worktree, fix the serious problems, go back to 2 and launch a new reviewer. If the CI failed, read `gh run view <run> --log-failed`. **After five rejected rounds, park it:** turn it into a draft (`gh pr ready <n> --undo`), label it `needs-author`, explain the disagreement in a comment and go on with another issue. If you disagree with a problem, say so in the pull request: do not hide it.
   - **Waits for the author:** if the approval was missing, open the question with the label `needs-author`, link it, park the pull request in the same way and go on with another issue.
8. **After the merge:** bring the main checkout up to date, then `git worktree remove builds/worktrees/<issue>` and `git branch -D <branch>`, from outside that worktree. Merge `origin/main` into the branch in development. There is no CI on main: its code is the one that has just passed. If main turns out to be broken, fixing it comes first; to undo, use `git revert` in a new pull request.
9. **Minor problems.** Add the ones worth fixing to the pinned issue `Minor review findings`, one line each, with the pull request. They are fixed together before the milestone closes. Leave out what is only a matter of taste.
10. **Pending author checks.** Add to the pinned issue with that title one line per item that only a person can check, with the commit, the pull request and the steps. In both issues, read the current body first and keep all of it: `gh issue view <id> --json body --jq .body`, then `gh issue edit <id> --body-file -`. If there is nothing to check, add nothing.
11. **Go on** with the next issue in a work session. Otherwise tell the author, in Spanish: what was merged, the link, and what they have to check.
