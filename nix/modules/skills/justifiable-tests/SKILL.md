---
name: justifiable-tests
description: Test code for meaningful failures that survive refactors. Use when writing or reviewing tests.
---

# Justifiable tests

Add or keep a test only when it catches a plausible failure in required behavior and pays for its maintenance cost.

- **Skip low-value tests.** Follow explicit test requirements first. Skip trivial getters, framework defaults, and source-text checks, and note significant untested behavior.
- **Cover distinct failures.** Extend existing tests before adding overlapping cases. Prioritize regressions, error paths, and edge inputs like empty, zero, max, and off-by-one. Confirm regressions fail before the fix and pass after.
- **Name the behavior.** Put expected behavior in the test name. Comment only non-obvious intent.
- **Derive expected values independently.** Use contracts or hand-worked examples, never copied implementation logic.
- **Test contracts, not internals.** Call the narrowest interface that exposes the failure, like a domain function over an HTTP handler or private helper. Assert exact wording, structure, or call order only when required, and snapshot only full-output contracts.
- **Assert errors and postconditions.** Match error kinds or codes instead of message text. Verify unchanged state, no partial writes, and idempotent retries.
- **Stay deterministic.** Inject clocks and seeds, never sleep, and log seeds on failure. Reuse clarifying fixtures. Prefer contract-tested fakes over mocks, and mock external dependencies only when needed.
- **Check requirements when unsure.** Ask the user only when ambiguity changes the assertion.

## Examples

```python
title = "  Hello, World!  "
assert format_slug(title) == "-".join(title.lower().split())  # Bad: repeats logic
assert format_slug(title) == "hello-world"  # Good: hand-worked contract output

# Bad: coupled to mock calls and message text
def test_transfer():
	store = Mock()
	store.get.return_value = Account("a", 100)
	assert transfer(store, "a", "b", 500).message == "insufficient balance"
	store.save.assert_not_called()

# Good: names behavior, uses fake, checks error code and postconditions
def test_transfer_rejects_overdraft_without_changing_balances():
	store = FakeAccountStore({"a": 100, "b": 50})
	assert transfer(store, "a", "b", 500).code == ErrorCode.INSUFFICIENT_FUNDS
	assert store.balances() == {"a": 100, "b": 50}

# Bad: sleeps on wall clock
cache.set("k", "v", ttl=1)
time.sleep(1.1)
assert cache.get("k") is None

# Good: injects fake clock
clock = FakeClock(0)
cache = Cache(clock)
cache.set("k", "v", ttl=1)
clock.advance(1)
assert cache.get("k") is None
```

## Beyond examples

Use these only when they pass the rule above.

- **Properties.** Check `decode(encode(x)) == x`, `normalize(normalize(x)) == normalize(x)`, order independence, invariants, or monotonicity across empty, single, duplicate, unsorted, max-size, and Unicode inputs. Commit shrunk counterexamples as tests. Use an existing library and never add one for one test.
- **Reference oracle.** Compare against a simpler reference, like `indexed_search(rows, q) == [r for r in rows if matches(r, q)]` or the old code during a refactor.
- **Stateful model.** Replay random `put`, `get`, and `delete` sequences on caches, queues, or state machines against a simple model like an ordered map.
- **Conformance suite.** Run one parametrized suite against every backend and fake, like `PostgresStore`, `SqliteStore`, and `FakeStore`.
- **Compatibility fixtures.** Commit frozen old-version payloads like `testdata/order-v1.json` and assert current code reads them. Never regenerate them with current code.
- **Fuzzing.** Fuzz untrusted parsers and decoders like `parse_frame(raw)` so they never crash or hang. Seed with past regressions.
