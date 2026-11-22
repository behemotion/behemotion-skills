# Inline mode

You implement every task yourself, in this session. No implementer or
reviewer per task; tests are the per-task gate and one fresh reviewer covers
the whole branch at the end. Inline execution of a fully specified plan is
transcription plus testing: a mid-tier model handles it, and the most capable
model is worth paying for only in the final review.

Over a long plan, later tasks run on a crowded context — this is where the
handoff rule in SKILL.md matters most. Hand off rather than push through.

## The task loop

1. **Take the task.** Run `scripts/task-start PLAN_FILE N`. It writes the
   brief and prints its path and BASE in one call. Read the brief, even for
   tasks you think you remember. Mark the task in progress.
2. **Work the steps in order.** The plan's steps are already RED→GREEN. Write
   and run each test step before its implementation; a test that passes
   before the code exists is a finding about the test. For every step with an
   `Expected:` line, run it and compare:
   - **Matches** → next step.
   - **Code is wrong** → skill `debugging-systematically`; find the cause.
   - **Plan is wrong** (contradicts the spec, mismatched interface from an
     earlier task, a command that cannot work) → make the smallest change that
     satisfies the spec, ledger `Task <N>: Ruling: <finding> — <decision and why>`,
     continue. Later tasks touching that interface read the ruling from the ledger.
3. **Commit** as the plan's commit steps say. Several commits per task are fine.
4. **Check the completion contract** (SKILL.md § Every task). Anything
   missing → the task is not done; finish it.
5. **Close the task.** Run
   `scripts/task-done PLAN_FILE N BASE -- <test command from the brief>`.
   It runs the tests, saves full output in the workspace, prints the tail, and
   only on success appends
   `Task <N>: complete (commits <base7>..<head7>, tests: <command> → <result>)`.
   A failing run records nothing. Mark the task complete; take the next one.

Bookkeeping rides along with work: append ledger lines in the same action as
the commit, not as a separate step.

## Final review fixes

After the final review (SKILL.md § Final review), you fix the Critical and
Important findings yourself, in one pass. Each fix is proved by a test:

1. Write a test that reproduces the finding; watch it fail.
2. Fix; watch it pass.
3. Run the whole suite; it must be green.
4. Ledger `Final: fixed <finding> — <test> RED→GREEN, suite <N>/<N>`.

A fix without a test that failed first is unverified. No re-review is
dispatched: the covering test and the green suite answer it.

## Red flags

- "I remember what Task N says" — read the brief; memory is a summary.
- "I'll run the suite at the end instead" — per-step runs locate breakage;
  `task-done` is the contract, not a substitute.
- "I'll write the ledger after a few tasks" — a context reset does not wait.
- "I read my diff; the final reviewer is redundant" — same author, same blind spots.
- "I'll fix the minors while I'm here" — ledger them; the user decides.
