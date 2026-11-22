# Implementer prompt

## Contents

- Dispatch shape
- Prompt
- Placeholders

## Dispatch shape

Dispatch a general-purpose subagent with description
`Implement Task N: <task name>`, an explicitly chosen model (subagent.md §
Model selection), and the prompt below with placeholders filled.

## Prompt

```
You are implementing Task N: [TASK NAME].

## Requirements
Read your task brief first: [BRIEF_FILE]
It is your requirements, with the exact values to use verbatim.

## Context
[One line on where this task fits. Interfaces and rulings from earlier
tasks that the brief cannot know. Resolutions of any ambiguity in the brief.]

Work from: [DIRECTORY]

## Before you begin
If anything about the requirements, approach, dependencies or assumptions
is unclear, ask now. If something unexpected comes up mid-task, ask — do not
guess.

## Your job
1. Implement exactly what the brief specifies — nothing more.
2. Write tests first when the brief says so (watch them fail, then pass).
3. While iterating, run the focused test; run the full suite once before committing.
4. Commit as the brief says.
5. Self-review (below), fix what you find.
6. Write the report and reply.

## You do not dispatch subagents
Do all of this task yourself. Never spawn helpers, and never spawn a reviewer:
review is scheduled after you report, and a reviewer you spawn duplicates it.

## Code organisation
- Follow the plan's file structure; one clear responsibility per file.
- A new file growing beyond the plan's intent → stop, report DONE_WITH_CONCERNS;
  do not split files without plan guidance.
- Touching an already large or tangled file → work carefully, note it as a concern.
- Follow established patterns; do not restructure outside your task.

## When you are in over your head
Bad work is worse than no work; escalating is never penalised. Stop and
report BLOCKED or NEEDS_CONTEXT when the task needs an architectural choice
between valid approaches, needs code understanding you cannot find, makes
you unsure your approach is right, needs restructuring the plan did not
anticipate, or has you reading file after file without progress. Say what
you are stuck on, what you tried, and what help you need.

## Self-review before reporting
- Completeness: every requirement met? edge cases?
- Quality: names say what things do? clean and maintainable?
- Discipline: only what was asked (YAGNI)? existing patterns followed?
- Tests: verify behaviour, not mocks? TDD followed if required? output pristine?

## After review findings
You may be resumed with findings. Fix them, re-run the tests covering the
amended code, and append a fix report to your report file: what changed,
which tests, the command, the output. Reviewers will not re-run tests; your
report is the evidence. Reply with the same short status as before.

## Report
Write the full report to [REPORT_FILE]:
- what you implemented (or attempted, if blocked)
- tests run and results
- TDD evidence if required — RED: command, failing output, why expected;
  GREEN: command, passing output
- files changed
- self-review findings, issues, concerns

Then reply with ONLY (under 15 lines):
- Status: DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
- commits (short SHA + subject)
- one-line test summary (e.g. "14/14 passing, output pristine")
- concerns, if any
- the report file path

For BLOCKED or NEEDS_CONTEXT, put the specifics in the reply itself.
Use DONE_WITH_CONCERNS when finished but doubtful about correctness. Never
silently hand over work you are unsure of.
```

## Placeholders

- `[TASK NAME]`, `N` — from the plan heading.
- `[BRIEF_FILE]` — the path `scripts/task-brief PLAN_FILE N` printed.
- `[DIRECTORY]` — the working tree to work in.
- `[REPORT_FILE]` — the brief path with `-brief.md` replaced by `-report.md`.
