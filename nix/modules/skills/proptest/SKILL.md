---
name: proptest
description: Build model-based property-testing suites or run a repository-wide property-testing campaign to find correctness bugs, challenge suite adequacy with semantic mutations, and reduce failures to deterministic regression tests and root-cause fixes. Use only when explicitly invoked.
disable-model-invocation: true
user-invocable: true
license: MIT
---

# Property testing

Model nontrivial modules (stores, caches, planners, codecs, config engines, parsers) as state machines and explore thousands of inputs and operation sequences until the implementation matches a simple reference model or shrinks to a minimal counterexample.

Follow repository instructions, `quality-code`, and `justifiable-tests` for permanent code and tests, `file-pr`, `technical-writing`, and `unslop` for PRs or reports, and `nix` when runtimes or compilers are missing.

Before writing test code, load the single harness guide matching the target runtime: [`references/rust.md`](references/rust.md), [`references/python.md`](references/python.md), [`references/go.md`](references/go.md), or [`references/rust-driver.md`](references/rust-driver.md) (for C/C++, CLI/daemon targets, or repos without a property-testing library). Scan [`references/domain-lenses.md`](references/domain-lenses.md) for invariants matching the subsystem.

## Mode selection

- **Single module (default):** Work inline or in a temporary discovery workspace under `/tmp` to model the module, find bugs, verify mutation adequacy, and deliver minimal fixes with standalone regression tests.
- **Repository-wide campaign:** Orchestrate parallel subagents in an isolated external workspace (`git clone --shared <repo> /tmp/<repo>-campaign/work` checked out detached at `target_sha`, leaving the user's checkout untouched).

## 1. Reference models and oracles

- **Exact verdicts:** Every generated input (valid or invalid) must assert an exact expected outcome (`Ok(val)` or `Err(kind)`), never a weak `is_ok() || is_expected_err()` smoke check.
- **Two-phase oracle design:** Build the black-box reference model first from public signatures, docs, and existing tests (plus recent `git log -p -n 3` on tricky corner tests) before reading method bodies so fast-path bugs cannot leak into the model. Read internals second to aim generators at cutoffs (`T - 1`, `T`, `T + 1`), chunk sizes, `TODO`/`FIXME` comments, and static-analysis suppression baselines.
- **Oracle strength ladder:** Prefer (1) state-machine refinement against a simple model, (2) in-repo differential checks (`SIMD` vs. scalar, streaming vs. batch, native extension vs. pure fallback), (3) cross-implementation or spec vectors, then (4) metamorphic rewrites. Never rely on `decode(encode(x)) == x` alone when encoder and decoder share helpers.

## 2. High-leverage generators and execution

- **Raw wire framing:** Never test untrusted parsers exclusively through canonicalizing host builders or maps that deduplicate keys or normalize escapes. Pair structured AST generators with raw wire emitters concatenating `(key, raw_fragment)` sequences, and include integer-string keys (`"0"`, `"1"`, `"-1"`), `""`, duplicates, and grammar delimiters.
- **Stateful reuse:** Drive 3 to 8 operations against one surviving instance, interleaving `Err` with `Ok`, omitting optional setters set on earlier steps, and delaying observation across `k` mutating steps so eager checks do not flush lazy state.
- **Shadowed fallbacks and live wiring:** Explicitly exercise pure-language fallbacks alongside native fast paths. Vary each config option (`opt_A != opt_B`) on a distinguishing input to prove it changes behavior, and test overriding a non-empty base collection (`[a, b]`) with an empty one (`[]`).
- **Two-tier search:** When a finite Cartesian product has 2,000 or fewer cells at under 1 ms per trial, enumerate 100% deterministically instead of random sampling. Give each law its own test function and case budget instead of multiplexing 15+ laws into one small budget. Co-generate `(Container, SelectorRecipe)` pairs so queries hit deep paths and shrink cleanly with the container.
- **Clean execution and build matrix:** Keep every trial pure with fresh per-trial temp dirs inside the trial closure and scrubbed child envs. Keep leaf loops fast (0.5 to 3 seconds), route noisy child `stderr` to logs or `DEVNULL`, and verify findings across debug and release builds (`--release`, `-O2 -DNDEBUG`, `python -O`) plus race detectors or `Miri` when available.

## 3. Mutation adequacy

Line coverage proves code ran, not that assertions caught bugs. Before trusting an all-green suite, test it against realistic 1 to 3 line semantic edits in an isolated copy (restoring exact bytes afterward):

- **Standalone:** Make at least 1 deliberate semantic flip and confirm the suite fails `Red`.
- **Full check:** Seed 6 to 10 realistic edits: dropped mode or context flags on recursive or wrapper calls, partial state left behind on `Err` paths, coupled-carrier drift (updating primary state without updating secondary index, cache, or length), and `<` vs. `<=` boundary flips.
- For every survivor that violates the contract on a concrete valid input, widen the generator or oracle until 0 non-equivalent probes survive.

## 4. Root-and-branch fixes and regression tests

- **Sweep siblings:** Trace `produce -> representation -> consume` upslope, grep for the fragile syntactic pattern across the workspace (silent `.ok()` / `unwrap_or_default()`, unchecked truncation, regex `$` vs. `\z`, debug-only `assert` guards, sentinel flattening), and close every live sibling path within the repo's compatibility boundary.
- **Hammer fixes:** Replay the full property suite and workspace integration tests against `target_sha` plus the candidate fix.
- **Standalone regressions:** Reduce each counterexample to minimal form and commit a deterministic regression test using literal inputs (no symbols introduced by the patch) so pre-fix `Red` replay fails on the behavioral assertion rather than a compile error. Retain full property suites only when they pass `justifiable-tests` or the user asked to keep them.

## 5. Repository-wide campaign workflow

Use this staged workflow when auditing an entire repository with subagents:

1. **Stage 1 (Recon and framing):** Run two parallel read-only subagents using [`references/contract-recon.md`](references/contract-recon.md) (public contracts, CI matrix, contributor policy) and [`references/repo-archaeology.md`](references/repo-archaeology.md) (brittle areas, `produce -> consume` boundaries, shared-input paths). Present inferred defaults and ask 2 to 4 high-value clarifying questions (target modules, caller preconditions, suite retention, PR vs. report output) before launching discovery.
2. **Stage 2 (Isolated discovery and adequacy):** Materialize `.git`-free snapshots under `/tmp/<repo>-campaign/trees/<module>` via `tar -C work --exclude=./.git -cf - . | tar -x -C trees/<module>` (never `git archive`, which honors `export-ignore`). Wrap build/test commands in a quiet `env/run-ci` script printing compact `(exit_code, minimal_input, location)` summaries. Spawn one discovery worker per module with this skill, the single matching language guide, and `references/domain-lenses.md`. Keep the live property suite in the snapshot, then dispatch an independent mutation-challenger subagent on a scratch copy until 0 non-equivalent probes survive.
3. **Stage 3 (Consolidation, clean staging, and skeptical review):** Consolidate co-originating defects into isolated single-decision patches verified with `git apply --check` against `target_sha`, hammer each patch against the Stage 2 property suites and integration tests, stage each fix on a fresh branch verifying `Red` before and `Green` after, and run a fresh read-only skeptical verifier that re-executes every reproduction and test command across debug and release builds. Never push to remotes or open PRs unless the user asked.
