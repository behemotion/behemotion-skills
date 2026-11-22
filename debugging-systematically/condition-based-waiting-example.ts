// Condition-based waiting helpers for tests that observe an event stream.
// Adapt `EventSource` to whatever the code under test exposes; the polling shape stays the same.

export interface Event {
  type: string;
  data?: Record<string, unknown>;
}

export interface EventSource {
  getEvents(streamId: string): Event[];
}

const POLL_MS = 10;

function poll<T>(
  check: () => T | undefined,
  describeTimeout: () => string,
  timeoutMs: number,
): Promise<T> {
  return new Promise((resolve, reject) => {
    const start = Date.now();
    const tick = () => {
      const result = check(); // read fresh state on every tick
      if (result !== undefined) {
        resolve(result);
      } else if (Date.now() - start > timeoutMs) {
        reject(new Error(describeTimeout()));
      } else {
        setTimeout(tick, POLL_MS);
      }
    };
    tick();
  });
}

/** Resolve with the first event of `type`. */
export function waitForEvent(
  source: EventSource,
  streamId: string,
  type: string,
  timeoutMs = 5000,
): Promise<Event> {
  return poll(
    () => source.getEvents(streamId).find((e) => e.type === type),
    () => `Timeout waiting for ${type} event after ${timeoutMs}ms`,
    timeoutMs,
  );
}

/** Resolve with all events of `type` once at least `count` exist. */
export function waitForEventCount(
  source: EventSource,
  streamId: string,
  type: string,
  count: number,
  timeoutMs = 5000,
): Promise<Event[]> {
  let seen = 0;
  return poll(
    () => {
      const matching = source.getEvents(streamId).filter((e) => e.type === type);
      seen = matching.length;
      return matching.length >= count ? matching : undefined;
    },
    () => `Timeout waiting for ${count} ${type} events after ${timeoutMs}ms (got ${seen})`,
    timeoutMs,
  );
}

/** Resolve with the first event matching `predicate`; `description` names it in the timeout error. */
export function waitForEventMatch(
  source: EventSource,
  streamId: string,
  predicate: (event: Event) => boolean,
  description: string,
  timeoutMs = 5000,
): Promise<Event> {
  return poll(
    () => source.getEvents(streamId).find(predicate),
    () => `Timeout waiting for ${description} after ${timeoutMs}ms`,
    timeoutMs,
  );
}

// Usage
//
// Flaky — guesses how long each step takes:
//   const done = agent.sendMessage('Execute tools');
//   await new Promise((r) => setTimeout(r, 300)); // hope tools have started
//   agent.abort();
//   await done;
//   await new Promise((r) => setTimeout(r, 50));  // hope results have arrived
//   expect(toolResults.length).toBe(2);
//
// Reliable — waits for what the assertion depends on:
//   const done = agent.sendMessage('Execute tools');
//   await waitForEventCount(source, threadId, 'TOOL_CALL', 2);
//   agent.abort();
//   await done;
//   await waitForEventCount(source, threadId, 'TOOL_RESULT', 2);
//   expect(toolResults.length).toBe(2);
