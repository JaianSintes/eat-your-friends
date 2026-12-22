---
name: start-issue
description: Start working on a GitHub issue of this project. Reads the issue, its document sections and the state of its decisions, and creates the branch from an updated main. Use it whenever a new task begins.
argument-hint: "[issue number]"
---

Start issue $ARGUMENTS. If there is no number, show `gh issue list` and ask which one.

1. **One task at a time.** `git status` must be clean and `gh pr list` must have no open pull request of another task. If not, stop and tell the author.
2. **Healthy main.** `git switch main`, `git pull --ff-only`, and `gh run list --branch main --limit 1`. If main is broken, fixing it comes first.
3. **Read** `gh issue view <n> --comments`. It needs a goal, GIVEN/WHEN/THEN criteria and its scope. If something is missing, propose the text and wait.
4. **Milestone.** Compare it with `docs/GDD.md` §2.3. Do not start work of a later milestone, nor a new milestone while `Pending author checks` has unchecked items of the current one.
5. **Decisions.** Read every linked section and look up every linked ID in `docs/DECISIONS.md`:
   - ABIERTA: stop and ask.
   - A CONFIRMAR: implement it as written, easy to change.
   - CERRADA: follow it. To change it, open a `decision-change` issue and wait.
   - If two documents contradict each other, tell the author and follow the order in `CLAUDE.md`.
6. **Branch.** `git switch -c <feat|fix|chore|docs>/<issue>-<slug>`.
7. **Plan.** Tell the author, in Spanish: what you will build, which files, which tests and what only they can check. Rules go first, as pure classes with tests (`docs/CODING_GUIDELINES.md` §7), then scenes and network.

When the work is finished, use the `close-pr` skill.
