---
name: onboard-project
description: Connect a project to the tooling — an existing one (minimal CLAUDE.md from the code) or a new one (two questions and an empty skeleton); set up the harness from the template, install skills and agents for the stack, pick memories, link. Use when the user wants to start working on a project through the tooling, "connect the project", "set up the harness", asks to add a stack to an already connected project ("add the Android skills"), or from INSTALL.md.
---

# Connecting a project to the tooling

The goal is a working minimum, not full documentation: the wiki and rules will grow on their
own as work goes on. Don't generate wiki pages, and don't write anything into `CLAUDE.md`
that you haven't checked against the files.

## 0. Where things live

```bash
TOOLING="$(cd "$(dirname "$(readlink ~/.claude/skills/onboard-project)")/../../.." && pwd)"
[ -f "$TOOLING/local.env" ] && . "$TOOLING/local.env"
echo "tooling=$TOOLING data=${CLAUDE_DATA:-$HOME/Documents/ai-config} lang=${CLAUDE_TOOLING_LANG:-ru}"
```

If the skill isn't run from a symlink (e.g. it's being read from INSTALL.md), the tooling is
the directory containing `link.sh`. On Windows, run all commands in Git Bash.

## 1. Which project

Ask for the project path if it wasn't given. If they only want stack skills added to a connected
project, go straight to 1c. Otherwise 1a or 1b.

### 1a. The project already exists

1. Is it a git repository? If not, explain that the tooling binds to a git worktree, and
   offer `git init` (only on "yes").
2. If the harness already exists (`$CLAUDE_DATA/projects/<main worktree name>/`), just run
   `"$TOOLING/link.sh" <path>`, offer the stack (1c) if none was installed yet, and go to step 5.
3. Otherwise **first determine the stack and agree on what to install** (section 2), then create the
   harness with one command: `"$TOOLING/link.sh" --init <path>`, or with a stack
   `"$TOOLING/link.sh" --init --stack <stack> <path> <chosen…>`. The order matters: only while the
   harness is being created do stack files take the place of the common ones right away.
4. If `link.sh` printed `tracked in git` or `skip (tracked in git)`, the project keeps its own
   `CLAUDE.md`, `AGENTS.md` or `.claude/...` in git, and `link.sh` leaves them alone. The
   harness instructions then go into `CLAUDE.local.md`, the settings into
   `.claude/settings.local.json`; whatever was skipped (`skip`) isn't connected, so tell the
   user what. Claude Code reads the team's `CLAUDE.md` together with the harness: read it
   and don't duplicate it in the harness. If git has an `AGENTS.md` but no `CLAUDE.md`,
   Claude Code reads `AGENTS.md` only while there's no `CLAUDE.md`, so make `@AGENTS.md` the
   first line of "About the project" in the harness, and ask the user to check with
   `/memory` in a new session that `AGENTS.md` got picked up.
5. Study the project **from the files, not from guesses**: README, build manifests
   (`package.json`, `Cargo.toml`, `pyproject.toml`, `CMakeLists.txt`, `Makefile`,
   `build.gradle*`, `*.sln`/`*.csproj`, `go.mod`, etc.), CI configs, top-level
   directories. For a large repository, hand the overview to a subagent (Explore) and keep
   only the conclusion.
6. In `$CLAUDE_DATA/projects/<name>/CLAUDE.md` fill in only:
   - "About the project": what it is, the stack, the main directories, 3–6 lines;
   - "Commands": commands that are **visible in the files** (manifest scripts, Makefile
     targets, CI steps). If you can't find a command, leave the placeholder and ask the user.
   Leave the other placeholders alone.
7. If a stack was installed, adapt it (section 2, "Adapting"). If not, suggest in a line or two
   what's worth adding (reviewer rules, test libraries in `unit-tests`), without editing; only on
   "yes".

### 1b. The project doesn't exist yet

1. Two questions, no more: **what the project is and why** (a sentence or two) and **the
   stack** (if it's not decided, write that down). Plus where to create the directory.
2. `mkdir`, `git init`. If the named stack is in `link.sh --stacks`, agree on what to install
   (section 2). Then `"$TOOLING/link.sh" --init [--stack <stack>] <path> [chosen…]`. There is nothing to
   adapt to yet: say that adapting comes once there is code ("adapt the skills to the project").
3. Put the user's answers into "About the project" as is. "Commands" stays a placeholder;
   it gets filled in once there's a build.

### 1c. The project is connected, add a stack

1. Agree on what to install per section 2; what's already there is in the harness's `.template-origin`
   (the `stack …` lines).
2. `"$TOOLING/link.sh" --stack <stack> <path> <chosen…>`. The answer for each file:
   - `installed` — installed;
   - `ok`, `keep` — already there, and `keep` was also adapted to the project: leave it alone;
   - `conflict` — the project has such a file and it isn't from the stack. Nothing was changed.
3. For each `conflict` show the difference in substance (what they have that the stack doesn't, and the
   other way round) and ask: keep theirs, merge (recommended if the file was edited for the project) or
   replace.
   - Merge — edit the project's file yourself, add what's missing, don't drop their rules. Insert an
     `agents/<name>.extra.md` addition together with a `<!-- stack: <stack> -->` line before it: that's
     how `link.sh` sees the addition is already there.
   - Replace — the same command with `--replace` and **only these** items; the previous files go to the
     harness's `.stack-backup/`. For an addition `--replace` erases nothing, it appends it at the end.
4. Adapting (section 2), the lines in `CLAUDE.md`, then step 6. Don't ask about the co-author and
   memories again.

## 2. Skills and agents for the stack

**What to install.**

1. `"$TOOLING/link.sh" --stacks` shows which stacks exist and what's in them. There are two sources: the
   public one in the tooling and a personal or internal one in `$CLAUDE_DATA/stacks/`; for the same name
   the data one is used.
2. Read each stack's `STACK.md` (the `about:` lines) and check its signs against the project's files. The
   files decide, not the name. If several fit, offer all of them.
3. Show the user which stack it is and which files gave it away, then one line per item: name and what
   for. Things that don't suit the project (no Compose, so no move to Compose) go last, with the reason.
   Ask: all, some or none. **Don't install without a "yes".**
4. The stack isn't recognised or isn't in the list — say so plainly: "there are no ready skills for
   <stack>, installing the common set". Don't offer another stack "just in case".

**Adapting** — after installation, in the project's copy (`$CLAUDE_DATA/projects/<name>/skills`,
`agents`):

1. Follow the "What to adapt" table in `STACK.md`. Change only what is **visible in the files**:
   libraries, base classes, DI, names. Not found — don't make it up, leave the text and mention it in the
   summary.
2. "Commands" in `CLAUDE.md` come from the stack's `commands.md` draft: real modules and variant, no
   commands for what the project doesn't have.
3. In the "Tooling" section of `CLAUDE.md` add lines for the new skills and agents and fix the
   description of the replaced ones.
4. Don't change files in the tooling itself or in `$CLAUDE_DATA/stacks/`: they are shared by all projects.

## 3. Check the links

`ls -la <path>/CLAUDE.md <path>/.claude/`: the symlinks to the data are in place (`ls -la`
shows `->`). On Windows without Developer Mode `link.sh` uses workarounds, and that's fine:
directories are junctions (also `->`), `CLAUDE.md` is one line `@<path in data>`,
`settings.json` is a hardlink (`link.sh` prints `hardlink:`).

## 4. Co-author in commits

Ask: **should Claude be added as a co-author of commits** (the `Co-Authored-By` trailer)?
Usually a personal project is yes and a work one is no, but the user decides; don't guess from
the name.

- **Yes** — in `$CLAUDE_DATA/projects/<name>/scripts/commit.sh` set `COAUTHOR=yes`, and in the
  `commit` line of the harness `CLAUDE.md` replace `` `Co-Authored-By` not allowed — `COAUTHOR=no` ``
  with `` `Co-Authored-By` allowed (personal project) — as a trailer, `COAUTHOR=yes` ``.
- **No** — leave it as in the template (`COAUTHOR=no`).

## 5. Memories

Show the list from `$TOOLING/memory/_template/<language>/MEMORY.md`, one line per memory,
and ask which ones to take ("all" or "none" are fine). Copy the chosen ones into
`$CLAUDE_DATA/memory/<name>/`, along with a `MEMORY.md` containing only their lines, then
run `"$TOOLING/link.sh" <path>`; it links the memory using the project's real path.

## 6. Summary

Briefly: where the harness is, what was filled in `CLAUDE.md`, which stack skills and agents were
installed, what was changed in them for the project and what remains unconfirmed, whether a co-author is allowed in commits, which questions are still
open, which memories are connected. Remind the user that a new Claude Code session in the
project directory will pick up the harness, but the current one won't.
