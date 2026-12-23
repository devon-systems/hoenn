# Go property-testing harness (`rapid` and `testing`)

Apply these Go-specific patterns alongside the specification, generator, and effect-reification principles in [`SKILL.md`](../SKILL.md).

**Zero-stall runner selection and sub-second package loops.** Run tests on the single leaf package (`go test -run TestLaw ./pkg/leaf > /tmp/gotest-<pkg>-<law>.log 2>&1`), which compiles and executes in `0.3–1.5s`. Check `go.mod` and `vendor/` first:

- **`pgregory.net/rapid` available (or fetchable in the ephemeral clone):** Use `rapid.Check(t, func(t *rapid.T) { ... })` and `t.Repeat(map[string]func(*rapid.T){ ... })` state machines (`-rapid.checks=500`), drawing small domains via `rapid.SampledFrom`, `rapid.IntRange(0, 4)`, and `rapid.Custom` for container-guided `(Container, Selector)` co-generation.
- **Offline workspace without `rapid`:** Never stall on blocked network fetches; write an in-package property driver over `testing/quick` or deterministic `math/rand/v2` (`rand.New(rand.NewPCG(seed, 0))`) generating `[]Op` slices of length `1..16` with an inline `ddmin` slice/op shrinker so shrinking stays instant with zero `go.mod` edits.

**Avoiding outer `t.TempDir()` sharing and `json.Marshal(map)` quotients.**

- _Per-trial directory isolation:_ calling `t.TempDir()` or `t.Setenv()` _outside_ `rapid.Check` / `quick.Check` shares one directory or environment across hundreds of trials; create `os.MkdirTemp("", "fsmap-*")` with `defer os.RemoveAll(dir)` _inside_ each trial closure and pass explicit `cmd.Dir` and `cmd.Env` to `exec.Command`.
- _Raw-wire JSON framing:_ `json.Marshal(map[string]any)` deduplicates keys and sorts map entries deterministically, hiding `encoding/json`'s **case-insensitive struct-field matching** (where `{"Role":"user","role":"admin"}` overwrites earlier fields!) and duplicate-key handling; emit raw `[]struct{ Key, RawVal string }` wire buffers alongside typed structs.

**Go-specific operational semantics and concurrency checks.**

- **Slice backing-array aliasing:** Probe `append` over sub-slices (`s[:k]` where `cap(s) > k`) mutating shared backing arrays across cached views or caller-retained buffers (force capacity cliffs with three-index `s[:k:k]` vs. slack capacity).
- **`nil` vs. empty slices/maps and interface-nil traps:** Vary `[]T(nil)` vs. `[]T{}` across JSON/protobuf roundtrips and `reflect.DeepEqual`, typed-`nil` pointers stored inside non-`nil` interfaces (`var p *MyErr = nil; var err error = p`), and randomized `map` iteration order leaking into supposedly canonical outputs.
- **Schedule linearizability (`-race`) and `context` cancellation:** Run concurrent caches, pools, and pipelines under `go test -race -count=10 ./pkg/leaf > /tmp/gotest-race-<pkg>.log 2>&1`, pairing `2–4` goroutines with cancelled `context.Context` deadlines mid-flight to verify `StateT` rollback and absence of data races or leaked goroutines.

**Clean `func Test...` extraction.** Express the shrunk `2–5` step counterexample as an idiomatic, dependency-free `func TestComponentInvariant(t *testing.T)` in the target package's `_test.go` style (restoring `go.mod`/`go.sum` to `target_sha` if `rapid` was added temporarily).
