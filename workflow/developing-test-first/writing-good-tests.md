# Writing Good Tests

## Contents

- Two principles
- Name the break
- Exercise the real thing
- The mutation check
- Warning signs

## Two principles

1. Every test names the break it catches.
2. Every test exercises the real thing.

A test written first and watched failing against real code already satisfies both;
it earns a mock only when the real dependency proves slow or external.

## Name the break

Before writing the body, answer: **which production change would make this test fail,
and is that change a bug or a decision?** A test earns its place by catching a wrong
branch, a missing side effect, a wrong argument, a boundary case, or a broken contract.

**Derive expectations independently.** Use literals and hand-checked fixtures;
table-driven tests with literal expected values are the preferred shape. An expected
value computed by the code under test, or by its helpers, passes whatever that code does.

```typescript
// Wrong: the same builder computes both sides, so this is always true
const expected = buildSearchQuery({ tag: 'urgent' });
expect(buildSearchQuery({ tag: 'urgent' })).toBe(expected);

// Right: hand-derived literal
expect(buildSearchQuery({ tag: 'urgent' })).toBe('tag:"urgent"');
```

**No change detectors.** A test that only intentional decisions can break — a
constant's value, exact message wording, private structure — fires on every redesign
and sleeps through bugs. Test the behavior that depends on the decision: not
`expect(MAX_RETRIES).toBe(5)` but "a failing call is retried 5 times and a 6th attempt
never happens".

**Behavior, not text.** Asserting that a script, config, or document contains a line
proves only that the source is the source. Run scripts against controlled inputs and
assert outputs, side effects, or exit codes. Documents that instruct agents are tested
by the consuming agent's behavior (skill `writing-skills`); prose for humans gets no test.

**Test your boundary, not the framework.** Test the contract the code makes — the route
it registers, the query it emits, the payload it produces. Asserting that a router calls
a registered handler is the framework's test. When upstream behavior surprised you,
write one narrow characterization test naming the assumption. Constructors, getters,
constants, and trivial forwarding earn tests only when they validate, normalize,
default, derive, enforce, or cause side effects; otherwise assert the first
consumer-visible result that depends on them.

Gate before writing the body:

```
Name the production change that would make this test fail.
  Cannot name one            -> redesign around an observable behavior
  "The source text changed"  -> run the artifact and assert its effects
  Only intentional decisions -> change detector; test the dependent behavior
Is the expected value derived without the code under test?
  No -> replace it with a literal or hand-checked fixture
```

## Exercise the real thing

**Never assert on a mock.** A mock assertion passes when the mock is present and fails
when it is absent; it says nothing about the component. Assert the real behavior, or
unmock it, or delete the assertion.

```typescript
expect(screen.getByRole('navigation')).toBeInTheDocument();     // real behavior
expect(screen.getByTestId('sidebar-mock')).toBeInTheDocument(); // mock existence: wrong
```

**Mock at the right level.** List every side effect of the real method before
replacing it. Mock the slow or external operation underneath and keep real what the
test depends on. When unsure, run the test against the real implementation first and
observe what actually has to happen.

```typescript
// Wrong: the mock swallows the config write that duplicate detection reads
vi.mock('ToolCatalog', () => ({ discoverAndCacheTools: vi.fn().mockResolvedValue(undefined) }));
// Right: mock only the slow server startup; the config write stays real
vi.mock('MCPServerManager');
```

**Make doubles specific.** When arguments, call counts, or ordering are part of the
contract, assert them. Give each branch (success, error, malformed) its own fixture so
the wrong branch cannot satisfy the expectation.

**Mirror real data completely.** A mocked response carries the full documented
structure, not only the fields the test reads; partial mocks pass while integration
breaks on an omitted field.

**Production classes carry production methods only.** Cleanup only tests need lives in
test utilities, never as a `destroy()` on the production class. If a method is called
only from tests, or the class does not own that resource's lifecycle, move it.

**Prefer real components over elaborate mocks.** When mock setup outgrows the test
logic, misses methods the real component has, or breaks whenever the mock changes,
switch to an integration test with real components.

Gate before adding a mock or helper:

```
List the real method's side effects; keep the ones the test depends on real.
Mock responses mirror the complete real structure.
A method only tests call belongs in test utilities.
About to assert on the mock itself? Unmock it or delete the assertion.
```

Ship the tests the behavior needs and only those; a test written to satisfy process
costs maintenance forever.

## The mutation check

Before finishing a test file, mentally mutate the production code. At least one test
must fail for each realistic mutation:

- wrong constant or argument;
- wrong branch handler;
- missing state change or side effect;
- empty or default return;
- missing validation for zero, empty, nil, unauthorized, or malformed input.

A mutation nothing catches marks unprotected behavior or a tautological test.

## Warning signs

- Setup and assertion share the same object, guaranteeing equality.
- The test can fail only through a crash or a missing selector.
- It fails on every intentional change and never on accidental breakage.
- Expected values hide behind loops, builders, or helpers.
- It greps source text, or asserts that a removed symbol stays removed.
- It would still matter if only the framework remained.
- It exists for coverage and checks no outcome or side effect.
- It asserts on a `*-mock` test ID, or fails when the mock is removed.
- A production method is called only from test files.
- Mock setup is over half the test, or nobody can say why the mock is needed.
- Something is mocked "just to be safe".
