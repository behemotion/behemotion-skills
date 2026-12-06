# Parallel mode

One subagent per independent problem, all dispatched at once. Use it for
several unrelated failures or tasks — different test files, different
subsystems, different bugs — where solving one tells you nothing about the
others.

## Is it really independent?

Dispatch in parallel only when all hold:

- each problem can be understood without context from the others;
- no two agents would edit the same files or use the same mutable resource
  (database, port, fixture directory);
- order does not matter.

Do not use it when failures may share a root cause (fix one, others may
vanish — investigate together first), when you do not yet know what is
broken (exploratory debugging), or when understanding needs the whole system.
Shared state but separable work → run the agents one after another instead.

## Steps

1. **Group by domain.** One group per independent problem (for example: abort
   handling tests, batch completion tests, approval race tests).
2. **Write one focused brief per group.** Each brief is self-contained:
   - **Scope:** the one file or subsystem.
   - **Goal:** what "fixed" means (these tests pass, this behavior holds).
   - **Context:** the exact error messages and test names — pasted, not "see the logs".
   - **Constraints:** what must not change (other modules, production code,
     public interfaces). Ban the lazy fix explicitly ("do not just raise timeouts").
   - **Output:** a short summary of root cause and changes made.
3. **Dispatch every brief together** so they run concurrently. Specify each
   subagent's model explicitly (cheap for mechanical fixes, mid-tier for
   debugging, most capable for design judgment).
4. **Integrate.** When all return:
   - read each summary;
   - check whether any two touched the same code;
   - run the full suite — independent fixes can still collide;
   - spot-check the diffs; agents make systematic errors.
   Failures after integration → skill `debugging-systematically`.
5. **Ledger** each problem as a completed item, with its commits, when this
   mode runs inside a plan.

## Brief shape

```
Fix the 3 failing tests in src/agents/abort.test.ts:
1. "aborts with partial output" — expects 'interrupted at' in the message
2. "mixed completed and aborted tools" — the fast tool is aborted, not completed
3. "tracks pendingToolCount" — expects 3 results, gets 0

Likely timing issues. Read the tests, decide whether each is a timing
problem or a real bug, and fix the cause: event-based waiting instead of
sleeps, or a fix in the abort implementation. Do not just raise timeouts.
Do not change code outside src/agents/abort*.

Return: root cause per test, and what you changed.
```

## Common mistakes

- Too broad ("fix all the tests") — the agent gets lost. One domain per agent.
- No context ("fix the race") — paste errors and test names.
- No constraints — the agent refactors everything.
- Vague output ("fix it") — you cannot tell what changed.
