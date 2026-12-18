---
name: algo-qa
description: Audit and fix algorithms with differential tests, scale benchmarks, and Lean 4 proofs or counterexamples. Use only when the user explicitly invokes $algo-qa or asks for this skill by name. Do not infer use from an ordinary request to write, optimize, or review code.
disable-model-invocation: true
user-invocable: true
---

# Audit and fix algorithms

Follow repository instructions and language conventions before this skill.

Audit the function, module, or diff that the user names. If the user names no target, audit the algorithmic routines in the current repository's uncommitted changes.

Keep `.lean` files, naive oracles, fuzzers, and benchmarks in `mktemp -d`, never in the repository. Verify finished proofs with `scripts/check-lean <file.lean>` from this skill's directory, using its absolute path. For quick `#eval` or `bv_decide` counterexample checks, run `lean <file.lean>`, or `nix shell nixpkgs#lean4 -c lean <file.lean>` when `lean` is not on `PATH`. Confirm `git status --porcelain` shows no scratch artifacts in the repository before finishing.

## Extract the contract independently

Read callers, types, documentation, and existing tests before trusting the implementation. Write down preconditions, postconditions, tie-break rules, error paths, fixed-width integer bounds, and realistic input sizes. Do not copy the implementation's branches or assumptions into the contract.

## Break and measure the current code

Run these checks in `mktemp -d` before proving anything:

1. **Write a naive oracle.** Implement the simplest direct reference from the contract on small inputs, ignoring speed.
2. **Differential-test boundaries and random inputs.** Check empty, singleton, duplicate, unsorted, wraparound, max-value, and seeded random inputs against the oracle. Use the project's property-testing library when installed, or a seeded generator otherwise.
3. **Benchmark realistic scale.** Time the current implementation across small, typical, and maximum expected input sizes. Check runtime growth as input size doubles, allocations per call, repeated passes, and container overhead.

## Refute or prove tricky invariants in Lean

Model non-obvious invariants, greedy choices, pruning rules, tie-breakers, modular wraparound, and fixed-width bounds in a standalone `.lean` file with `import Std`:

- Model heaps, deques, maps, and disjoint sets with plain `List`, `Array`, or `Std.HashSet` helpers instead of proving container internals.
- Search for counterexamples first with `#eval` and `bv_decide`. Turn any Lean witness or stuck proof obligation into a concrete failing input against the real code.
- Prove sound invariants and candidate fixes with core tactics such as `simp`, `omega`, `grind`, `fun_induction`, and `decide`. Standalone files do not include Mathlib tactics such as `aesop` or `linarith`.
- Verify finished proofs with `scripts/check-lean <file.lean>`. It provisions Lean via Nix when needed, compiles with `-DwarningAsError=true`, and rejects custom axioms, `unsafe`, `@[implemented_by]`, `sorryAx`, and `_native` axioms, allowing only `propext`, `Quot.sound`, and `Classical.choice`.
- If a proof stalls, read only the matching section of [references/examples.md](references/examples.md) for `UInt64` kernel bounds, `termination_by` with `fun_induction`, rolling state, or hash-set and array accumulators.

## Patch defects and worthwhile bottlenecks

Leave already correct, fast code alone. Edit repository files only when differential tests, Lean, or benchmarks show a bug or a speedup worth the added complexity:

- Load and follow `$quality-code` for every code edit.
- When a fix changes algorithm logic, bounds, or invariants, prove it in Lean before porting to idiomatic target code. Skip Lean for representation-only changes such as preallocating capacity. Match Lean's assumptions on fixed-width overflow, signedness, slice bounds, aliasing, and recursion depth.
- Re-run the differential tests and scale benchmark against both the naive oracle and the original implementation. Revert any optimization that does not beat the original on the target workload.
- When fixing a correctness defect in a repository with tests, add a minimal deterministic regression test following `$justifiable-tests` and run the narrowest relevant test command.

## Rank findings by impact

List findings from highest to lowest impact:

- **Blocking.** Wrong output, broken invariant, overflow or precision loss, panic, or superlinear blowup on valid inputs.
- **Important.** Avoidable asymptotic work, repeated scans or allocations on hot paths, or unguarded boundary assumptions.
- **Verified.** Non-obvious invariants or bounds confirmed by differential tests and Lean with no defect found.

For each finding, state the location, the failing input or workload, the measured runtime delta or proof check, and whether you patched it. Keep the summary brief and place it after the findings. If no defects or bottlenecks exist, say so and state what you verified.
