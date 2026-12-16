---
name: writing-skills
description: Creates and edits SKILL.md skills to the beheskills authoring standard, evaluation-first - baseline scenarios without the skill, minimal instructions, linting, and subagent pressure tests before shipping. Use when writing a new skill, changing an existing skill's instructions or description, splitting a skill into reference files, adding a per-layer skill, or checking that a skill actually changes agent behaviour.
---

# Writing skills

A skill is a reusable technique, pattern or reference that a future agent loads on demand. It is not the story of how one problem was solved.

## Decide whether it should be a skill

Write one when the technique was not obvious, recurs across tasks or repos, and an agent gets it wrong without help.

Do not write one for:
- a one-off fix
- something well documented elsewhere (link it instead)
- a single repo's conventions — those go in that repo's `AGENTS.md` / `CLAUDE.md`
- a constraint a script, linter or hook can enforce — automate it; keep skills for judgment

## Where it goes in beheskills

| Location | For |
|---|---|
| `<name>/` (top level) | public skills; canonical copy |
| `private/<name>/` | skills that must not be public (internal hosts, private services) |
| `vendor/<name>/` | third-party skills; do not edit them |
| `.claude/skills/`, `.opencode/skills/` | installed copies written by `handoff/scripts/sync.sh` — never edit |

Folder layout: `SKILL.md`, plus reference files (`references/*.md` or beside SKILL.md) and `scripts/` only when needed. A new public skill also gets a row in `README.md`'s skills table.

## The standard

Full rules with examples: [references/authoring-standard.md](references/authoring-standard.md). The checks the linter cannot do are marked *(judgment)*.

**Frontmatter** — `name` and `description` only.
- `name` = folder name; lowercase `a-z0-9`, single hyphens, ≤64 chars, no `claude`/`anthropic`.
  - guidance skills: gerund (`reviewing-code`, `debugging-systematically`)
  - user-typed command skills: keep the short verb (`act`, `handoff`, `deploy`, `land-clean`, `push`)
  - per-layer skills: the layer's slug (`behecheck`)
- `description` = third person, ≤1024 chars, no XML tags, shaped `<What it does>. Use when <concrete triggers, symptoms, keywords>.` Never starts with "Use when"; never "I"/"you". It is the only text an agent sees when choosing skills, so it must carry the trigger words a user or task would actually contain. Every description is loaded in every session and runtimes truncate long ones: put the main use case first and keep it short (aim under ~500 chars).

**Body**
- ≤500 lines; most skills land at 80–250. Over that, move detail into reference files.
- The most important instructions come first. After context compaction a runtime may keep only the start of an invoked skill (Claude Code: the first ~5k tokens).
- *(judgment)* Tone: plain imperatives with the reason. No ALL-CAPS, "CRITICAL", threats, excuse tables or persuasion — current models over-apply shouted rules.
- Reference files are linked from SKILL.md with relative links and are **one level deep**: a reference file never links another reference file. A reference file over 100 lines starts with `## Contents`.
- Forward slashes in paths. No dates or "currently/as of" text — put superseded behaviour in a collapsed "Old patterns" section if it must stay.
- *(judgment)* Concise: state what to do; give the why only when it prevents a known failure. The agent is already capable — do not explain what a PDF or a git range is.
- *(judgment)* One term per concept, used everywhere.
- *(judgment)* One default, not a menu. Offer an alternative only with the condition that selects it.
- *(judgment)* Degrees of freedom match fragility: high (prose heuristics) when many approaches work, medium (template or pseudocode with parameters) when a pattern is preferred, low (exact command, "run exactly this") when a step is fragile.
- *(judgment)* Multi-step workflows are numbered steps or a copyable `- [ ]` checklist; quality-critical steps get a validate → fix → repeat loop.

**Portability (beheskills invariant)** — instructions are plain actions: "read X", "run `bash scripts/x.sh`", "ask the user", "dispatch a subagent with …", "use skill `writing-plans`". Never name a runtime's tools. Refer to other skills by their beheskills name.

**Scripts** — they solve the problem, handle errors themselves, and print actionable messages; constants carry a comment saying why that value. Invoke them through the interpreter (`bash scripts/x.sh`, `python3 scripts/x.py`) — packagers sometimes strip the executable bit. Say whether the agent should run a script or read it.

**Per-layer skills** (CONVENTIONS §9) use the behecheck skeleton, in this order: `When to use` / `Connectivity` / `Reading the output` / `Exit codes` / `Caveats`. When the layer changes a verb, tool name, exit code or input shape, its skill changes too.

## Workflow — evaluation first

Copy this checklist and work through it. It applies to edits as much as to new skills: each change is backed by a scenario that showed the gap.

```
- [ ] 1. Write ≥3 scenarios that exercise the skill's job (realistic task, real paths)
- [ ] 2. Baseline: run each in a fresh subagent without the skill; record what it did and its reasoning verbatim
- [ ] 3. Classify each failure (table below) — if the baseline did not fail, stop: there is nothing to teach
- [ ] 4. Write the minimal skill that fixes the observed failures, nothing hypothetical
- [ ] 5. Lint: bash scripts/lint-skills.sh <folder> (from the repo root) → fix → repeat until "clean"
- [ ] 6. Re-run the scenarios in fresh subagents with the skill; read every transcript
- [ ] 7. Failures or new loopholes → revise the skill → back to step 5
- [ ] 8. Discipline skills: pressure-test (3+ combined pressures) until compliance holds
- [ ] 9. Run the scenarios on every model size that will load the skill
```

How to build scenarios, run baselines, use the author/tester loop, micro-test wording and pressure-test: [references/testing-skills.md](references/testing-skills.md).

The linter is `scripts/lint-skills.sh` at the beheskills repo root (`../../scripts/lint-skills.sh` from any skill folder: `workflow/<name>/`, `tools/<name>/`, `private/<name>/`). A new skill goes in `workflow/` when it is part of the agent workflow and in `tools/` when it runs a BEHEMOTION tool; the folder decides its plugin bundle. With no arguments it lints every skill.

## Match the form to the failure

Classify the baseline failure before writing guidance — the form that fixes one kind backfires on another.

| Baseline failure | Right form | Wrong form |
|---|---|---|
| Knows the rule, skips it under pressure | The rule with its reason near the top, each observed loophole as a conditional, a hook if it must always hold ([references/discipline-skills.md](references/discipline-skills.md)) | Soft "prefer…", "consider…"; shouting or excuse tables |
| Complies, but the output has the wrong shape | A recipe or contract: the output's parts, in order | A list of "don't"s |
| Leaves out a required element | A required slot in the template being filled | A prose reminder near the template |
| Behaviour should depend on a condition | A conditional on an observable predicate ("if `docs/plans/` has a plan, …") | An unconditional rule plus exemptions |

Two rules for any form:
- No vague nuance clauses ("don't X unless it matters"). Write a real exception as its own conditional on an observable predicate.
- Exemptions do not scope ("this limit doesn't apply to code blocks" still suppresses code blocks). Restructure so the rule cannot reach the exempt part.

## Anti-patterns

- Narrative ("in one session we found…") instead of a reusable rule.
- The same example in several languages; pick the most relevant one and make it complete.
- Workflow summary in the description — agents follow the summary and skip the body.
- Deeply nested references, or a reference file the agent can only find by luck.
- Fill-in-the-blank templates with generic labels (`helper1`, `step3`).
- Flowcharts for linear steps — numbered steps are clearer; keep a diagram only for a genuinely non-obvious decision, and never put code in it.
- Writing several skills in a batch and testing none.

## Long sessions

Skill work that cannot finish in the current context (several skills, long test campaigns): run skill `handoff` with target `self`, recording scenarios, baseline transcripts and which steps of the checklist are done; the next session resumes with skill `act` on that handoff file.
