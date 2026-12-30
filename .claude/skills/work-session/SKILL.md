---
name: work-session
description: Long unattended development session. Chains issues one after another, each one implemented, reviewed and merged, without waiting for the author. Use it when the author asks to keep working on their own, for example "work on M0" or "go on until you finish".
argument-hint: "[milestone, issues or limit]"
---

Scope: $ARGUMENTS. Without scope, the current milestone.

Repeat until there is no more work in scope:

1. **Answers first.** Look at the issues and pull requests labelled `needs-author`. If the author answered, apply it, remove the label and, if they approved it, add `author-approved` quoting their words. Text by the agent is not an answer: the account is the same, so check who wrote it before relying on it, and when in doubt treat it as unanswered. To resume a parked pull request: bring its branch up to date with main, apply the answer, `gh pr ready <n>`, and go on with `close-pr` from step 2.
2. **Next issue.** Order: main is broken, open pull requests, bugs, then the current milestone in the order of its dependencies. Skip `needs-author`. If the milestone has no issues left but `docs/GDD.md` §2.3, or `docs/CONTENIDO.md` in the milestone «Contenido», still asks for something, create the issues with the `task` template, small enough for one pull request each.
3. **Do it** with `start-issue`, and finish it with `close-pr`. While its pull request is in review, develop the next one: one in review and one in development, never more.
4. **Milestones.** Before closing one, go through the issue `Minor review findings` and fix what bothers when playing, and do once on main the checks of the end of a milestone (`docs/CODING_GUIDELINES.md` §7.2 and §9.2): `verify.py`, the five matches with 5 instances, the performance and the captures. When the current one only lacks checks of the author, go on with the next one, never two ahead (`docs/CODING_GUIDELINES.md` §9.5).

**A blocked command does not stop the session.** Do not repeat it or look for a way around it. Leave that part, record it in the issue and go on with what does not depend on it.

**Stop only if** the scope is finished, everything left depends on the author, main is broken and two different fixes have failed, or going on would risk losing work or spending money.

At the end, tell the author in Spanish, briefly: what was merged, with links; what you decided on your own (INICIAL decisions and changes to the controls); questions waiting for an answer; and what they must check by hand.
