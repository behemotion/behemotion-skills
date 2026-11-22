# Defense in Depth

After fixing a bug caused by invalid data, one check feels sufficient, but other code
paths, later refactors, and mocks can bypass it. Validate at every layer the data
crosses so the bug becomes structurally impossible, not merely fixed.

## The four layers

**1. Entry point** — reject obviously invalid input at the API boundary.

```typescript
function createProject(name: string, workingDirectory: string) {
  if (!workingDirectory?.trim()) throw new Error('workingDirectory cannot be empty');
  if (!existsSync(workingDirectory)) throw new Error(`workingDirectory does not exist: ${workingDirectory}`);
  if (!statSync(workingDirectory).isDirectory()) throw new Error(`not a directory: ${workingDirectory}`);
  // ...
}
```

**2. Business logic** — check the data makes sense for this operation.

```typescript
function initializeWorkspace(projectDir: string, sessionId: string) {
  if (!projectDir) throw new Error('projectDir required for workspace initialization');
  // ...
}
```

**3. Environment guard** — refuse dangerous operations in contexts where they are
never legitimate.

```typescript
async function gitInit(directory: string) {
  if (process.env.NODE_ENV === 'test') {
    const target = normalize(resolve(directory));
    if (!target.startsWith(normalize(resolve(tmpdir())))) {
      throw new Error(`Refusing git init outside temp dir during tests: ${directory}`);
    }
  }
  // ...
}
```

**4. Debug instrumentation** — record context for forensics when the other layers
miss something.

```typescript
logger.debug('About to git init', { directory, cwd: process.cwd(), stack: new Error().stack });
```

## Applying it

1. Trace the data flow: where the bad value originates and where it is used.
2. List every checkpoint the data passes through.
3. Add the appropriate check at each layer.
4. Test each layer independently: bypass layer 1 and confirm layer 2 catches it, and
   so on.

In practice each layer catches cases the others miss: alternative code paths skip
entry validation, mocks skip business-logic checks, platform differences need
environment guards, and instrumentation exposes structural misuse. Do not stop at one
validation point.
