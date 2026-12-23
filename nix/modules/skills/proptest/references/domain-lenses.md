# Domain-specific invariant and defect lenses

Select the domain slices below matching the target subsystem alongside [`SKILL.md`](../SKILL.md) (or specialize the active slices into `state/operating-model.md` during Stage 1 of a campaign).

## 1. Coupled state, caches, storage engines, and concurrency

- **Coupled carriers and cached witnesses (`RepInv` conservation):** Step paired structures (map + eviction queue, primary + secondary index, arena + generation handles, overlay + backing store, and inline `(Data, CachedWitness)` flags such as `is_ascii`, `coderange`, `is_sorted`, `is_normalized`, or `hash_cached`) across overwrites, removals, reinsertions, capacity cliffs, and empty/singleton states—verifying `dom(idx) == live(alpha(c))` and checking that in-place mutation, slicing, or partial overwrite invalidates or recomputes cached witnesses.
- **Administrative observational identities:** Assert that representation-maintenance passes (`compact()`, `rehash()`, `rebalance()`, `defrag()`, `checkpoint() -> restore()`) preserve both `alpha(compact(c)) == alpha(c)` and subsequent Myhill–Nerode suffix behavior, and verify `cached_query(c) == recompute(alpha(c))` across warmups, size-preserving edits, and transitive invalidations.
- **Product-automaton synchronization (`A_coord x A_worker`) and async poll-drop cancellation:**
  - Across coupled loops, threads, or processes (`client <-> server`, `supervisor <-> worker`, `writer <-> compactor`), probe **pre-decision state latching** (mutating phase state before a downstream guard rejects the transition), **inverted guard-vs-transition ordering**, and **abort/timeout signals sharing normal completion flags**.
  - Model effectful operations via Moggi Kleisli signatures (`f : A -> Env -> S -> (Result<B, E> x S x Trace_IO)`): distinguish atomic rollback (`StateT S (Except E)`) from mutated error state (`ExceptT E (State S)`), verify external `Trace_IO` cleanup (tempfiles, staged renames, IPC writes, permits) across `Err`, and test **drop-at-every-poll cancellation safety** (`tokio::select!`, `asyncio` cancellation) because every `await` yield invalidates pre-`await` local state snapshots.
- **Join-semilattice `CRDT`s (`⊔`), `MVCC` write-skew (`Adya G2-item`), and fencing tokens:**
  - Verify `CRDT` and event-sourced merges under duplicate or out-of-order delivery (`a ⊔ a == a`), causal `Delete(k)` arriving _before_ delayed `Create(k)`, and **tombstone-compaction resurrection** when a lagging replica syncs after tombstones are reaped.
  - Under **Snapshot Isolation / MVCC**, probe concurrent transactions for **write-skew (`Adya G2-item`)**—reading overlapping invariants (`Read A, Read B`) and writing disjoint keys (`Write B', Write A'`) to violate a cross-key constraint without a row conflict—and verify distributed leases use **monotonic clocks (`Instant`) plus Kleppmann monotonic fencing tokens (`epoch_id`)** checked at the storage sink rather than wall-clock TTLs (`SystemTime`).
- **Linear/affine resources and aliasing topologies:** Probe stale-generation handle reuse after release (`1` vs. `!`), non-destructive value aliasing (`let p = diff(a, b); apply(a, p)` vs. `apply(fresh_a, p)`, `dst == src`, `f(tree, subtree_of(tree))`), interior pointer/index invalidation across growth-induced `realloc`/rehash, and re-entrant comparator/visitor/eviction/`Drop` hooks observing half-updated containers.

## 2. Parsers, codecs, streaming I/O, and multi-stage framing

- **Roundtrips, tuple-encoding injectivity, and AST spine invariance:**
  - Assert `parse(print(x)) == x`, **tuple-encoding injectivity and prefix-free framing** (`enc(a, b) == enc(a', b') => (a, b) == (a', b')`—raw delimiter concatenation like `format!("{ns}:{key}")` collides `("a:b", "c")` with `("a", "b:c")` without length prefixing or canonical escaping), and **structural AST spine invariance** (`parse(render(Tree(leaf)))`) when substituting arbitrary strings containing delimiters into structured URIs, globs, queries, configs, or `argv` leaves.
- **Streaming chunks, short reads, and `Read::take(limit)` EOF ambiguity:**
  - Assert chunk homomorphism (`parse_chunks([a, b]) == parse_chunks([a ++ b])`), test legal **short `read`/`write` splits** (`1..k` bytes per call vs. `read_exact`), check **`Read::take(limit)` / `LimitReader` truncation ambiguity** (`Ok(0)` at `limit` indistinguishable from clean `EOF` without probing `limit + 1` or frame closure), and verify `flush`/`close` error propagation (`BufWriter` `Drop`).
- **Chomsky recognizer inclusion (`L(G_check) ⊆ L(G_eval)`) and normalization commutation:**
  - Whenever a front-end check or pre-scanner gates a downstream evaluator—regex/split validator (regular) fronting a recursive-descent parser (context-free), `L->R` vs. `R->L` backslash/quote parity (`\\"`), regex `$` matching before a trailing `\n` (`0x0A`) instead of exact end-of-string `\z`, or permissive union decoders admitting inputs valid under two schemas—assert **`L(G_check) ⊆ L(G_eval)` plus semantic agreement (`forall x in L(G_check): pi_eval(x) == pi_check(x)`)**, tightening to `L(G_check) == L(G_eval)` for `dry_run` previews.
  - Test fixpoint idempotence vs. single-pass stripping (`norm(norm(x)) == norm(x)`) and `decode` / `normalize` commutation (`norm(decode(x))` vs. `decode(norm(x))`).

## 3. Compilers, static verifiers, planners, and numeric/bit-width cliffs

- **Cousot abstract-domain soundness (`alpha^# ⊣ gamma` and dual `gamma ⊣ alpha_b`):**
  - Over-approximating pruning filters, bloom/range summaries, and check-eliding verifier/JIT transfers `f^#(a)` (`alpha^# ⊣ gamma`) must satisfy **`live(c) ⊆ gamma(summary(c))` and `f(gamma(a)) ⊆ gamma(f^#(a))`** across deletions, `Z_2^w` wrap, `32->64`-bit sign/zero-extension, `INT_MIN / -1`, and shift masking.
  - Conversely, under-approximating membership or validity caches (`gamma ⊣ alpha_b`) must satisfy **`gamma(cache(c)) ⊆ valid(c)`** across invalidations.
- **Graph/planner topologies and cost proportionality:**
  - Exercise AST, planner, and dependency passes over cycles, diamonds, shared DAGs, and deletion holes (comparing query filters against flat `iter().filter(pred)` comprehensions), and check **cost proportionality** across `N = 16 -> 64 -> 256` alongside pre-validation `with_capacity(claimed_len)` allocations and un-reaped entries across repeated `Err` calls.
- **Comparator laws, numeric boundaries, and in-band sentinels:**
  - Assert quotient congruence (`a == b => hash(a) == hash(b)`, `cmp(a, b) == Equal`) and **strict-weak-ordering comparator laws** (irreflexivity, asymmetry, transitivity across `NaN`, `-0.0`/`+0.0`, UTF-8/locale tie-breakers, and `INT_MIN`/`INT_MAX`—catching `return a - b;` signed overflow in `qsort` and binary search).
  - Compare fixed-width `Z_2^w` against exact `Z` (`2^31 - 1` vs. `2^32` divisors, non-byte-aligned bit lengths `2047` vs. `8 * byte_len`), IEEE-754 cliffs (`2^53`, `1e400 -> inf`, `-0.0`/`+0.0`, `NaN`), and **in-band sentinel collapse** (`0`, `""`, `false`, signed `char` `0xFF == EOF`, or `-1` widened to `SIZE_MAX` / `u32::MAX` colliding with valid returns).

## 4. Naturality, C-ABI slices, and dynamic-language container quotients

- **Naturality and pushforward span drift (`index_A` applied to `pi(x)`):**
  - Computing byte offsets, slice bounds, or length caps in source carrier `A` and indexing un-mapped into `pi(x) in B` violates naturality whenever `pi` alters byte length—across `from_utf8_lossy` (`1`-byte invalid byte -> `3`-byte `\u{FFFD}`), Unicode NFC/NFKC or case-folding (`"ß" -> "SS"`, `"İ"`), CRLF or percent decoding, or streaming decompression.
- **Length-prefixed slices vs. C-ABI `NUL` and `snprintf` return semantics:**
  - Check `&str` / `[]byte` / `string_view` values containing interior `'\0'` bytes passed into `char*` consumers (`strlen`, `strcmp`, OS path calls), and C `snprintf(buf, cap, ...)` returning the _would-have-written_ length `>= cap` (advancing `off += snprintf(...)` past `cap` on truncation).
- **Dynamic-runtime container and key-coercion quotients (`PHP`, `JS/TS`, `Python`, `Go`):**
  - Test empty-map vs. empty-list collapse (`PHP` `json_decode('{}', true) === json_decode('[]', true) === []`), **integer-string key coercion** (`PHP` `"0"`/`"5"` object keys cast to `int` in `array`, colliding with positional indices in `get`/`without` and re-indexing to `0..k` under `array_merge`; `JS` numeric property ordering and `"__proto__"`), falsy `"0"` / `0` / `""` ternary coercions, `Python` `isinstance(True, int)`, and `Go` `encoding/json` case-insensitive struct-field overwrites.
