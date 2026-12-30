---
name: start-issue
description: Start working on a GitHub issue of this project. Reads the issue, its document sections and the state of its decisions, and creates its worktree and branch from an updated main. Use it whenever a new task begins.
argument-hint: "[issue number]"
---

Start issue $ARGUMENTS. If there is no number, take the next one: see `work-session`.

1. **One in review, one in development.** `gh pr list` can have one open pull request of another task, in review, besides those labelled `needs-author`, which are parked. If it was rejected, correct it first with `close-pr`. While it is in review, take only an issue that does not depend on it and does not touch its scenes or resources. If there is none, wait for the reviewer.
2. **Updated main.** `git fetch origin`. If you know that main is broken, fixing it comes first.
3. **Read** `gh issue view <n> --comments`. It needs a goal, GIVEN/WHEN/THEN criteria and its scope. If something is missing and the documents answer it, complete the issue. If not, it is a question for the author (see below).
4. **Milestone.** Compare it with `docs/GDD.md` §2.3. Do not start work of a later milestone, except as `docs/CODING_GUIDELINES.md` §9.5 allows: one milestone ahead, when the current one only lacks checks of the author.
5. **Decisions.** Read every linked section and look up every linked ID in `docs/DECISIONS.md`:
   - ABIERTA: do not implement it. It is a question for the author.
   - A CONFIRMAR: implement it as written, easy to change.
   - CERRADA: follow it. To change it, it is a question for the author, with a `decision-change` issue.
   - If two documents contradict each other, follow the order in `CLAUDE.md` and record it in the issue.
6. **Worktree.** `git worktree add builds/worktrees/<issue> -b <feat|fix|chore|docs>/<issue>-<slug> origin/main`, from the main checkout, and `python tools/setup.py` inside it. Work only there. The main checkout, the first one of `git worktree list`, stays clean and on `main`: the merge barrier runs from it.
7. **Plan.** Write it as a comment in the issue and go on, without waiting: what you will build, which files and what only they can check. Rules go first, as pure classes, then scenes and network. Most issues add no test: `docs/CODING_GUIDELINES.md` §7.1 says when one is worth it.

**Questions for the author never stop the session.** Open an issue (`question` or `decision-change`) with the label `needs-author`, the options and your recommendation. Leave out only the part that depends on it, or go on with another issue. Never use a dialog to ask during unattended work.

When the work is finished, use the `close-pr` skill.
