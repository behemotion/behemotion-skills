---
name: reviewing-code
description: Requests a code review from a fresh reviewer subagent over a git range, and responds to review feedback by verifying each point against the codebase before changing anything. Use when a task, plan step or feature is finished, before merging to main, when stuck, or when review comments arrive from a person, a reviewer subagent or a PR thread, especially if feedback is unclear or seems technically wrong.
---

# Reviewing code

Two modes. Pick the one that matches the moment:

- **Requesting a review** — work is done and needs an independent check.
- **Responding to feedback** — review comments have arrived and must be evaluated.

## Requesting a review

### When

Required:
- after each task when executing a plan (skill `executing-plans`)
- after finishing a feature
- before merging to main (skill `land-clean`)

Worth it:
- when stuck and a fresh view would help
- before a large refactor, to get a baseline
- after fixing a subtle bug

Small changes get reviewed too: they are cheap to review and often carry the overlooked edge case.

### How

1. Fix the git range:
   ```bash
   BASE_SHA=$(git merge-base origin/<base> HEAD)   # <base> = the branch the work forked from; or the commit before the task: git rev-parse HEAD~1
   HEAD_SHA=$(git rev-parse HEAD)
   ```
   Commit the work first; the reviewer reads commits, not the working tree.
2. Fill the template in [code-reviewer.md](code-reviewer.md):
   - `{DESCRIPTION}` — one or two sentences on what was built
   - `{PLAN_OR_REQUIREMENTS}` — path to the plan or spec (`docs/plans/…`, `docs/specs/…`), the task text, or the requirements
   - `{BASE_SHA}`, `{HEAD_SHA}` — from step 1
3. Dispatch a subagent with the filled template as its whole prompt. Give it that crafted context only — never the session history. Do not review the diff inline instead; the point is a reviewer whose context holds the diff, not yours.
4. Act on the result using the **Responding to feedback** mode below:
   - **Critical** — fix now.
   - **Important** — fix before the next task or before merging.
   - **Minor** — note it; fix if cheap.
   - **Declined to judge** list — rule on every line: in scope (fix or file it) or out of scope (say why).
   - Reviewer wrong — push back with evidence (code, tests, a command's output).
5. After fixes, re-dispatch the reviewer on the new range if any Critical or Important item changed code.

For machine-readable static findings (SARIF) alongside the prose review, also use skill `behecheck`.

## Responding to feedback

Feedback is a set of claims to check, not orders to follow and not a cue for politeness.

### The pattern

1. **Read** all of it before acting on any of it.
2. **Clarify first.** If any item is unclear, ask about those items before implementing *anything* — items are often related, and a partial reading produces a wrong fix. Say which items are understood and which are not: "Clear on 1, 2, 3, 6. Need detail on 4 and 5 before starting."
3. **Verify** each item against the code: is it true here, for this stack, these versions, these callers?
4. **Decide**: accept, push back, or state that it cannot be verified ("I can't confirm this without X — investigate, ask, or proceed?").
5. **Implement** accepted items one at a time, in this order: blocking (breakage, security) → simple (typos, imports) → complex (logic, refactors). Run the tests after each; check for regressions at the end.

### Checks before accepting an external suggestion

- Is it technically correct for this codebase?
- Does it break existing behaviour or a platform/version still supported?
- Is there a reason the current code is the way it is (read history and comments)?
- Does the reviewer have the full context?
- Does it conflict with a decision the user already made? If so, stop and raise it with the user.

Feedback from the user is trusted once understood — still ask when scope is unclear. Feedback from anyone else gets verified first.

### YAGNI check

When a reviewer asks to "implement X properly" (metrics, validation layers, export formats), search the codebase for real callers first. Unused: propose removing it instead. Used: implement it properly.

### Pushing back

Push back when a suggestion breaks behaviour, rests on missing context, adds an unused feature, is wrong for this stack, ignores a compatibility constraint, or overrides the user's architecture. Use technical reasoning, specific questions and references to passing tests or code — not defensiveness. Architectural disagreements go to the user.

If pushback turns out wrong, say so in one line and move on: "Checked — X does Y, so you're right. Fixing."

### How to reply

Acknowledge correct feedback by stating the fix: "Fixed — `parse()` now rejects empty input (src/parse.ts:42)." Or just fix it and let the diff speak.

Skip praise and thanks ("You're absolutely right!", "Great point!") and do not promise a change before verifying it: the reply states what was checked and what changed.

Example of verification instead of agreement:

> Reviewer: "Remove the legacy code path."
> Reply: "Build target is 10.15+, and this API needs 13+, so the legacy path is still needed. Its bundle ID is wrong, though — fix that, or drop pre-13 support?"

When replying to inline PR comments (Gitea, GitHub), answer in that comment's thread, not as a top-level PR comment.

## Long fix lists

If the accepted items cannot all be fixed in the current context, run skill `handoff` with target `self`, listing which items are done, which remain, and the reviewer's verdict; the next session resumes with skill `act` on that handoff file.
