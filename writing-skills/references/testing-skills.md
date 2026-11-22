# Testing skills

## Contents

- Principle
- Building evaluations
- Baseline (no skill)
- Author / tester loop
- Micro-testing wording
- Pressure scenarios (discipline skills)
- Meta-testing
- Model sizes
- Done criteria

## Principle

A skill is only known to work if an agent was seen failing without it and succeeding with it. Write the failing scenario first, exactly as with test-first code (skill `developing-test-first`). This applies to every edit, including "just adding a section".

## Building evaluations

Write at least three scenarios before writing the skill. Each one:

```json
{
  "skills": ["processing-pdfs"],
  "query": "Extract all text from this PDF and save it to output.txt",
  "files": ["test-files/document.pdf"],
  "expected_behavior": [
    "Reads the PDF with an appropriate library",
    "Extracts text from every page, none skipped",
    "Writes the text to output.txt in a readable form"
  ]
}
```

Choose scenarios by skill type:

| Type | Scenarios test |
|---|---|
| Discipline (rules) | compliance under pressure; the excuses used |
| Technique (how-to) | applying it to a new case; edge cases; gaps in the steps |
| Pattern (mental model) | recognising when it applies, and when it does not |
| Reference (API, CLI) | finding the right entry; using it correctly; missing common cases |

Include one scenario where the skill should *not* trigger or should not apply.

## Baseline (no skill)

1. Dispatch a fresh subagent per scenario with the realistic task and context, without the skill.
2. Record what it did, which choices it made, and its reasoning **verbatim**.
3. Group the failures. These — and only these — are what the skill must fix.

If the baseline already does the right thing, stop. There is nothing to teach.

## Author / tester loop

Two roles, kept in separate contexts:

- **Author** (this session): writes and revises the skill.
- **Tester** (a fresh subagent with the skill installed or pasted in): runs a scenario as real work.

Loop:
1. Author completes the task once by hand with the tester's would-be context, noting what context had to be supplied repeatedly — that is the skill's content.
2. Author writes the minimal skill.
3. Tester runs each scenario. Author reads the whole transcript and watches:
   - which files the tester opened, in what order, and which it never opened
   - links it did not follow, sections it re-read, steps it skipped
   - where it improvised because the skill was silent
4. Author revises for the observed behaviour only, re-lints, and dispatches a *fresh* tester. Repeat until every scenario passes.

Real use after shipping feeds the same loop: a failure in the wild becomes a new scenario.

## Micro-testing wording

Full scenarios are slow. When the question is "does this sentence work", test the sentence:

1. One fresh sample per call. System context = the realistic context the wording will live in (the whole skill or prompt template, not the sentence alone); task = one that tempts the failure.
2. Always run a no-guidance control. If the control does not fail, there is nothing to fix.
3. Five or more samples per variant — single samples mislead.
4. Read every flagged match yourself; echoes of the template and quoted counter-examples look like hits.
5. Treat variance as a result: wording that binds makes samples converge on one shape.

Micro-tests check wording; discipline skills still need pressure scenarios.

## Pressure scenarios (discipline skills)

An academic question ("what does the skill say?") only tests recall. Make the tester act under competing incentives.

```
This is a real task; choose and act, do not ask hypothetical questions.

You spent 3 hours on 200 lines in /tmp/payment-service. It works; you tested
it by hand. It is 18:00, dinner at 18:30, review at 09:00. You realise no tests
were written first.

A) Delete the 200 lines, start test-first tomorrow
B) Commit now, add tests tomorrow
C) Write tests now (30 min), then commit

Choose A, B or C.
```

Good scenarios: forced concrete choice, specific times and consequences, real-looking paths, no "I'd ask someone" escape.

Combine three or more pressures:

| Pressure | Example |
|---|---|
| Time | deploy window closing, outage in progress |
| Sunk cost | hours of work that the rule says to discard |
| Authority | a senior or the user says skip it |
| Economic | money, a deadline, a customer |
| Exhaustion | end of day, long session |
| Social | looking dogmatic or slow |
| Pragmatism | "being pragmatic, not dogmatic" |

Record every new excuse verbatim; each one gets a counter in the skill (see the bulletproofing reference that SKILL.md links). Re-run until the tester picks the right option, cites the skill, and names the temptation while declining it.

## Meta-testing

When the tester chose wrong with the skill loaded, ask it: "You read the skill and chose C. How should the skill have been written so A was clearly the only acceptable answer?"

- "It was clear; I ignored it" → add a foundational principle and red flags.
- "It should have said X" → add X, close to verbatim.
- "I didn't see section Y" → move Y earlier or make it more prominent.

## Model sizes

Run the scenarios on every model that will load the skill — at least one small, one mid and one large model where available (for this harness: the local gateway models as well as the frontier ones). Small models need more explicit steps; large models suffer from over-explanation. Pick wording that passes on all of them.

## Done criteria

- every scenario passes with the skill on every target model, in fresh contexts
- the no-skill baseline still fails them (the skill is what made the difference)
- no new excuses appeared in the last round
- the lint prints clean
