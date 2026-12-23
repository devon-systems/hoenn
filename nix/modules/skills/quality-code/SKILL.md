---
name: quality-code
description: Use when implementing code changes or reviewing code. Do not use for browsing, explanation, diagnosis without implementation, generated code, or vendored code.
---

# Quality code

Write code a maintainer can read, change, and replace with no context from this conversation. Run the repository's formatter, linter, typechecker, and narrowest relevant tests first, then apply the checks below to what static tools do not catch.

## Scope and workflow

- **Precedence:** User requirements outrank repository instructions, which outrank local conventions, which outrank this skill. If you depart from an unsafe or coupled local pattern, explain why.
- **Diff discipline:** Touch only files required by the task; never restyle unrelated code. Before changing shared behavior, inspect all callers and tests and update every dependent file. Reuse existing types and contracts.
- **Contract gate:** Ask before changing product behavior, public contracts, wire and storage formats, or scope. Never commit debug hacks, one-off examples, or rejected chat preferences.
- **Honest verification:** Never claim checks you did not run.

## Naming, signatures, and flow

- **Names:** Write pronounceable full words (`customerAddress`, `currentNode`, `generationTimestamp`). Allow single-letter names only for loop indices (`i`, `j`, `k`) and generic type parameters (`T`, `K`, `V`). Allow short abbreviations only from `ctx`, `cfg`, `req`, `res`, `err`, `id`, `db`, `fs`, or existing repository idioms.
- **Units and purity:** Suffix every numeric duration, size, and rate with units (`timeoutMs`, `maxBytes`). Name booleans as states or questions, collections as plurals, and functions by action. Queries (`is*`, `has*`, `get*`, `find*`, `list*`, `check*`) must perform zero state writes.
- **Parameters:** Keep signatures to 0 to 3 parameters. At 4 or more, group into a named options struct or split the operation.
- **Nesting:** At 3 or more nesting levels, flatten with early returns or extract a named helper. Extract helpers only for clarity on non-trivial steps or reuse; never wrap a single trivial line.
- **Comments:** Comment only non-obvious invariants, constraints, compatibility rules, or design decisions. Delete comments that narrate syntax, restate identifiers, repeat chat history, or hold commented-out code.

## Boundaries, state, and errors

- **Explicit states:** If 2 or more booleans or optional fields encode mutually exclusive states (such as `paid` and `failed`), replace them with a tagged union, enum, or per-state type so invalid states are unrepresentable.
- **Single state owner:** Every mutable shared resource has one owner for writes, lifetime, synchronization, and cleanup; callers use its contract.
- **Justified abstractions:** Add an interface, trait, or indirection only when 2 or more real implementations or callers exist today (counting a contract-tested fake, not a mock-only interface or an imagined future).
- **Pure core, thin shell:** If a function mixes I/O with branching business logic, split out pure logic that takes values and returns values or typed errors. Inject clocks, randomness, ID generators, and external services instead of reading globals. Pair inverse operations (such as parse and format) behind one contract with deterministic ordering.
- **Bounded boundaries:** Every external call, query, stream, or batch at a boundary must define an explicit limit or page size, a timeout or cancellation path, and resource cleanup.
- **Atomic errors and untrusted input:** Validate before mutating so failures leave state unchanged and retries are idempotent. Return typed error kinds or codes for actionable failures, never bare strings. Decode untrusted input into typed values or typed errors without panicking, separate wire and storage types from domain types, and keep decoders for older versions.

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
