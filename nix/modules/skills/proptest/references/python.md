# Python property-testing harness (`Hypothesis`)

Apply these Python-specific patterns alongside the specification, generator, and effect-reification principles in [`SKILL.md`](../SKILL.md).

**Fast leaf loops (`0.5–2s`).** Invoke `pytest path/to/test_law.py -k <law_name> -q -p no:cacheprovider` directly (adding `--no-cov` when `pyproject.toml` enables coverage plugins by default) so iteration stays sub-second and `.pytest_cache` never dirties `.git`-free scratch snapshots. Decorate discovery properties with `@settings(max_examples=300, deadline=None, database=None, print_blob=False)` while iterating, widening `max_examples=1000..2500` once initial laws hold, and redirect verbose runner traces to `/tmp/hypothesis-<module>-<law_name>.log`.

**Stateful machines, choice-stream co-generation, and raw-wire emitters.**

- _Stateful machines:_ subclass `hypothesis.stateful.RuleBasedStateMachine`, storing brute-force `self.model` (`dict`, `list`, `set`, exact `int` or `fractions.Fraction`) alongside `self.sut`, emitting handles into `Bundle`s, checking `RepInv` and `alpha(self.sut) == self.model` inside `@invariant()`, and mixing Groce swarm rule masks via `@initialize()`.
- _Dependent `(Container, Query)` co-generation:_ use `@st.composite` or `st.data()` (`data.draw(st.integers(0, len(live) - 1))`) rather than `assume(...)` filter loops so Hypothesis's `Conjecture` choice stream shrinks containers and derived queries together cleanly.
- _Avoiding `json.dumps(dict)` wire quotients:_ Python `dict` deduplicates keys before serialization and `json.loads('1e400')` silently returns `float('inf')` (accepted by `isinstance(x, float)` unless `math.isfinite(x)` is checked); pair `dict` strategies with raw `[(key, raw_fragment)]` string assembly covering duplicate keys, lone surrogates (`\ud800`), and embedded `\x00`.

**Avoiding `pytest` fixture aliasing.** Never pass function-scoped `tmp_path` or `monkeypatch` fixtures into an `@given` function—`pytest` constructs function fixtures _once_ across all generated examples, mutating shared state across trials and breaking shrink determinism. Enter `with tempfile.TemporaryDirectory() as fixture_dir:` _inside_ each `@given` call (or manage `TemporaryDirectory()` in `RuleBasedStateMachine.__init__` / `teardown()`), and run child processes with `subprocess.run(..., cwd=work, env=clean_env, check=False)`.

**Dynamic-type, optimization (`python -O`), numeric, and C-extension boundaries.**

- **Production `assert` elision (`python -O` / `PYTHONOPTIMIZE=1`):** Verify candidate fixes and input validation under `python -O`, where `assert` statements are stripped from bytecode.
- **`bool` subclassing `int` and truthiness traps:** In Python `isinstance(True, int)` is `True` (`True == 1`, `False == 0`); probe `bool` values passed to integer APIs alongside valid zero/empty falsy values (`0`, `0.0`, `"0"`, `""`, `[]`, `{}`) hitting `if val:` instead of `if val is not None:`, mutable default-argument aliasing across calls, and async `aclose()` cancellation mid-yield.
- **Exact `int` vs. fixed-width/float cliffs:** Python `int` is unbounded `Z`, whereas `struct.pack`, NumPy/Arrow buffers, SQLite, and `ctypes`/`PyO3`/`Cython` extensions wrap or fail at `2**31 - 1..2**31 + 1`, `2**53`, `2**63 - 1..2**63 + 1`, `-0.0`, and `math.nan`.

**Clean `pytest` / `unittest` extraction.** Translate the shrunk minimal sequence into a dependency-free `def test_<component>_<invariant>():` (or `unittest.TestCase` method) using plain literals and `assert actual == expected`, leaving zero `@given` scaffolding in repositories that do not retain Hypothesis.
