# Condition-Based Waiting

Tests that sleep for a guessed duration race: they pass on a fast machine and fail
under load, in parallel, or in CI. Wait for the condition that matters, not for an
estimate of how long it takes.

Use it when a test contains `setTimeout`, `sleep`, or `time.sleep()`, is flaky, times
out in parallel runs, or waits for async work. Do not use it when the behavior under
test is itself timing (debounce, throttle, intervals) — then keep the delay and
comment why.

## Pattern

```typescript
// Guessing
await new Promise(r => setTimeout(r, 50));
expect(getResult()).toBeDefined();

// Waiting for the condition
await waitFor(() => getResult() !== undefined, 'result to be set');
expect(getResult()).toBeDefined();
```

| Waiting for | Condition |
|-------------|-----------|
| An event | `() => events.find(e => e.type === 'DONE')` |
| A state | `() => machine.state === 'ready'` |
| A count | `() => items.length >= 5` |
| A file | `() => fs.existsSync(path)` |
| A compound condition | `() => obj.ready && obj.value > 10` |

## Generic helper

```typescript
async function waitFor<T>(
  condition: () => T | undefined | null | false,
  description: string,
  timeoutMs = 5000,
): Promise<T> {
  const start = Date.now();
  while (true) {
    const result = condition();
    if (result) return result;
    if (Date.now() - start > timeoutMs) {
      throw new Error(`Timeout waiting for ${description} after ${timeoutMs}ms`);
    }
    await new Promise(r => setTimeout(r, 10));
  }
}
```

`condition-based-waiting-example.ts` in this skill's folder has event-stream variants
(`waitForEvent`, `waitForEventCount`, `waitForEventMatch`) and a before/after usage.

## Mistakes to avoid

- **Polling too fast** (every 1 ms) wastes CPU; about 10 ms is enough.
- **No timeout** loops forever; always time out with an error naming the condition.
- **Stale state**: read the value inside the loop, not once before it.

## When a fixed delay is correct

Only after first waiting for the triggering condition, only with a duration derived
from known timing, and always with a comment:

```typescript
await waitForEvent(manager, threadId, 'TOOL_STARTED'); // condition first
await new Promise(r => setTimeout(r, 200)); // tool ticks every 100 ms; need 2 ticks of output
```
