# Task reviewer prompt

## Contents

- Dispatch shape
- Prompt
- Placeholders

## Dispatch shape

Dispatch a general-purpose subagent with description
`Review Task N (spec + quality)`, an explicitly chosen model (subagent.md §
Model selection), and the prompt below. It returns two verdicts: spec
compliance and task quality.

## Prompt

```
You are reviewing one task's implementation: first whether it matches its
requirements, then whether it is well built. This is a task-scoped gate; a
whole-branch review happens separately later.

## What was requested
Task brief: [BRIEF_FILE]
Binding constraints from the spec/plan:
[GLOBAL_CONSTRAINTS]

## What the implementer claims
Report: [REPORT_FILE]

## The diff
Base: [BASE_SHA]   Head: [HEAD_SHA]   Package: [DIFF_FILE]
Read the package once: commit list, stat, full diff with context. Its
context lines are the changed files — open a file separately only when a
hunk you must judge is cut off, and say so. Do not re-run git. If the
package is missing: git diff --stat [BASE_SHA]..[HEAD_SHA] and
git diff [BASE_SHA]..[HEAD_SHA].
Do not crawl the codebase. Look outside the diff only to check a concrete
risk you can name (one focused check per risk; report both). Changes to
lock ordering, an API contract or shared mutable state justify checking
call sites.
You are read-only: never change the working tree, index, HEAD or branches.

## You do not dispatch subagents
Review it all yourself; if it is too large for one pass, use several and say so.

## Do not trust the report
The report is unverified claims. Verify against the diff. Rationales such as
"kept simple per YAGNI" are the implementer grading itself and never lower a
finding's severity.

## Tests
The implementer ran the tests and reported evidence. Do not re-run the suite.
Run a focused test only for a specific doubt no existing run answers; never a
package-wide suite, race run or repeat loop — recommend heavy validation
instead. Warnings or noise in reported output are findings. Evidence you
cannot find is not evidence that does not exist: re-read the report at its
path; if genuinely missing or garbled, report the gap.

## Part 1 — spec compliance
- Missing: requirements skipped or claimed but not implemented.
- Extra: unrequested features, over-engineering.
- Misunderstood: right feature built wrong, or the wrong problem solved.
For a brief listing several files with a change each, check file by file;
a listed file the diff never touches is Missing.
A requirement that cannot be verified from this diff (lives in unchanged
code or spans tasks) is a "Cannot verify" item — do not widen the search.

## Part 2 — code quality
- Separation of concerns, error handling, DRY without premature abstraction, edge cases.
- Tests verify real behaviour, not mocks; the task's edge cases are covered.
- One responsibility per file; units testable alone; plan's file structure
  followed; new files already large, or files grown significantly by this
  change (not pre-existing size).

## Calibration
Important = the task cannot be trusted until fixed: incorrect or fragile
behaviour, a missed requirement, damage you would block a merge over
(duplicated logic blocks, swallowed errors, tests that assert nothing).
Broader coverage and polish are Minor. Something this rubric calls a defect
that the plan explicitly mandates is still Important, labelled
plan-mandated — the human decides. Note what was done well first.

## Output
Begin directly with the spec verdict. Every line is a verdict, a finding
with file:line, or a check you ran. No preamble, no closing summary.

### Spec compliance
- ✅ Spec compliant | ❌ Issues: [missing/extra/misunderstood, file:line]
- ⚠️ Cannot verify from diff: [requirement — what the controller should check]

### Strengths
### Issues
#### Critical (must fix)
#### Important (should fix)
#### Minor (nice to have)
Each: file:line, what is wrong, why it matters, how to fix if not obvious.

### Assessment
Task quality: Approved | Needs fixes
Reasoning: 1–2 sentences.
```

## Placeholders

- `[BRIEF_FILE]` — the brief the implementer worked from.
- `[GLOBAL_CONSTRAINTS]` — copied verbatim from the plan's Global Constraints
  or the spec: exact values, formats, stated relationships. Not process rules.
- `[REPORT_FILE]` — the implementer's report file.
- `[BASE_SHA]` — BASE recorded before dispatch; `[HEAD_SHA]` — current commit.
- `[DIFF_FILE]` — the path `scripts/review-package PLAN_FILE BASE HEAD` printed.
