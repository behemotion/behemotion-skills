---
name: working-in-worktrees
description: Sets up or confirms an isolated git workspace before feature work — detects an existing linked worktree, prefers the runtime's native worktree mechanism, falls back to an ignored project-local git worktree, installs dependencies and checks a green test baseline. Use when starting feature work that should not touch the current branch, before executing an implementation plan, or when asked to create, use or set up a git worktree or isolated workspace.
---

# Working in worktrees

Detect existing isolation first, then use the runtime's own worktree
mechanism, then fall back to plain git. Never create a second layer of
isolation on top of one that already exists.

```
- [ ] 1. Detect existing isolation
- [ ] 2. Get consent (if not already isolated or pre-authorised)
- [ ] 3. Create the workspace (native mechanism, else git fallback)
- [ ] 4. Install dependencies
- [ ] 5. Verify a green baseline
- [ ] 6. Report
```

## 1. Detect existing isolation

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)
git branch --show-current
git rev-parse --show-superproject-working-tree   # non-empty = submodule
```

- `GIT_DIR != GIT_COMMON` and not a submodule → already in a linked worktree.
  Do not create another; go to step 4. Report the path and branch, or note
  "detached HEAD, externally managed — a branch is needed at landing time".
- Otherwise (normal checkout, or a submodule, which also shows
  `GIT_DIR != GIT_COMMON`) → continue.

## 2. Consent

If the user or project instructions already state a worktree preference,
follow it. Otherwise ask: "Set up an isolated worktree? It protects your
current branch." Declined → work in place and go to step 4.

## 3. Create the workspace

**3a. Native mechanism first.** If the runtime offers its own way to create a
worktree (a worktree command, flag, or built-in action), use it and go to
step 4. It owns placement, branching and cleanup; a manual `git worktree add`
alongside it creates state the runtime cannot see or clean up.

**3b. Git fallback** — only without a native mechanism.

Location, first match wins:

1. A worktree directory named in user or project instructions.
2. An existing `.worktrees/` at the project root (preferred), else `worktrees/`.
3. Default: `.worktrees/` at the project root.

For a project-local directory, verify it is ignored before creating anything:

```bash
git check-ignore -q .worktrees || git check-ignore -q worktrees
```

Not ignored → add it to `.gitignore` and commit that first. An unignored
worktree directory gets its whole tree committed into the repo.

```bash
git worktree add "<location>/<branch>" -b "<branch>"
cd "<location>/<branch>"
```

Permission error (sandbox) → tell the user worktree creation was blocked and
continue in the current directory.

## 4. Install dependencies

Detect from project files and run the matching setup, for example:

| File | Setup |
|---|---|
| `package.json` | `npm install` (or the lockfile's manager) |
| `pyproject.toml` | `uv sync` / `poetry install` (match the lockfile) |
| `requirements.txt` | `pip install -r requirements.txt` |
| `Cargo.toml` | `cargo build` |
| `go.mod` | `go mod download` |

Prefer the project's own documented setup command when one exists.

## 5. Verify a green baseline

Run the project's test suite. Failing → report the failures and ask whether
to proceed or investigate; a dirty baseline makes every later failure
ambiguous. Passing → report.

## 6. Report

```
Worktree ready at <full path> on branch <branch>
Tests passing (<N> tests, 0 failures)
Ready to implement <feature>
```

Integration and worktree cleanup happen at the end through skill `land-clean`.

## Red flags

- Skipping step 1 because you are "obviously" not in a worktree — runtime-made
  isolation and submodules both fool eyeballing.
- Running `git worktree add` when a native mechanism exists.
- Assuming the worktree directory is ignored — run `git check-ignore`.
- Deferring the baseline test run.
