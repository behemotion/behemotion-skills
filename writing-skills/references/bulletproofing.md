# Bulletproofing discipline skills

Use this only when the baseline failure is a discipline failure: the agent knows the rule and skips it under pressure. For wrong-shaped or incomplete output, prohibitions backfire — use a recipe or a required template slot instead.

## Close each loophole by name

Stating the rule is not enough; forbid the specific workaround that was observed.

```markdown
Code written before its test? Delete it and start over.
- Do not keep it as "reference".
- Do not "adapt" it while writing the tests.
- Delete means delete.
```

## Cut off "spirit, not letter"

Put this near the top of the skill:

```markdown
Violating the letter of the rule is violating the spirit of the rule.
```

## Counter the recorded excuses

Every excuse from baseline and pressure runs gets a row, worded as the agent worded it:

```markdown
| Excuse | Reality |
|---|---|
| "Too simple to test" | Simple code breaks; the test takes a minute. |
| "I'll add tests after" | A test written after passes immediately and proves nothing. |
| "Keep it as reference" | You will adapt it — that is testing after. Delete it. |
```

Only add rows for excuses actually observed. Do not repeat the rules section in table form.

## Red flags list

A short self-check list of thoughts that mean "stop":

```markdown
## Red flags — stop and start over
- Code exists before its test
- "I already tested it by hand"
- "This case is different because…"
```

## Description

Add the symptoms of being about to break the rule to the description's "Use when" part, so the skill loads at the moment of temptation: "Use when implementing a feature or bugfix, before writing implementation code, or when testing afterwards seems faster."

## Wording that holds

- Firm, direct imperatives ("Never", "Always", "No exceptions") for discipline rules; they work through clear authority, not volume.
- Ask for an explicit commitment at the decision point ("State which option you chose and why").
- Do not flatter or plead; it weakens rules.
- Keep emphasis rare. If everything is bold or capitalised, nothing is.
