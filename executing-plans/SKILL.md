---
name: executing-plans
description: Executes a written implementation plan task by task in one of three modes — inline (the agent implements each task itself with test gates), subagent (a fresh implementer subagent per task plus a review gate after each), or parallel (independent problems dispatched to concurrent subagents) — keeping a ledger that survives context loss, verifying every task, and finishing through land-clean. Use when a plan from writing-plans is ready to implement, when asked to execute, run, implement or continue a plan, when resuming plan work from a handoff, or when facing two or more independent failures or tasks that can be worked on concurrently.
---

# Executing plans

The plan already did the thinking. Execute it exactly, prove each task with
real output, and leave a record that survives your own forgetting.

## Pick a mode

| Mode | Use when | Detail |
|---|---|---|
| **subagent** (default) | Subagents are available and the plan's tasks are mostly sequential-but-separable. A fresh implementer per task, a task review after each, one whole-branch review at the end. | [subagent.md](subagent.md) |
| **inline** | No subagent capability, or the user chose inline to spend less. You implement every task; tests are the per-task gate; one fresh review at the end. | [inline.md](inline.md) |
| **parallel** | Two or more problems that share no files, state, or ordering (separate failing test files, separate subsystems). One subagent per problem, all dispatched at once. | [parallel.md](parallel.md) |

- Tightly coupled tasks with no plan → no mode fits; use skill `writing-plans` first.
- Never run implementation subagents in parallel on one plan's tasks — they
  edit the same tree. Parallel mode is for independent problems only.
- Never pretend to dispatch a subagent the runtime cannot provide; switch to inline.
- Modes share one workspace and ledger format, so a run can change mode mid-plan.

Read the chosen mode's file before Task 1, and again after any context reset.
Subagent mode dispatches from three prompt templates:
[implementer-prompt.md](implementer-prompt.md),
[task-reviewer-prompt.md](task-reviewer-prompt.md) and
[re-review-prompt.md](re-review-prompt.md).

## Handoff rule (mandatory)

When context is under pressure, or the session will end before the plan is
done, stop starting new work and run skill `handoff` with target `self`. The
handoff records:

- the plan path (and spec path, if any) and the workspace/ledger path
- completed tasks, with their commit ranges from the ledger
- the current task and exactly how far it got (uncommitted changes, open fix round)
- every ruling made so far, and any open decision
- the next concrete step

The fresh session resumes with skill `act` on that handoff file, then reads
the ledger before touching code. Never let a plan die with the context.

## How a run behaves

- **Continuous.** Do not pause between tasks to ask "should I continue?".
- **Rulings, not stalls.** Conflicts, ambiguities and plan defects are yours to
  decide. The spec is the binding authority; the plan is its argument; your
  judgment settles what neither answers. Ledger each decision as
  `Ruling: <decision> — <why> — <cost if wrong>` and keep going. An
  unledgered deviation from the plan is a decision made in secret.
- **Four things stop you, only these:** an irreversible or destructive
  operation; a security-sensitive action; a side effect outside the worktree
  that needs consent (merge, push to a shared branch, publish); a plan so
  broken that every way forward is a guess. Stop and ask the user.
- **Keep context lean.** Redirect long command output to a file in the
  workspace and read its tail. Hand artifacts to subagents as file paths,
  never pasted text. Narrate at most one short line between actions.

## Shared core

Copy this checklist and keep it current:

```
- [ ] 1. Isolated workspace ready (skill `working-in-worktrees`)
- [ ] 2. Plan workspace resolved; ledger read or created
- [ ] 3. Plan (and spec) read; one tracked item per task
- [ ] 4. Pre-flight conflict scan ledgered
- [ ] 5. Every task: brief read → implemented → verified → ledgered
- [ ] 6. Final whole-branch review done; Critical/Important fixed
- [ ] 7. Rulings and deferred minors reported; workspace deleted
- [ ] 8. Landed via skill `land-clean`
```

### 1. Workspace

Use skill `working-in-worktrees` to create or confirm an isolated workspace.
Never implement on `main`/`master` without the user's explicit consent.

### 2. Ledger

Scripts live in `scripts/` next to this file; run them by absolute path from
the working tree being executed in (each accepts `-C DIR` instead).

- `scripts/plan-workspace PLAN_FILE` prints this plan's git-ignored directory
  (`<repo-root>/.plan-work/<plan-basename>/`): ledger, briefs, reports, review
  packages. Another plan's directory is never yours.
- Ledger = `<workspace>/progress.md`, first line `# Plan ledger — plan: <plan path>`.
- If the ledger exists and names this plan: every task with a
  `Task <N>: complete` line is done — do not redo it; resume at the first task
  without one (a task whose last line is a fix round resumes that loop). After
  a context reset, trust the ledger and `git log` over recollection.
- A ledger naming a different plan belongs to that plan: leave it, start fresh.
- Write ledger lines in the same action as the commit they record, never later.
- `git clean -fdx` deletes the workspace; recover from `git log` if it happens.

### 3. Read the plan

Read the plan once; note its context and Global Constraints. Create one
tracked item per task in whatever progress list the runtime offers (the ledger
remains the record). If the plan names a spec, read it — plan conflicts
resolve against it. No reachable spec → ledger a note: rulings are provisional.

### 4. Pre-flight scan

Before Task 1, scan the plan once. Write one ledger row per pair of tasks that
share a file or interface (producer task, consumer task, what is produced vs
consumed, what you found), and one per task whose own text disagrees with
itself (tests vs code, files created vs files later touched). Also flag
anything the plan mandates that a reviewer would call a defect (a test that
asserts nothing, duplicated logic). No shared interfaces → the single line
`Pre-flight: no shared interfaces`. Rule on every conflict, ledger it, start.

### 5. Every task

Follow the mode file. In every mode, a task is complete only when, with
evidence from this session:

- the brief (`scripts/task-brief PLAN_FILE N`) was read — not remembered;
- every test the brief names exists, ran, and its output was read;
- every `Expected:` line was compared with real output;
- the task's final test run passed;
- every deviation has a `Ruling:` line.

Steps follow skill `developing-test-first` (watch each test fail before
making it pass). Unexpected output from correct-looking code → skill
`debugging-systematically`; never patch the symptom. Claims of "done" follow
skill `verifying-before-completion`. Record BASE (`git rev-parse HEAD`) before
each task and cut review ranges from it — never `HEAD~1`.

### 6. Final review

When every task is complete, run `scripts/review-package PLAN_FILE MERGE_BASE HEAD`
(MERGE_BASE = `git merge-base main HEAD`) and have the whole branch reviewed per
skill `reviewing-code`, by a fresh reviewer on the most capable model
available. Give it the package path, plan and spec paths, the plan's Review
Focus section verbatim, and the ledger's `Ruling:` and deferred-minor lines.
Without subagents, perform that review yourself as a separate pass, ledger
`Final review: self-review (no subagents)`, and tell the user — an author's
self-review is weaker.

Re-grade each finding by its effect on a real user, not by whether the spec
named the triggering input. Critical and Important enter one fix pass (how
depends on mode). Minor → ledger `Final: minor (deferred): <one-liner>`. A
finding left unfixed → `Final: Ruling: <finding> — <why the code stands> — <cost>`.
There is no second fix pass.

### 7. Report and clean up

Final message, exhaustive, in ledger order:

- **Rulings made** — every ledger line containing `Ruling:`, each with its cost if wrong.
- **Deferred minors** — every `minor (deferred)` line.

Only then delete this plan's workspace directory (siblings belong to other plans).

### 8. Land

Use skill `land-clean` to verify, integrate, and clean up the branch or worktree.
