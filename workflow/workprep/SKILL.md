---
name: workprep
description: Makes a git repo ready for the next feature rather than only reporting on it: finishes in-flight work (push, PR, merge, release, deploy) after one confirmation, removes leftover worktrees and merged branches, and ends on a fresh base branch. Use when the user runs /workprep or asks to get the repo clean and ready to start new work.
---

# Workprep — Make the repo ready for the next feature

**The result of this skill is a READY repo.** A report is not the result. The skill is
finished when a fresh audit shows every check ✅, or when the only things left are ones
the user alone can do, named exactly.

READY means: all finished work is on the production branch and deployed, nothing is left
half-way (no open PR, no unpushed commit, no unmerged branch), no leftovers (worktrees,
merged branches, stashes, stray files), and the checkout is on an up-to-date base branch.

The flow is: audit → plan → one confirmation → do everything → audit again.

## Phase 1 — Refresh

```bash
git fetch --all --prune
git remote show origin | sed -n 's/.*HEAD branch: //p'   # default branch, usually main
```

Read the repo's `CLAUDE.md` / `GITEA.md` / `DEPLOY.md` (or `AGENTS.md`, `README.md`) for
the branch flow (e.g. feature → `staging` → `main`), how a change is released, and how
deploys are recorded. Call the production branch `BASE` below. Also read
`.claude/scheduled_tasks.lock` if present. If it shows another live session, say so and
stop. Do not clean up under a running agent.

Take the forge's `<owner>/<repo>` from `git remote get-url origin`, never from the docs:
repos get renamed, and a forge redirects the old name for reads but drops writes.

## Phase 2 — Audit

| # | Check | Command(s) | Clean when |
|---|---|---|---|
| 1 | Worktrees | `git worktree list --porcelain`; for each: `git -C <path> status --porcelain` | only the main worktree remains |
| 2 | Working tree | `git status --porcelain --untracked-files=all` | empty |
| 3 | Stashes | `git stash list` | empty |
| 4 | Local branches | `git branch -vv`; `git branch --no-merged origin/$BASE` | only `BASE` (and long-lived branches) remain. **Squash-merge fallback:** a branch is merged if its PR is merged, or `git cherry origin/$BASE <branch>` prints no `+` lines, or `git diff origin/$BASE <branch> -- $(git diff --name-only origin/$BASE...<branch>)` is empty |
| 5 | Unpushed work | `git log --branches --not --remotes --oneline` | empty |
| 6 | Gone upstreams | `git branch -vv \| grep ': gone]'` | none |
| 7 | Remote branches | `git branch -r --no-merged origin/$BASE` | only long-lived branches (`staging`, etc.) |
| 8 | Release lag | `git log --oneline origin/$BASE..origin/staging` (if a staging branch exists) | empty, or `git diff origin/$BASE origin/staging` is empty |
| 9 | Open PRs | the Gitea MCP server's `list_repo_pull_requests` tool (state open), or `gh pr list` on GitHub | none of the user's left open |
| 10 | Deployed | the method `DEPLOY.md` names; e.g. GitOps: read the pin file (`prod/<repo>.yaml` in the gitops repo) and compare its sha with `git rev-parse origin/$BASE` | the prod sha equals the tip of `origin/$BASE`, or the commits in between change no deployable files |
| 11 | Checkout | `git branch --show-current`; `git status -sb` | on `BASE`, level with `origin/$BASE` |

If a check cannot run (no network, MCP down), fix the cause or mark it **UNKNOWN**. Unknown
is not ready. Never infer "deployed" from "merged"; read the pin.

## Phase 3 — Plan and confirm once

Turn every failing check into the steps that fix it, in the order they must run. Group
them in three kinds:

**A. Safe cleanup — do without asking.** Nothing is lost.

- `git worktree remove <path>` for a clean worktree whose branch is merged; `git worktree prune`
- `git branch -d <branch>` for a branch merged into `origin/$BASE`
- `git checkout $BASE && git pull --ff-only`

**B. Finishing in-flight work — do after one confirmation.** These are outward-facing
or discard commits. Follow the repo's own flow from Phase 1; do not invent one.

- `git branch -D <branch>` for a branch check 4's squash-merge fallback shows merged
  (name the PR or the empty diff that proves it)
- push an unpushed branch and open its PR
- merge an open PR of the user's whose checks are green
- deploy staging and check the result, where the flow has a staging step
- open and merge the release PR (`staging` → `BASE`)
- deploy production by the method `DEPLOY.md` names, then read the pin back
- `git push origin --delete <branch>` for a merged remote branch

**C. Leftovers only the user can judge — ask per item.** Untracked files, uncommitted
changes, stashes, and branches with commits that have no PR. For each one offer:
commit it and send it through the flow (it joins group B), keep it as an accepted
exception, or remove it. An accepted exception counts as clean and is shown as
`✅ … (kept: <what>)`.

Show the plan and ask the user **once**: one question for group B as a whole (run all /
pick steps / none), and one multi-choice question per kind of group C leftover.
Say plainly what a release carries: name every PR and every migration that would go to
production with it. If a standing instruction (CLAUDE.md, memory) already authorises a
step, do not ask for it again.

If the audit is already all ✅, skip to Phase 5.

## Phase 4 — Make it ready

Run group A, then the confirmed steps of B and C, in dependency order: finish and merge
first, release and deploy next, delete branches and worktrees last, check out `BASE` at
the end. Do not ask again between steps. Wait for CI and for deploy runs instead of
stopping; verify each one before the next (checks green, pin moved, `DEPLOY.md`'s own
post-deploy checks).

**Gitea writes.** Where the Gitea MCP cannot open or merge a PR, use the REST API
(`<gitea>/api/v1/repos/<owner>/<repo>/pulls`, `…/pulls/<n>/merge`, `…/commits/<sha>/status`)
with the credential from `git credential fill`. Write a request body or a parser to a file
in the scratch directory, not inline. Never print `%{redirect_url}` or any URL from an
authenticated request: curl writes the credential into it. Run the wait for CI as a
background script that exits on every final state (`success`, `failure`, `error`).

Stop a step, not the skill, when it cannot go on: red CI, a failed deploy, a merge
conflict, or a denied permission. Keep doing every step that does not depend on it, then
report the stuck step as a blocker with the exact command or click the user needs.

**Never, under any choice:** discard changes, drop a stash, delete an untracked file or
delete an unmerged branch unless the user picked "remove" for that named item; force-push;
merge a PR that is not the user's or whose checks are red; edit a deploy pin by hand.

## Phase 5 — Audit again and report

Repeat Phase 2 in full. The verdict comes from this second audit only. Output exactly
this shape:

```
Workprep — <repo> @ <current branch>   (<date>)

✅ Worktrees        only main worktree
✅ Local branches   only main (deleted: fix/foo, docs/bar)
✅ Deploy           prod pin cffc6f8 = origin/main
✅ Working tree     clean (kept: docs/reports/x.xlsx)
❌ Open PRs         #182 staging → main — merge was denied
...

Verdict: READY | NOT READY — <one line naming what is left>

Done:
  1. <action taken> — <result>
  ...

Left for you:            (only when NOT READY)
  1. <exact step> — <why the skill could not do it>
```

✅ means clean. ❌ means still not ready. ❓ means unknown. Use **READY** only when every
row is ✅. If the verdict is NOT READY, "Left for you" must list every remaining step in
order, so that doing them and running `/workprep` again ends in READY.

## Common mistakes

- Asking before every step. Confirm the plan once, then carry it through.
- Checking against local `main` instead of `origin/main` after the fetch.
- Calling a branch "merged" because it reached `staging`. Merged means reachable from `origin/$BASE`.
- Calling a commit "deployed" because a PR merged. Many repos deploy by hand; read the pin.
- Deleting branches before their work is on `BASE`. Cleanup comes after the release, not before.
- Hiding what a release carries. If another PR rides along to production, name it in the question.
- Forgetting worktrees whose directory was deleted by hand. `git worktree list` marks them `prunable`.
