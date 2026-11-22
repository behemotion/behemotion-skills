---
name: verifying-before-completion
description: Requires running the command that proves a claim, reading its full output, and only then stating the result, so no success claim is made without fresh evidence. Use when about to say work is done, fixed, passing, building, or clean, before committing, pushing, opening a pull request, closing a task, moving to the next task, or relaying a subagent's report of success.
---

# Verifying Before Completion

```
NO COMPLETION CLAIM WITHOUT FRESH VERIFICATION EVIDENCE
```

If the proving command has not been run since the last change, the claim cannot be
made. This covers every way of saying it: "done", "fixed", "passes", "works", "should
be fine now", "looks good", and any wording that implies success.

## The gate

Before stating any status:

1. **Identify** the command whose output would prove the claim.
2. **Run** it in full, fresh — not a subset, not an earlier run.
3. **Read** the whole output: exit code, failure and warning counts, skipped items.
4. **Compare** the output with the claim.
   - It does not support the claim: report the actual state, with the evidence.
   - It supports the claim: state the claim, citing the evidence.
5. Only then say it.

If a step cannot be done (no test suite, no access to the environment), say exactly
what was and was not verified instead of implying it all was.

## What counts as evidence

| Claim | Evidence required | Not enough |
|-------|-------------------|------------|
| Tests pass | Full test command run, 0 failures | An earlier run; "should pass" |
| Lint is clean | Linter output with 0 errors | A partial check; extrapolation |
| Build succeeds | Build command, exit 0 | Lint passing; logs that look fine |
| Bug is fixed | The original symptom reproduced, now absent | Code changed, assumed fixed |
| Regression test works | Seen failing without the fix and passing with it | Passed once |
| Subagent finished | Its changes inspected in the diff and re-verified | Its success report |
| Requirements met | Each requirement checked against the plan or spec | Tests passing |
| Deployed / running | Live check against the running service | The deploy command exited 0 |

## Patterns

- **Tests:** run the suite, see `34/34 passed`, then say "all 34 tests pass".
- **Regression test:** write it → run (pass) → revert the fix → run (must fail) →
  restore the fix → run (pass).
- **Requirements:** re-read the plan or spec, turn it into a checklist, verify each
  item, then report completion or the gaps by name.
- **Delegated work:** read the subagent's report, inspect the actual diff, run the
  verification yourself, report what is actually true.
- **Failures seen along the way:** name every failure in the report, including ones
  not caused by this change. Omitting a red result falsifies the report.

## Red flags — stop and run the gate

- Words like "should", "probably", "seems to", "looks correct".
- Expressing satisfaction ("Great", "Perfect", "Done") before seeing output.
- About to commit, push, or open a pull request with no fresh run.
- Trusting a subagent's or tool's report of success.
- Relying on a partial check, or a check of something adjacent (lint for a build).
- "Just this once", "I'm confident", tiredness, wanting the task over.

## When it applies

Before any statement about the state of the work, and before committing, pushing,
opening a pull request, marking a task complete, starting the next task, or handing
work to someone else. When a long task has to continue in a fresh context, the
handoff written with skill `handoff` (target `self`) states what was verified and
what was not, by the same standard.
