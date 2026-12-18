---
name: quality-code
description: Use when implementing code changes or reviewing code. Do not use for browsing, explanation, diagnosis without implementation, generated code, or vendored code.
---

# Quality code

Write code a maintainer can read, change, and replace with no context from this conversation.

## Scope and workflow

- **Follow precedence.** User requirements and repo instructions outrank local conventions, which outrank this skill. Depart from an unclear, coupled, or unsafe local pattern only with an explanation.
- **Stay focused.** Never restyle unrelated code. Inspect callers and tests before changing shared behavior, update every dependent file, and reuse existing types and contracts. Fix an adjacent bug and report it, or ask first if it expands scope.
- **Ask before contract changes.** Ask before altering product behavior, public contracts, data handling, or scope. Never turn a one-off example, debug hack, or rejected chat preference into permanent code.
- **Verify changes.** Run the narrowest relevant check and never claim checks you did not run.

## Naming, functions, and comments

- **Avoid abbreviations and LeetCode shortcuts.** Write pronounceable full words: `customerAddress`, `currentNode`, `previousValue`, and `generationTimestamp`, not `custAddr`, `curr`, `prev`, and `genTs`. Accept established idioms such as `ctx`, `cfg`, `req`, and `err` when their meaning is obvious.
- **Avoid single-letter names.** Reserve them for universal idioms such as `i` and `j` for loop indices or `T` for a generic type parameter.
- **Name for intent and side effects.** Name booleans as states or questions, collections as plurals, functions by action, and constants for domain rules, with units like `timeoutMs`. Queries never write or mutate state.
- **Keep signatures small.** Aim for 0 to 2 parameters. At 4 or more, use a named options struct or split the operation, without wrapping only to hit a count.
- **Keep flow flat.** Give each function one responsibility and one level of abstraction. Prefer named steps and early returns over dense expressions or deep nesting. Extract helpers for clarity or reuse, never for one trivial line. Treat size and nesting as warning signs, not quotas.
- **Comment why, not what.** Document non-obvious invariants, constraints, compatibility rules, or design decisions. Never narrate syntax, restate names, keep chat history, or leave commented-out or temporary code.

## Boundaries, state, and load

- **Make states explicit.** Avoid implicit state machines and make invalid states unrepresentable. Validate at boundaries, release resources, and avoid surprising defaults.
- **Own shared state.** Give mutable or shared state one owner for writes, lifetime, synchronization, and cleanup. Other code uses its contract.
- **Justify abstractions.** Add an abstraction only for multiple plausible implementations, independent change reasons, or simpler callers. Count a verified fake, not a mock-only interface. Never abstract an imagined future.
- **Handle real load.** Bound input, concurrency, retries, timeouts, failure, cancellation, cleanup, and partial results at the boundary with limits, pagination, streaming, batching, or backpressure.
- **Keep logic pure.** Make parsing, calculation, and policy take values and return values or typed errors with no I/O. Inject clocks, randomness, ID generators, and services instead of reading globals. Pair inverse operations like parse and format behind one contract, with real equality and deterministic ordering.
- **Fail atomically.** Give actionable errors a typed kind, not a message string. Validate before mutating so failures leave state unchanged, and make retries idempotent.
- **Parse untrusted input safely.** Decode untrusted data into typed values or typed errors and never panic. Separate wire and storage types from domain types, and keep decoders for older versions.

## Examples

```python
# Bad: cryptic names, hidden write, ambient clock, comment narrating syntax
def check_usr(u, t):  # check user
	u.last_seen = time.time()
	return u.exp < t

# Good: full names with units, pure query, injected time, why-comment
def is_session_expired(session, now_ms):
	# Inclusive of expires_at_ms so tokens stay valid until the next tick.
	return session.expires_at_ms < now_ms

# Bad: 5 positional args, unbounded fetch
def export_orders(db, tenant, start, end, include_void): ...

# Good: options struct, explicit limit at boundary
def export_orders(db, query: OrderQuery, *, page_size: int = 500): ...

# Bad: allows impossible states (paid and failed)
class Payment:
	paid: bool
	failed: bool
	receipt_id: str | None

# Good: each state holds only its valid fields
class Paid(NamedTuple):
	receipt_id: str

class Failed(NamedTuple):
	kind: PaymentErrorKind

# Bad: mixes I/O and policy, mutates before validating, deep nesting, string errors
def charge(db, user_id, cents):
	user = db.get(user_id)
	if user is not None:
		user.balance -= cents
		if user.balance >= 0:
			db.save(user)
			return "ok"
		return "overdraft"
	return "missing"

# Good: pure logic, early returns, validates before mutating, typed errors
def debit(account, cents):
	if cents <= 0:
		return Err(DebitError.INVALID_AMOUNT)
	if account.balance < cents:
		return Err(DebitError.INSUFFICIENT_FUNDS)
	return Ok(account.with_balance(account.balance - cents))
```
