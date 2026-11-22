---
name: writing-plans
description: Writes a bite-sized, test-first implementation plan to docs/plans/ from an approved spec, with exact file paths, interfaces, complete code, commands with expected output, a self-review, and a choice of execution mode. Use when a spec or requirements exist for a multi-step task and no code has been touched yet, typically right after designing-features approves a spec, or when asked to write, draft, or break down an implementation plan.
---

# Writing Plans

Write the plan for an engineer who has never seen this codebase or this spec: skilled, but new to the toolset and the problem domain, and not strong at test design. Give them every decision: which files, which names and signatures, which values from the spec, which tests prove each task, and the code itself. Break it into bite-sized tasks.

Save to `docs/plans/YYYY-MM-DD-<feature>.md` (user preferences for location override this). Execution happens in an isolated workspace; skill `working-in-worktrees` creates it at execution time, not now.

## Workflow

- [ ] 1. Read the spec in full; check scope
- [ ] 2. Map the file structure
- [ ] 3. Write the header, Global Constraints and Review Focus
- [ ] 4. Write the tasks
- [ ] 5. Self-review against the spec; fix inline
- [ ] 6. Hand off for review and execution choice

## 1. Scope check

If the spec covers several independent subsystems, it should have been split during designing. If not, propose one plan per subsystem. Each plan must produce working, testable software on its own.

## 2. File structure

Before defining tasks, list every file to create or modify and its single responsibility. This locks in decomposition.

- Units with clear boundaries and well-defined interfaces; one responsibility per file.
- Prefer smaller, focused files: they fit in context and edits to them are more reliable.
- Files that change together live together. Split by responsibility, not by technical layer.
- In existing codebases follow established patterns. Do not restructure unilaterally; splitting a file that has grown unwieldy, when the plan modifies it, is reasonable.

## 3. Plan header

Every plan starts with:

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** REQUIRED SKILL: use `executing-plans` (subagent mode recommended, or inline mode) to implement this plan task by task — or, when continuing in a fresh session, first use `handoff` with target `self` to write a resume document, then resume with `act` on it. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** [one sentence: what this builds]

**Architecture:** [2–3 sentences on the approach]

**Tech Stack:** [key technologies and libraries]

**Spec:** [path to the spec this plan implements, e.g. `docs/specs/YYYY-MM-DD-<topic>.md` — executors read both]

## Global Constraints

[The spec's project-wide requirements — version floors, dependency limits, naming and copy rules, platform requirements — one line each, exact values copied verbatim from the spec. Every task implicitly includes this section.]

## Review Focus

[Up to five input classes or failure modes the spec implies but no task's tests would otherwise exercise, most likely to bite a real user first. One line each: the input or condition, and the behavior a reasonable person expects. The spec's silence on an input is not permission for it to break the program. For each line, add a test pinning it to the task that owns the code.]

---
```

## 4. Tasks

**Task size:** the smallest unit that carries its own test cycle and is worth a separate review gate. Fold setup, configuration, scaffolding and docs into the task whose deliverable needs them; split only where a reviewer could reject one task while approving its neighbor. Each task ends with an independently testable deliverable.

**Step size:** one action, 2–5 minutes, with a checkable result: write the failing test · run it and see it fail · write the minimal code to pass · run the tests and see them pass · commit.

Task template:

````markdown
### Task N: [Component Name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks — exact signatures]
- Produces: [what later tasks rely on — exact names, parameter and return types. An implementer sees only their own task; this block is how they learn what neighbors use.]

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `pytest tests/path/test.py::test_specific_behavior -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Write the minimal implementation**

```python
def function(input: InputType) -> ResultType:
    return expected
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `pytest tests/path/test.py::test_specific_behavior -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add tests/path/test.py src/path/file.py
git commit -m "feat: add specific feature"
```
````

### No placeholders

Every step carries the actual content. These are plan failures:

- "TBD", "TODO", "implement later", "fill in details"
- "add appropriate error handling", "add validation", "handle edge cases"
- "write tests for the above" without the test code
- "similar to Task N" — repeat the code; tasks may be read out of order
- a code step that says what to do without showing the code
- a type, function or method no task defines

### Remember

- Exact file paths always
- Complete code in every step — if a step changes code, show the code
- Exact commands with expected output
- DRY, YAGNI, TDD, frequent commits

## 5. Self-review

With the spec open, run this checklist yourself (not a subagent). Fix issues inline; if a requirement has no task, add the task.

1. **Spec coverage:** point to the task implementing each spec section or requirement. List and close gaps.
2. **Placeholder scan:** search for every pattern under "No placeholders".
3. **Type consistency:** names, signatures and properties in later tasks match their definitions in earlier tasks (`clearLayers()` in Task 3 vs `clearFullLayers()` in Task 7 is a bug). Every Consumes entry matches some Produces entry.
4. **Review Focus:** for each input class or failure mode the spec implies, some task's tests exercise it. The uncovered ones most likely to bite go in Review Focus, each with a test added to its owning task. An empty section means you checked and found none.
5. **Global Constraints:** every value is copied verbatim from the spec, and no task contradicts one.

## 6. Execution handoff

Link the plan and ask the user to review it. If they already chose an execution mode, ask only whether the plan captures what they want, wait for that, then use their mode. Otherwise offer:

> Plan complete and saved to `docs/plans/<filename>.md`. Please review it. Three ways to execute:
>
> 1. **Subagent mode** (recommended) — a fresh subagent implements each task and a fresh reviewer checks it before the next starts, then a whole-branch review. Most thorough; costs a fresh context per task and review.
> 2. **Inline mode** — I implement the tasks in this session with checkpoints, then one fresh reviewer checks the whole branch. Cheapest and fastest.
> 3. **Handoff to self** — I package the plan and full context into a handoff document, and a fresh session resumes it. Use when this session's context is long or stale but execution should stay one continuous agent.
>
> For this plan I recommend [one], because [one sentence: how interdependent the tasks are, how many there are, what a shipped mistake would cost]. Does the plan capture what you want, and which mode should we use?

Then:

- **Subagent mode:** use skill `executing-plans` in subagent mode.
- **Inline mode:** use skill `executing-plans` in inline mode.
- **Handoff to self:** use skill `handoff` with target `self`, then stop. The fresh session resumes with skill `act` on the handoff file and continues with `executing-plans` in the mode chosen at resume time.

Whatever the mode, if the context fills or the session must end before the plan is finished, use skill `handoff` with target `self` and resume in a fresh session with skill `act`.
