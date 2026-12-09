---
name: finish-task
description: Closes a task in one pass — squashes the task branch's commits, rebases onto a fresh base, pushes, finalizes the task document (save-task-context), writes a "problem → what was done → result" report into the task folder and gives the link to create the MR/PR. "Interim" mode — a WIP commit, push and a record of where to resume, without a report and MR. Invoke on your own when the user says the task is done, asks to push, or when everything in the plan is done and verified.
argument-hint: "[optional: task number; \"interim\" — push unfinished work]"
---

Argument: $ARGUMENTS

Closing a task goes **in one pass**, without confirming each step: squash your own
commits of the task branch, rebase onto the base, push your own task branch (including
`--force-with-lease`), the task document, the report. Don't ask "push? save? make a
report?" — do it and report at the end. You stop only where it says "stop" below.

The task branch, its base, the commit title format, the tracker and code hosting (and how to
access them — CLI/API) — from the project's `CLAUDE.md`. Whatever isn't there — ask in one question,
don't guess. Don't open the tracker or hosting in a browser.

## Mode

- **Final** (default): "the task is done", "push", "let's close it", or you see yourself that
  everything in the plan is done and verified.
- **Interim**: the user asks to push unfinished work to continue later
  or from another machine. Signs: "push it, I'll continue later", "interim", "save the
  state". In doubt — ask in one question which mode.

## Order — final

1. **Number and base.** Number — from the argument, the conversation or `git branch --show-current`.
   Base — the branch the task was created from (the "Branch per task" rule in the project's `CLAUDE.md`);
   the squash point — the one recorded in "Decisions along the way" of `plan.md` or
   `git merge-base HEAD origin/<base>`.
2. **Tree.** `git status --short`: only the task's files. Someone else's or unclear — stop,
   ask. Subagents must not be working in the checkout at this moment.
3. **Squash.** `git reset --soft <squash point>`, the task's files by name (`git add <paths>`,
   not `-A`), one commit via `.claude/scripts/commit.sh` with a title per the project's
   convention (as in the `commit` skill, `Co-Authored-By` — only if the project allows it).
4. **Rebase.** `git fetch origin <base>` → `git rebase origin/<base>`. A conflict that
   can't be resolved unambiguously — stop, to the user.
5. **Build after the rebase.** If the base changed the touched files since the squash point
   (`git log <point>..origin/<base> -- <paths>`) — run the build and tests of the touched
   modules with the `verifier` agent. If it didn't — not needed.
6. **Fresh review of the full diff.** If the diff was reworked after the last review (fixes for
   findings, late fixes, fixes after the launch check) — run `reviewer` over the
   **whole** task diff again. Findings — as a list to the user, into work only after
   their decision. The diff hasn't changed since the last review — skip the step.
7. **Push.** `git push -u origin <branch>`; the branch is already on the remote with a different history (there was
   a WIP push) — `git push --force-with-lease`. Only your own task branch. A pre-push hook failed
   or the push was rejected — stop, to the user with the error, don't fix it silently.
8. **Task document.** The `save-task-context` skill (material — the task folder: `plan.md`,
   review and check reports, `investigation.md`). If knowledge about how the project is built came up —
   `update-wiki`.
9. **Report** (see below) — into the task folder, send it to the user via `SendUserFile`.
10. **Cleanup.** Stop what was launched for the task (emulators, servers, containers —
    only your own), delete temporary evidence directories outside the task wiki. If the session ran in a
    separate task worktree — remove it (`git worktree remove --force <path>` +
    `git worktree prune`) as the last operation and say that the session should continue from the
    main checkout.
11. **Summary in one message:** the commit hash and title, "pushed", the link to create the
    MR/PR, the path to the report, one line — what went into the task document and the wiki.

**MR/PR.** Build the creation link (target — the base) from the remote address: GitHub —
`https://<host>/<repo>/compare/<base>...<branch>?expand=1`, GitLab —
`https://<host>/<repo>/-/merge_requests/new?merge_request%5Bsource_branch%5D=<branch>&merge_request%5Btarget_branch%5D=<base>`.
Don't create the MR/PR yourself unless the user explicitly asked (then — the hosting CLI from
`CLAUDE.md`, not the browser).

## Order — interim

1. Tree (as item 2 of final). Uncommitted task work — a commit
   `<task prefix> WIP <where we stopped>` via `commit.sh`.
2. Rebase onto a fresh base (as item 4) and push (`--force-with-lease` if the branch is already on the remote).
3. `save-task-context` — status "in progress" with a date, in "Remaining" — the point to
   continue from, and open questions. When continuing, the task document will be read, not
   `plan.md` — move everything needed for continuing into it.
4. No report and no MR/PR. Stop the task's long-lived processes. **Don't remove** the task
   worktree — the task continues; don't delete the check evidence either, the final
   report needs it.
5. Summary: the WIP commit hash, "pushed", what was recorded for continuing.

## Report

File `report.md` in the task folder (`<DataRoot>/projects/<Project>/tasks/<number>/`); a second
report on the same task (returned for rework) — rename the first to `report-1.md`, the new one —
`report-2.md`.

- **Problem** — what was wrong and why (root cause); for a bug — the "before" evidence.
- **What was done** — behaviour and places in the code without listings; key decisions and
  rejected options.
- **Result** — the "after" evidence (screenshots, output), a check table
  (scenario → PASS / not checked with the reason), build, tests, review; what's outside the task.

Evidence — only from real checks (`device-checker`, `bug-investigator`,
`verifier`); none — the report without it, don't invent. The report is an archive: don't add it to
`index.md`/`log.md` and don't read it as context for future tasks — the task's context stays in its
document.
