---
name: cleanup-branches
description: Cleans up local traces of closed tasks — task branches and their worktrees. Shows the list and deletes only after confirmation, never touches the remote repository. Invoke when asked to "clean up old branches" or "remove leftover worktrees".
argument-hint: "[task number — check only this one]"
---

# Cleaning up branches and worktrees of closed tasks

Invocation argument (may be empty): $ARGUMENTS

Works **only on local state**. It doesn't touch remote branches, base branches or branches without the task
prefix.

## 0. What to take from the project's `CLAUDE.md`

- the base branch and the task prefix in branch names;
- the code hosting and how to look at MRs/PRs (CLI or API);
- how tasks are merged (merge, squash, rebase).

No base branch or prefix there — ask and offer to record the answer in `CLAUDE.md`. Don't guess.

## 1. Collect

1. `git fetch --prune <remote>` — updates local refs only. If it fails, stop: nothing is deleted based on
   old data.
2. Task branches: `git for-each-ref --format='%(refname:short) %(upstream:short) %(committerdate:short)' refs/heads/`,
   keep the ones with the task prefix. If a number is given, only that one.
3. Worktrees: `git worktree list --porcelain`. For each one on a task branch,
   `git -C <path> status --porcelain`.
4. For each branch:
   - whether it is on the remote: `git ls-remote --heads <remote> <branch>`;
   - the MR/PR state: merged, closed, open, never existed, unknown (hosting unavailable);
   - commits that exist only here: `git log --oneline <remote>/<base>..<branch>`;
   - the status in `<DataRoot>/projects/<Project>/tasks/<number>/<number>.md`, if the document exists.

## 2. Sort

| Group | Condition |
|---|---|
| **Can be deleted** | the MR/PR is merged and the branch has no newer commits, or all its commits are already in the base |
| **Ask separately** | the MR/PR was closed without merging; there was no MR/PR and the branch isn't on the remote; the state is unknown |
| **Leave alone** | the MR/PR is open; the worktree has uncommitted changes; the worktree is `locked`; the document says the task is in progress; the branch is checked out in the main worktree |

- After a squash or rebase git doesn't consider the branch merged: `git branch --merged` won't list it and
  its commits look "only here". Trust the MR/PR state then, and compare its last commit with the branch tip.
- Not on the remote doesn't mean closed: the branch may never have been pushed.
- The document says "closed" and git disagrees: git is right.

## 3. Show and wait for confirmation

A table: branch | task | MR/PR | on the remote | commits only here | worktree (path, clean or not) | group.
Name separately the branches whose commits will remain only in the reflog after deletion.

Delete exactly what the user confirmed. A "yes" covers the "Can be deleted" group; anything else only by
name. No candidates — say so and finish.

## 4. Delete

1. Record each branch's hash: `git rev-parse <branch>`.
2. `git worktree remove <path>` without `--force`. If it refuses, don't push: report it and skip the branch too.
3. `git branch -D <branch>`, one at a time. `-D`, not `-d`: after a squash `-d` refuses a merged branch too.
4. `git worktree prune`.

Delete the current session's worktree last and warn beforehand: the session will lose its working directory.

## 5. Report

Deleted: branch, hash and the restore command `git branch <branch> <hash>` (works until git prunes the
objects). Kept, and why. The remote was not changed.
