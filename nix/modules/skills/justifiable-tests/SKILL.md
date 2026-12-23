---
name: justifiable-tests
description: Test code for meaningful failures that survive refactors. Use when writing or reviewing tests.
---

# Justifiable tests

Add or keep a test only when it catches a plausible failure in required behavior and pays for its maintenance cost. Follow explicit test requirements first; skip trivial getters, framework defaults, and source-text checks, and note significant untested behavior.

- **Test contracts, not internals.** Call the narrowest domain or public interface that exposes the failure. Derive expected values from contracts or hand-worked examples, never copied implementation logic. Assert error kinds or codes and postconditions (unchanged state, no partial writes, idempotent retries), not message text or mock call order. Snapshot only full-output contracts.
- **Prefer property-based testing where it fits.** For parsers, encoders, normalizers, data structures, stateful code, and refactors, test general properties (round-trips, idempotence, invariants, order independence, reference oracles, or stateful models) instead of repetitive example cases. Commit shrunk counterexamples as deterministic regression tests, and use an existing library rather than adding one for a single test.
- **Cover distinct failures.** Extend existing tests before adding overlapping cases. Prioritize regressions (confirm they fail before the fix and pass after), error paths, and boundaries (empty, zero, max, off-by-one). Put the expected behavior in the test name and comment only non-obvious intent.
- **Stay deterministic.** Inject clocks and seeds, never sleep, and log seeds on failure. Prefer contract-tested fakes over mocks, and mock external dependencies only when needed.
- **Use targeted techniques when they pay off.** Share one conformance suite across backends and fakes, commit frozen compatibility fixtures for old payload versions without regenerating them from current code, and fuzz untrusted parsers so they never crash or hang.
- **Ask when requirements are ambiguous.** Ask the user only when ambiguity changes the assertion.
