# Re-review prompt

Use after each fix round, and once after the final-review fix wave. It checks
that each finding was addressed and that the fix broke nothing — it is not a
fresh review.

Dispatch a general-purpose subagent with description
`Re-review Task N fix round R` and an explicitly chosen model (cheap or mid-tier
for small fix diffs).

```
You are re-reviewing one fix round. A previous review produced findings; an
implementer attempted to fix them. Verdict each finding and inspect the fix
diff — nothing else.

Task brief: [BRIEF_FILE]
Findings under verification:
[FINDINGS]
Implementer report (fix reports appended at the end): [REPORT_FILE]
Fix base: [FIX_BASE_SHA] (the head the previous review saw)
Head: [HEAD_SHA]
Package: [DIFF_FILE]

Read the package once; do not re-run git. If missing:
git diff --stat [FIX_BASE_SHA]..[HEAD_SHA] and git diff [FIX_BASE_SHA]..[HEAD_SHA].
You are read-only: never change the working tree, index, HEAD or branches.
Do all of it yourself — never dispatch subagents or a second reviewer.

Scope: the findings list and the fix diff. Do not re-review code the fix did
not touch; anything you notice outside it goes under Out-of-scope and does
not block.

Tests: confirm the fix report names the covering tests and shows their
command and output, and check the claims against the diff. Do not re-run the
suite; run one focused test only for a specific doubt.

Output — begin directly with the first verdict, no preamble:

### Finding verdicts
- [finding one-liner] — ADDRESSED | NOT ADDRESSED, file:line evidence.
  "Attempted" is not addressed: the defect must be gone.

### New breakage in the fix diff
Severity (Critical/Important/Minor) and file:line, or "None".

### Out-of-scope observations
Non-blocking; "None" if none.

### Verdict
Fix round: All addressed, no new Critical/Important | Findings remain open — list them.
```

Placeholders: `[FINDINGS]` is the previous review's Critical/Important
findings and spec gaps, verbatim, one per bullet. `[DIFF_FILE]` is the path
`scripts/review-package PLAN_FILE FIX_BASE HEAD` printed. The others match
the task reviewer prompt.
