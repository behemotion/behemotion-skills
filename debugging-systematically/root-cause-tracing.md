# Root Cause Tracing

An error often surfaces deep in a call stack — a command run in the wrong directory, a
file written to the wrong place, a database opened with the wrong path. Fixing where it
surfaces treats the symptom. Trace backward until the original trigger is found, and
fix there.

Use it when the failure is not at the entry point, the stack is long, it is unclear
where an invalid value came from, or it is unclear which test triggers a problem. If
tracing hits a genuine dead end, fix at the symptom and add the layered checks from
the defense-in-depth technique described in the skill.

## Steps

1. **Observe the symptom.** `Error: git init failed in ~/project/packages/core`
2. **Find the immediate cause** — the line that does it:
   `await execFileAsync('git', ['init'], { cwd: projectDir });`
3. **Ask what called it**, one level at a time:
   `WorktreeManager.createSessionWorktree` ← `Session.initializeWorkspace` ←
   `Session.create` ← a test calling `Project.create`.
4. **Check the value passed at each level.** Here `projectDir = ''`; an empty `cwd`
   resolves to the process working directory, which is the source tree.
5. **Find the origin of the bad value.** A test read `context.tempDir` at module load,
   before `beforeEach` had set it, so it was still `''`.
6. **Fix at the origin** (here: make `tempDir` a getter that throws if read before
   setup), then add validation at the layers it passed through.

## Capturing the stack when manual tracing stalls

Log immediately **before** the dangerous operation, not after it fails, with full
context:

```typescript
async function gitInit(directory: string) {
  console.error('DEBUG git init:', {
    directory,
    cwd: process.cwd(),
    nodeEnv: process.env.NODE_ENV,
    stack: new Error().stack,
  });
  await execFileAsync('git', ['init'], { cwd: directory });
}
```

- In tests, write to stderr directly; a logger may be silenced.
- Include directory, working directory, relevant environment variables.
- `new Error().stack` (or the language's equivalent) shows the full call chain.

Run and filter: `npm test 2>&1 | grep 'DEBUG git init'`. In the output, look for test
file names and line numbers, and for a shared pattern (same test, same parameter).

## Finding the test that causes pollution

When something appears during a test run but the responsible test is unknown, run the
bisection script from the skill's folder, from the project root:

```bash
bash <skill-dir>/scripts/find-polluter.sh '.git' 'src/**/*.test.ts'
TEST_CMD='pnpm vitest run' bash <skill-dir>/scripts/find-polluter.sh 'tmp-out' 'test/**/*.spec.ts'
```

It runs each matching test file alone and stops at the first one after which the path
exists. Remove the polluting path before running it; files run while the path already
exists are skipped.
