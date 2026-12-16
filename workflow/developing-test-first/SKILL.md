---
name: developing-test-first
description: Drives every code change through red-green-refactor, writing a failing test and watching it fail before any production code exists. Use when implementing a feature, fixing a bug, refactoring, or changing behavior, before writing implementation code, and whenever writing, changing, or mocking in tests.
---

# Developing Test-First

Write the test. Watch it fail. Write the least code that makes it pass. Clean up.
A test never seen failing has not proven it can catch anything.

## The rule

Write a failing test before the production code it covers. If code was written
first — a spike, a manual check, an earlier session — set it aside and rebuild it
from the tests: a test written to fit existing code passes by construction and
proves nothing, and tests added "later" are rarely added.

Applies to features, bug fixes, refactors, and behavior changes. Exceptions only with
the user's explicit agreement: throwaway prototypes, generated code, configuration
files. Exploring first is fine; throw the exploration away and start test-first.

## The cycle

1. **RED — write one failing test.** One behavior, a name that describes it, real code
   (mocks only when unavoidable). Write the API you wish existed and assert on it.
2. **Watch it fail.** Run the test and confirm that:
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

Bug fixes follow the same cycle: the first test reproduces the bug and fails with the
reported symptom.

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

## When the cycle broke

- Production code exists without a failing test behind it, or a test is planned for
  "later" → set the code aside and restart at step 1. A manual check does not count:
  it cannot be re-run when the code changes.
- Short on time with code already written → writing tests around that code is not a
  shortcut to test-first (those tests pass by construction). Rebuild from tests, or tell
  the user plainly that the code is untested and let them decide; do not push it as done.
- A test failed for a reason you cannot explain → find out why before writing code.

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

An unticked box means a step was skipped: go back to it. Before claiming the work is done, use skill `verifying-before-completion`.
