# Subagent mode

## Contents

- Roles
- Model selection
- 1. Dispatch the implementer
- 2. Handle the report
- 3. Review the task
- 4. Fix loop
- 5. Complete the task
- Final review fixes
- Waiting on subagents
- Red flags

## Roles

You are the **controller**: you hold the plan, the ledger and the cross-task
context, and you never implement or fix code yourself — controller fixes
pollute your context and skip review. Each task gets a fresh **implementer**
(`implementer-prompt.md`) and a fresh **task reviewer**
(`task-reviewer-prompt.md`); fix rounds get a scoped **re-reviewer**
(`re-review-prompt.md`). Subagents never inherit your history: you construct
exactly what each needs. Implementers and reviewers never dispatch
subagents of their own — a worker-spawned reviewer duplicates a seat at full
cost and its verdict counts for nothing.

## Model selection

Always name the model in every dispatch; an omitted model inherits the
session's, usually the most expensive.

| Work | Model |
|---|---|
| Plan contains the complete code; single-file mechanical fix | cheapest |
| Implementer working from prose; multi-file integration; debugging | standard (mid-tier floor) |
| Design judgment, broad codebase understanding | most capable |
| Task review | scale to the diff's size and risk; mid-tier floor |
| Scoped re-review of a small fix diff | cheap to mid |
| Fix rounds 4–5 | one tier above the stuck implementer |
| Final whole-branch review | most capable |

Turn count beats token price: the cheapest models often take 2–3× the turns
on multi-step work and cost more overall.

**Batch small same-shape work.** Several tiny, independent edits of the same
kind (one constant, one field, one-line fix across files) go to ONE
implementer with a brief listing every file and its change, reviewed as one
diff. Keep one dispatch per task for work that needs its own judgment, tests,
or review surface.

## 1. Dispatch the implementer

1. Record BASE: `git rev-parse HEAD`.
2. Run `scripts/task-brief PLAN_FILE N`; it prints the brief path.
3. Dispatch with `implementer-prompt.md`. The dispatch contains only:
   - one line on where the task fits;
   - the brief path, introduced as "read this first — your requirements, with
     exact values to use verbatim";
   - interfaces and rulings from earlier tasks the brief cannot know;
   - your resolution of any ambiguity you noticed in the brief;
   - pointers to ledger entries for findings parked in the area it touches;
   - the report-file path (brief `task-N-brief.md` → report `task-N-report.md`).
4. Exact values live only in the brief. Never paste prior-task history or
   the whole plan into a dispatch.
5. Record the implementer's identity — fix rounds 1–3 resume it.
6. One implementer at a time; never parallel on the same tree.

Answer implementer questions fully before it starts; do not rush it.

## 2. Handle the report

The implementer returns a short status; detail is in the report file.

- **DONE** → review (step 3).
- **DONE_WITH_CONCERNS** → read the concerns. Correctness or scope doubts:
  resolve before review. Observations ("file is getting large"): note, review.
- **NEEDS_CONTEXT** → supply what is missing, re-dispatch.
- **BLOCKED** → change something: more context (same model); a more capable
  model; split the task; or, if the plan is wrong, rule, ledger, and
  re-dispatch carrying the ruling. Never retry unchanged.

## 3. Review the task

1. Run `scripts/review-package PLAN_FILE BASE HEAD`; it prints the package path.
   Without bash: write `git log --oneline`, `git diff --stat` and
   `git diff -U10` for BASE..HEAD to one uniquely named file.
2. Dispatch the task reviewer with `task-reviewer-prompt.md`: brief path,
   report path, package path, and the plan's Global Constraints copied
   verbatim (exact values, formats, stated relationships between components).
3. Never: skip the review; accept a report missing either verdict (spec
   compliance AND task quality); let implementer self-review replace it; ask
   the reviewer to re-run tests already evidenced in the report; add
   open-ended directives without a task-specific reason; pre-judge a finding.
   If the dispatch you are writing says "do not flag", "at most Minor" or
   "the plan chose", you are pre-judging — delete it.
4. **"Cannot verify from diff" items** — resolve each yourself before
   completing the task (you hold the cross-task context). A real gap counts
   as a failed spec review and enters the fix loop.

## 4. Fix loop

Triggered by spec ❌, any Critical/Important finding, or a confirmed ⚠️ gap.
Re-read this section before every round.

Before the loop:

- Minor findings → ledger `Task <N>: minor (deferred): <one-liner>`; never enter the loop.
- A finding that conflicts with what the plan mandates → rule on it against
  the spec and ledger the ruling before acting. Neither dismiss it because
  the plan says so nor fix against the plan without a ruling.

A round = one fix dispatch + one scoped re-review. **Five rounds maximum.**

- **Rounds 1–3:** resume the original implementer with the open findings
  verbatim. If the runtime cannot message a live subagent, dispatch a fresh
  one with the brief, the report file and the findings.
- **Rounds 4–5:** fresh implementer, one model tier higher, framed: "A prior
  implementer attempted this task N times; you own it now. Read the report
  file for what was tried."
- Every round the implementer fixes, re-runs the covering tests (name them),
  and appends a fix report. Confirm it shows tests, command and output, then
  run `scripts/review-package PLAN_FILE FIX_BASE HEAD` (FIX_BASE = the head
  the previous review saw) and dispatch `re-review-prompt.md`.
- New Critical/Important breakage in the fix diff joins the open list;
  out-of-scope observations become deferred minors.
- Ledger each round:
  `Task <N>: fix round <R>/5 (<X> addressed, <Y> open — <one-liners>; commits <a7>..<b7>)`

**Breaker** — round 5 still leaves findings open. Stop dispatching; adjudicate each:

- reviewer wrong or point contestable → `Task <N>: parked — <finding> — Ruling: <why the code stands>`;
- real but nothing builds on it → park the same way, ruling says "real, deferred";
- real and load-bearing (a later task builds on it, or a plan defect) → rule
  on the smallest change that unblocks dependents, ledger
  `Task <N>: Ruling: <finding> — <decision and why>`, carry it into the next dispatch.

Adjudicate only at the cap; earlier is pre-judging under another name.

## 5. Complete the task

Append, in the same action as your other bookkeeping:

- `Task <N>: complete (commits <base7>..<head7>, review clean)`, or
- `Task <N>: complete (commits <base7>..<head7>, <K> parked)` after the breaker.

Never start the next task while Critical/Important findings are neither fixed
nor parked with a ruling.

## Final review fixes

After the final review (SKILL.md § Final review), dispatch ONE fix subagent
with the complete Critical/Important list — never one fixer per finding. Then
exactly one scoped re-review of the fix range with `re-review-prompt.md`.
Residual findings are adjudicated as in the breaker. No second fix wave;
residual load-bearing findings reach the user when `land-clean` presents the
integration options.

## Waiting on subagents

Keep doing local work (ledger, packaging the next review, reading reports)
while children run. When idle, wait in bounded stretches of a few minutes,
never short polling and never one open-ended wait; between stretches post one
status line, list live children, and chase any that finished silently.

## Red flags

- "Close enough on spec" — spec gaps mean not done.
- "I'll fix it myself, dispatching is overhead" — resume the implementer.
- "One more round will converge" — past the cap the failure is structural; adjudicate.
- "The fix was small, skip the re-review" — every round ends with one.
- "This finding is obviously wrong, drop it" — rule at the cap, in the ledger; silent discards are forbidden.
