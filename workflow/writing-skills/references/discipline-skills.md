# Discipline skills

Use this only when the baseline failure is a discipline failure: the agent knows the rule and skips it under pressure. For wrong-shaped or incomplete output, use a recipe or a required template slot instead.

## State the rule once, with its reason, near the top

A rule with its reason holds better than a louder rule: the agent can apply the reason to cases the rule did not list. Put it in the first lines of SKILL.md. After compaction only the start of an invoked skill survives.

```markdown
Write a failing test before the production code it covers. If code was written
first, set it aside and rebuild it from the tests: a test written to fit existing
code passes by construction and proves nothing.
```

## Name each observed loophole as a conditional

For every workaround seen in baseline or pressure runs, write a conditional on something observable, with the action to take. Do not add loopholes nobody was seen using.

```markdown
- Production code exists without a failing test behind it → set it aside and
  restart at step 1. A manual check does not count: it cannot be re-run.
```

A real exception is its own conditional on an observable predicate ("generated code, with the user's agreement → …"), never a vague "unless it matters".

## Trigger at the moment of temptation

Put the symptoms of being about to break the rule in the description's "Use when" part, so the skill loads at that moment: "Use when implementing a feature or bugfix, before writing implementation code, or when testing afterwards seems faster."

## Move what must always hold out of the skill

A skill is guidance the agent can still weigh. A rule that must hold every time (no commit with a red suite, no push to `main`) belongs in a hook, a pre-commit script or CI, with the skill pointing at it.

## Tone

- Plain imperatives with the reason. No ALL-CAPS, "CRITICAL", threats, excuse tables or appeals to authority or commitment: current models follow instructions closely and over-apply shouted rules to cases they were never meant for.
- Keep emphasis rare. If everything is bold, nothing is.
