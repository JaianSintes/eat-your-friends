---
name: start-issue
description: Start working on a GitHub issue of this project. Reads the issue, its document sections and the state of its decisions, and creates the branch from an updated main. Use it whenever a new task begins.
argument-hint: "[issue number]"
---

Start issue $ARGUMENTS. If there is no number, take the next one: see `work-session`.

1. **One task at a time.** `git status` must be clean and `gh pr list` must have no open pull request of another task, except those labelled `needs-author`, which are parked. If there is one, finish it first with `close-pr`.
2. **Healthy main.** `git switch main`, `git pull --ff-only`, and `gh run list --branch main --limit 1`. If main is broken, fixing it comes first.
3. **Read** `gh issue view <n> --comments`. It needs a goal, GIVEN/WHEN/THEN criteria and its scope. If something is missing and the documents answer it, complete the issue. If not, it is a question for the author (see below).
4. **Milestone.** Compare it with `docs/GDD.md` §2.3. Do not start work of a later milestone, except as `docs/CODING_GUIDELINES.md` §9.5 allows: one milestone ahead, when the current one only lacks checks of the author.
5. **Decisions.** Read every linked section and look up every linked ID in `docs/DECISIONS.md`:
   - ABIERTA: do not implement it. It is a question for the author.
   - A CONFIRMAR: implement it as written, easy to change.
   - CERRADA: follow it. To change it, it is a question for the author, with a `decision-change` issue.
   - If two documents contradict each other, follow the order in `CLAUDE.md` and record it in the issue.
6. **Branch.** `git switch -c <feat|fix|chore|docs>/<issue>-<slug>`.
7. **Plan.** Write it as a comment in the issue and go on, without waiting: what you will build, which files, which tests and what only they can check. Rules go first, as pure classes with tests (`docs/CODING_GUIDELINES.md` §7), then scenes and network.

**Questions for the author never stop the session.** Open an issue (`question` or `decision-change`) with the label `needs-author`, the options and your recommendation. Leave out only the part that depends on it, or go on with another issue. Never use a dialog to ask during unattended work.

When the work is finished, use the `close-pr` skill.
