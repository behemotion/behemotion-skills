---
name: developing-test-first
description: Drives every code change through red-green-refactor, writing a failing test and watching it fail before any production code exists. Use when implementing a feature, fixing a bug, refactoring, or changing behavior, before writing implementation code, and whenever writing, changing, or mocking in tests.
---

# Developing Test-First

Write the test. Watch it fail. Write the least code that makes it pass. Clean up.
A test never seen failing has not proven it can catch anything.

## The rule

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Production code written before its test gets deleted, not kept "as reference" and
not adapted while the tests are written. Re-implement it from the tests.

Applies to features, bug fixes, refactors, and behavior changes. Exceptions only with
the user's explicit agreement: throwaway prototypes, generated code, configuration
files. Exploring first is fine; throw the exploration away and start test-first.

## The cycle

1. **RED — write one failing test.** One behavior, a name that describes it, real code
   (mocks only when unavoidable). Write the API you wish existed and assert on it.
2. **Watch it fail.** Run the test. Mandatory. Confirm that:
   - it fails rather than errors (an error means fix the test setup and re-run);
   - the failure message is the one expected;
   - it fails because the behavior is missing, not because of a typo.

   If it passes immediately, it tests existing behavior: change the test.
3. **GREEN — write the minimum code to pass.** No extra options, no unrelated cleanup,
   no "while I'm here". Anything the test does not demand is out.
4. **Watch it pass.** Run it again, then run the project's **whole** test suite
   (`pytest`, `npm test`, `cargo test` — whatever the repo uses), even if the task named
   one file. A task's scope bounds the deliverable, not the verification. Confirm:
   - the new test passes and every other test still passes;
   - output is pristine (no new errors or warnings).

   If the new test fails, fix the code, not the test. If another test fails, fix it now.
   Report every failure seen by name, including ones not caused by this change.
5. **REFACTOR — only while green.** Remove duplication, improve names, extract helpers.
   Re-run after each step; add no behavior.
6. **Repeat** with the next failing test for the next behavior.

## Example: bug fix

Bug: an empty email is accepted.

```typescript
test('rejects empty email', async () => {
  const result = await submitForm({ email: '' });
  expect(result.error).toBe('Email required');
});
```

Run → `FAIL: expected 'Email required', got undefined` (the right failure). Then:

```typescript
function submitForm(data: FormData) {
  if (!data.email?.trim()) return { error: 'Email required' };
  // ...
}
```

Run → pass; run the full suite → pass. Every bug fix starts with a test that
reproduces it; never fix a bug without one.

## Writing the tests themselves

Before writing or changing any test, adding a mock, or adding a test helper, read
[writing-good-tests.md](writing-good-tests.md). Its core rules:

- Name the production change that would make the test fail before writing the body.
- Derive expected values by hand, never with the code under test.
- Assert on real behavior, never on the mock.
- Learn a dependency's side effects before mocking it; mock the slow or external level.
- Test-only code lives in test utilities, not in production classes.

A good test is minimal (an "and" in its name means split it), named for the behavior,
and shows the intended API.

## Red flags — stop, delete the code, restart test-first

- Production code exists before its test.
- A test was written after the implementation, or is planned "later".
- A new test passed on its first run.
- The failure cannot be explained.
- "Already tested it manually."
- "Tests after achieve the same thing" / "it's the spirit, not the ritual".
- "Keep it as reference" / "adapt the existing code".
- "Too much time sunk to delete it."
- "Too simple to test" / "this case is different".

## When stuck

| Problem | Do |
|---------|-----|
| Unsure how to test it | Write the wished-for API and the assertion first; ask the user if still stuck |
| Test is complicated | The design is complicated; simplify the interface |
| Everything must be mocked | The code is too coupled; inject dependencies |
| Setup is huge | Extract helpers; if still huge, simplify the design |
| Existing code has no tests | Add tests for the code being touched |

## Done checklist

- [ ] Every new function or method has a test
- [ ] Each test was watched failing, for the expected reason, before the code existed
- [ ] Each piece of code is the minimum its test required
- [ ] The full suite passes with pristine output
- [ ] Tests exercise real code; any mock is justified
- [ ] Edge cases and error paths are covered

A box that cannot be ticked means test-first was skipped: go back and do it. Before
claiming the work is done, use skill `verifying-before-completion`.
