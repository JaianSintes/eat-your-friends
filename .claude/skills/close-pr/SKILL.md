---
name: close-pr
description: Finish the current task. Verifies the project, opens the pull request, waits for CI, launches the independent reviewer and records what the author must check. Use it when the work of an issue is complete.
---

Run it from the task branch, never from `main`.

1. **Definition of done.** Go through the acceptance criteria and the seven checks of `docs/CODING_GUIDELINES.md` §9.1. If one fails, finish the work first. If the change touches the network, it needs a test with 2 or more local instances. Do not claim what you have not checked.
2. **Verify.** `python tools/verify.py`. If it fails, fix the cause. Never relax a check, and never add to `tools/import_allowlist.txt` what can be fixed.
3. **Commit and push.** Conventional Commits, one purpose per commit, only files of the task. If main has moved, merge it into the branch.
4. **Open the pull request** with `gh pr create --base main`, a Conventional Commit title and the sections of `.github/PULL_REQUEST_TEMPLATE.md` filled in. If it exists already, update its description.
5. **Wait for CI:** `gh pr checks <n> --watch`. The check takes a few seconds to appear. If it fails, read `gh run view <run> --log-failed`, fix it and go back to 2.
6. **Launch the reviewer:** the `pr-reviewer` subagent, in a new context, with this prompt and nothing else: `Review pull request #<n>.` Do not explain, justify or anticipate anything. Never run `tools/merge_pr.py` yourself.
7. **Act on the result:**
   - **Merged:** go to 8.
   - **Refused:** fix the serious problems, go back to 2 and launch a new reviewer. **After two rounds without solving them, stop and tell the author.** If you disagree with a problem, say so in the pull request: do not hide it.
   - **Waits for the author:** give the author the link, the reason and what to look at. Do not merge it. Continue with 8 once they have.
8. **After the merge:** `git switch main`, `git pull --ff-only`, delete the local branch, and check that CI on main is green. If main is broken, fixing it comes first; to undo, use `git revert` in a new pull request.
9. **Pending author checks.** Add to the pinned issue with that title one line per item that only a person can check, with the commit, the pull request and the steps. Read the current body first and keep all of it: `gh issue view <id> --json body --jq .body`, then `gh issue edit <id> --body-file -`. If there is nothing to check, add nothing.
10. **Tell the author**, in Spanish: what was merged, the link, and what they have to check.
