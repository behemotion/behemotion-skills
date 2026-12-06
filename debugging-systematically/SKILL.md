---
name: debugging-systematically
description: Finds the root cause of a failure through four phases (investigate, compare patterns, test one hypothesis, fix with a failing test) before any fix is attempted. Use when encountering a bug, test failure, flaky test, build or CI failure, integration problem, performance regression, or any unexpected behavior, and especially when a quick fix seems obvious or earlier fixes have not worked.
---

# Debugging Systematically

Find the root cause before proposing a fix: no fix until Phase 1 is complete. A fix
that only removes the symptom leaves the bug in place, and a guessed fix that fails
costs more time than the investigation it skipped — including for one-line bugs and
after a fix has already failed.

Complete each phase before starting the next.

## Phase 1 — Root cause investigation

1. **Read the error completely.** Every warning, the full stack trace, line numbers,
   file paths, error codes. The answer is often printed there.
2. **Reproduce it reliably.** Write down the exact steps. If it does not reproduce
   every time, gather more data; do not guess.
3. **Check what changed.** Diff, recent commits, new dependencies, config changes,
   environment differences between where it works and where it fails.
4. **Instrument component boundaries** when the system has several layers (CI → build
   → signing, API → service → database). Before proposing anything, log what enters
   and leaves each layer and whether config and environment propagate. Run once,
   find **which** boundary breaks, then investigate only that component.

   ```bash
   echo "workflow: IDENTITY=$([ -n "${IDENTITY:-}" ] && echo SET || echo UNSET)"  # layer 1
   printenv IDENTITY >/dev/null && echo "build: IDENTITY present" || echo "build: missing"  # layer 2
   security find-identity -v                                                     # layer 3
   codesign --sign "$IDENTITY" --verbose=4 "$APP"                                # layer 4
   ```
5. **Trace bad data back to its source** when the error surfaces deep in a call
   stack: what passed the bad value, what passed it to that, until the origin. Fix
   at the origin. Full technique, stack-capture tips, and test-pollution bisection:
   [root-cause-tracing.md](root-cause-tracing.md).

## Phase 2 — Pattern analysis

1. Find similar code in the same codebase that works.
2. When implementing a known pattern, read the reference implementation completely,
   every line, before applying it.
3. List every difference between working and broken, however small. Do not rule any
   out as "can't matter".
4. List what the broken code depends on: components, settings, environment,
   assumptions.

## Phase 3 — Hypothesis and test

1. State one hypothesis in writing: "X is the root cause because Y." Be specific.
2. Test it with the smallest possible change, one variable at a time.
3. Confirmed → Phase 4. Refuted → form a new hypothesis; never stack another fix on
   top of a failed one.
4. When something is not understood, say so plainly, research it, or ask the user.
   Do not pretend.

## Phase 4 — Fix

1. **Write a failing test that reproduces the bug** — automated if possible, a
   one-off script if there is no framework — before touching the code. Use skill
   `developing-test-first`.
2. **Make one fix** addressing the root cause. No bundled refactoring, no "while I'm
   here" improvements.
3. **Verify:** the reproduction now passes, the full suite still passes, and the
   original symptom is gone. Use skill `verifying-before-completion` before claiming
   it is fixed.
4. **If the fix did not work,** count the attempts. Fewer than three: return to
   Phase 1 with the new information. Three or more: stop.
5. **After three failed fixes, question the architecture,** not the hypothesis.
   Signs: each fix exposes new shared state or coupling somewhere else, fixes need
   large refactors, or each fix creates a new symptom elsewhere. Ask whether the
   pattern is sound at all, and discuss with the user before attempting another fix.

Once the root cause is fixed, consider making the bug structurally impossible by
validating at every layer the data crosses: [defense-in-depth.md](defense-in-depth.md).

## Flaky and timing-dependent failures

A test that passes alone and fails under load or in CI usually guesses at timing with
a sleep. Replace the sleep with a wait for the real condition:
[condition-based-waiting.md](condition-based-waiting.md) (TypeScript helpers in
`condition-based-waiting-example.ts`).

A test that leaves an unwanted file or directory behind (test pollution): find it with
`scripts/find-polluter.sh`, described in [root-cause-tracing.md](root-cause-tracing.md).

## Back to Phase 1

Return to Phase 1 when a proposed fix rests on "probably" rather than evidence, when
several changes were made before re-running, when each fix exposes a problem somewhere
else, or when the user questions whether the cause is confirmed ("is that actually
happening?", "stop guessing").

## When there truly is no root cause

If investigation shows the cause is environmental, timing-dependent, or external:
record what was investigated, add appropriate handling (retry, timeout, clear error
message), and add logging or monitoring for next time. Reach this verdict only after
Phase 1 is complete.

## Long investigations

If a debugging session must continue in a fresh context (context pressure, session
ending), run skill `handoff` with target `self`, recording the reproduction steps,
hypotheses tested and refuted, and the current phase. The next session resumes with
skill `act` on that handoff file.
