# <Project>

## About the project

<fill in: what the project is, stack, repository layout (main directories/modules),
where the team's documentation lives, environment specifics (network, private repositories, secrets)>

## Commands

The `verifier`, `regression-checker`, `bug-investigator` and `device-checker` agents don't know their own
commands — they take build, test, lint and app-launch commands from here. If a command is
missing, the agent reports that rather than making one up.

```bash
<build / compile a single module or package>
<all tests>
<tests for a single module or package>
<a single test by name/filter>
<lint>
<launch the app and how to observe the result>
<controlling the running app and capturing evidence: screenshot, log>
```

<fill in: tracker and code hosting — how to read a ticket and an MR/PR (CLI/API, token from env);
agents don't open them in a browser>

<fill in: branches — the base branch (what we branch from and merge into), the task prefix in branch
names (`PROJ-`), how we merge (merge, squash, rebase)>

<fill in: where test-runner reports, linter configs, CI, pre-commit/pre-push hooks live;
what to run only with permission (long, heavy, or side-effecting commands)>

## Tooling

- Project wiki — `<DataRoot>/projects/<Project>/wiki/` (the SessionStart hook
  `wiki_index.sh` puts its index into context), task wiki —
  `<DataRoot>/projects/<Project>/tasks/` (task key like `PROJ-123`).
- Don't add `.claude/skills/`, `.claude/agents/`, `.claude/scripts/`, `.claude/settings.json`
  to git (they are excluded via `.git/info/exclude`). If the project tracks its own
  `CLAUDE.md` or `.claude/settings.json`, the harness lives in `CLAUDE.local.md` and
  `.claude/settings.local.json`.
- Skills:
  - `orchestrate` — plan → execute → verify with subagents for a task (Claude may invoke it on its own, work starts after consent);
  - `check` — user-invoked `/check`: `verifier` and `reviewer` in parallel;
  - `diff-review` — inline review of the current diff, report format in `skills/diff-review/report-format.md`;
  - `commit` — user-invoked `/commit`: commit via `scripts/commit.sh` (one-line title, no list; `Co-Authored-By` not allowed — `COAUTHOR=no`);
  - `finish-task` — closing a task in one pass: squash, rebase, push, task document, report, MR/PR link;
  - `cleanup-branches` — removes local branches and worktrees of closed tasks, only after confirmation;
  - `save-task-context` — task document in the task wiki (Claude may invoke it on its own at the end of a session);
  - `update-wiki` — ingest what was learned into the project wiki (Claude may invoke it on its own at the end of a session);
  - `unit-tests` — test standards; stack-specific libraries are added in the project.
- Agents:
  - `planner` — task plan in `plan.md` in the task folder, doesn't edit code;
  - `verifier` — build/tests/lint for what was touched, read-only;
  - `regression-checker` — mutations: break the code → confirm the target test fails → restore;
  - `bug-investigator` — reproduces the bug and finds the root cause before planning, in its own research worktree;
  - `reviewer` — in-depth review; stack-specific rules are added to the project's `agents/reviewer.md`;
  - `device-checker` — checks behavior in a real run against a step-by-step scenario, doesn't read code.

No confirmed conventions yet — add them here only by agreement.
