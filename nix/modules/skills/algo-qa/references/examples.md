# Algorithm audit and proof patterns

Each Lean block is self-contained and checks with `lean -DwarningAsError=true` using only standard kernel axioms.

## Kernel `UInt64` overflow bounds

Modeling machine-width indices and offsets with `UInt64` exposes wraparound defects that unbounded `Nat` hides, then verifies the overflow-safe fix.

```lean
import Std

namespace FixedWidthBounds

def buggyInBounds (offset len cap : UInt64) : Bool := offset + len ≤ cap

theorem buggyInBounds_unsound :
    ∃ offset len cap : UInt64,
      buggyInBounds offset len cap = true ∧ offset.toNat + len.toNat > cap.toNat :=
  ⟨UInt64.ofNat (2^64 - 4), 8, 10, by decide, by decide⟩

def safeInBounds (offset len cap : UInt64) : Bool :=
  len ≤ cap && offset ≤ cap - len

theorem safeInBounds_iff (offset len cap : UInt64) :
    safeInBounds offset len cap = true ↔ offset.toNat + len.toNat ≤ cap.toNat := by
  simp only [safeInBounds, Bool.and_eq_true, decide_eq_true_eq, UInt64.le_iff_toNat_le]
  constructor
  · rintro ⟨hlen, hoff⟩
    rw [UInt64.toNat_sub_of_le _ _ (UInt64.le_iff_toNat_le.mpr hlen)] at hoff; omega
  · intro h
    refine ⟨by omega, ?_⟩
    rw [UInt64.toNat_sub_of_le _ _ (UInt64.le_iff_toNat_le.mpr (by omega))]; omega

def safeMid (lo hi : UInt64) : UInt64 := lo + (hi - lo) / 2

theorem safeMid_bounds (lo hi : UInt64) (h : lo ≤ hi) :
    lo ≤ safeMid lo hi ∧ safeMid lo hi ≤ hi := by
  have hle : lo.toNat ≤ hi.toNat := UInt64.le_iff_toNat_le.mp h
  have hlt : lo.toNat + (hi.toNat - lo.toNat) / 2 < UInt64.size := by
    have := hi.toNat_lt_size; omega
  have hmid : (safeMid lo hi).toNat = lo.toNat + (hi.toNat - lo.toNat) / 2 := by
    simp [safeMid, UInt64.toNat_add, UInt64.toNat_div, UInt64.toNat_sub_of_le _ _ h,
      Nat.mod_eq_of_lt hlt]
  simp only [UInt64.le_iff_toNat_le, hmid]; omega

#print axioms buggyInBounds_unsound
#print axioms safeInBounds_iff
#print axioms safeMid_bounds

end FixedWidthBounds
```

`bv_decide` emits a `_native.bv_decide` axiom. Use `bv_decide` to find counterexamples, then rewrite `UInt64` inequalities through `toNat`, `UInt64.toNat_sub_of_le`, and `Nat.mod_eq_of_lt` so `omega` finishes in the kernel.

## Relational contracts with `termination_by` and `fun_induction`

On sorted arrays with duplicates, linear scan returns the first matching index while binary search can return any matching index. Prove that both satisfy the shared `Spec` relation instead of proving `fast = naive`.

```lean
import Std

namespace SortedSearch

def Sorted (xs : Array Int) : Prop :=
  ∀ i j (hi : i < xs.size) (hj : j < xs.size), i ≤ j → xs[i] ≤ xs[j]

def Spec (xs : Array Int) (target : Int) (res : Option Nat) : Prop :=
  match res with
  | some idx => ∃ h : idx < xs.size, xs[idx] = target
  | none => ∀ i (hi : i < xs.size), xs[i] ≠ target

def naiveFrom (xs : Array Int) (target : Int) (i : Nat) : Option Nat :=
  if h : i < xs.size then
    if xs[i] == target then some i else naiveFrom xs target (i + 1)
  else none
termination_by xs.size - i
decreasing_by omega

def naive (xs : Array Int) (target : Int) : Option Nat := naiveFrom xs target 0

theorem naiveFrom_spec (xs : Array Int) (target : Int) (start : Nat)
    (hbefore : ∀ k (hk : k < xs.size), k < start → xs[k] ≠ target) :
    Spec xs target (naiveFrom xs target start) := by
  fun_induction naiveFrom xs target start with
  | case1 i hi hmatch => exact ⟨hi, by simpa using hmatch⟩
  | case2 i hi hmiss ih =>
    apply ih; intro k hk hlt
    rcases (by omega : k < i ∨ k = i) with h | rfl
    · exact hbefore k hk h
    · simpa using hmiss
  | case3 i hdone => intro k hk; exact hbefore k hk (by omega)

theorem naive_correct (xs : Array Int) (target : Int) : Spec xs target (naive xs target) :=
  naiveFrom_spec xs target 0 (by intro _ _ h; omega)

def bsearch (xs : Array Int) (target : Int) (lo hi : Nat) (hhi : hi ≤ xs.size) : Option Nat :=
  if h : lo < hi then
    let mid := lo + (hi - lo) / 2
    have hmid : mid < xs.size := by omega
    if xs[mid] == target then some mid
    else if xs[mid] < target then bsearch xs target (mid + 1) hi hhi
    else bsearch xs target lo mid (by omega)
  else none
termination_by hi - lo
decreasing_by all_goals omega

def fast (xs : Array Int) (target : Int) : Option Nat :=
  bsearch xs target 0 xs.size (Nat.le_refl _)

theorem bsearch_spec (xs : Array Int) (target : Int) (hsorted : Sorted xs)
    (lo hi : Nat) (hhi : hi ≤ xs.size)
    (hlow : ∀ k (hk : k < xs.size), k < lo → xs[k] < target)
    (hhigh : ∀ k (hk : k < xs.size), hi ≤ k → target < xs[k]) :
    Spec xs target (bsearch xs target lo hi hhi) := by
  fun_induction bsearch xs target lo hi hhi with
  | case1 lo hi hhi hlt mid hmid hhit => exact ⟨hmid, by simpa using hhit⟩
  | case2 lo hi hhi hlt mid hmid hneq hlt_val ih =>
    apply ih
    · intro k hk hk_lt; have := hsorted k mid hk hmid (by omega); omega
    · exact hhigh
  | case3 lo hi hhi hlt mid hmid hneq hge_val ih =>
    apply ih hlow; intro k hk hmk
    have : xs[mid] ≠ target := by simpa using hneq
    have := hsorted mid k hmid hk hmk; omega
  | case4 lo hi hhi hdone =>
    intro k hk
    by_cases h : k < lo
    · have := hlow k hk h; omega
    · have := hhigh k hk (by omega); omega

theorem fast_correct (xs : Array Int) (target : Int) (hsorted : Sorted xs) :
    Spec xs target (fast xs target) :=
  bsearch_spec xs target hsorted 0 xs.size (Nat.le_refl _)
    (by intro _ _ h; omega) (by intro _ _ h; omega)

#print axioms naive_correct
#print axioms fast_correct

end SortedSearch
```

Pair `termination_by hi - lo` and `decreasing_by all_goals omega` with `fun_induction` so proof cases match recursive branches and reuse inline bounds witnesses like `hmid : mid < xs.size`. Use lower-bound search instead when callers require the lowest matching index.

## Rolling state

Scanning all contiguous subarrays takes quadratic time. Carrying the best suffix at the current element alongside the best sum seen so far runs in linear time and constant space.

```lean
import Std

namespace MaxSubarray

def maxPrefix : List Int → Int
  | [] => 0
  | x :: xs => max 0 (x + maxPrefix xs)

def naive : List Int → Int
  | [] => 0
  | x :: xs => max (maxPrefix (x :: xs)) (naive xs)

theorem prefix_sum_le (p xs : List Int) (h : p <+: xs) : p.sum ≤ maxPrefix xs := by
  induction xs generalizing p with
  | nil => rcases h with ⟨_, h⟩; cases p <;> simp_all [maxPrefix]
  | cons x xs ih =>
    cases p with
    | nil => simp [maxPrefix]; omega
    | cons y ys =>
      rcases List.cons_prefix_cons.mp h with ⟨rfl, hpre⟩
      have := ih ys hpre; simp [maxPrefix]; omega

theorem maxPrefix_attained (xs : List Int) : ∃ p, p <+: xs ∧ p.sum = maxPrefix xs := by
  induction xs with
  | nil => exact ⟨[], List.nil_prefix, rfl⟩
  | cons x xs ih =>
    rcases ih with ⟨p, hpre, hsum⟩
    by_cases h : 0 ≤ x + maxPrefix xs
    · exact ⟨x :: p, List.cons_prefix_cons.mpr ⟨rfl, hpre⟩, by simp [maxPrefix, hsum]; omega⟩
    · exact ⟨[], List.nil_prefix, by simp [maxPrefix]; omega⟩

theorem naive_contract (xs : List Int) :
    (∀ s, s <:+: xs → s.sum ≤ naive xs) ∧ (∃ s, s <:+: xs ∧ s.sum = naive xs) := by
  induction xs with
  | nil =>
    refine ⟨fun s h => ?_, [], List.nil_infix, rfl⟩
    cases List.infix_nil.mp h; simp [naive]
  | cons x xs ih =>
    rcases ih with ⟨hub, s, hinf, hs⟩
    refine ⟨fun t ht => ?_, ?_⟩
    · rcases List.infix_cons_iff.mp ht with hpre | htail
      · have := prefix_sum_le t (x :: xs) hpre; simp [naive]; omega
      · have := hub t htail; simp [naive]; omega
    · rcases maxPrefix_attained (x :: xs) with ⟨p, hpre, hp⟩
      by_cases h : naive xs ≤ maxPrefix (x :: xs)
      · exact ⟨p, hpre.isInfix, by simp [naive, hp]; omega⟩
      · exact ⟨s, List.infix_cons_iff.mpr (Or.inr hinf), by simp [naive, hs]; omega⟩

def loop : List Int → Int → Int → Int
  | [], _, best => best
  | x :: xs, cur, best =>
    let cur' := max 0 (cur + x)
    loop xs cur' (max best cur')

def fast (xs : List Int) : Int := loop xs 0 0

theorem bounds (xs : List Int) : 0 ≤ maxPrefix xs ∧ maxPrefix xs ≤ naive xs :=
  ⟨by simpa using prefix_sum_le [] xs List.nil_prefix,
   by cases xs <;> simp [maxPrefix, naive] <;> omega⟩

theorem loop_eq (xs : List Int) (cur best : Int) (hcur : 0 ≤ cur) (hbest : cur ≤ best) :
    loop xs cur best = max best (max (cur + maxPrefix xs) (naive xs)) := by
  induction xs generalizing cur best with
  | nil => simp [loop, maxPrefix, naive]; omega
  | cons x xs ih =>
    simp only [loop]
    rw [ih (max 0 (cur + x)) (max best (max 0 (cur + x))) (by omega) (by omega)]
    have := bounds xs; simp only [maxPrefix, naive]; omega

theorem fast_eq_naive (xs : List Int) : fast xs = naive xs := by
  rw [fast, loop_eq xs 0 0 (by omega) (by omega)]
  have := bounds xs; omega

#print axioms naive_contract
#print axioms fast_eq_naive

end MaxSubarray
```

State `loop_eq` for arbitrary reachable `cur` and `best` under `0 ≤ cur` and `cur ≤ best` so `omega` closes every `max` branch in one step. Widen the sum accumulator or check bounds when porting from `Int` to fixed-width integers.

## Hash-set and array accumulators

Stable deduplication keeps the first occurrence of each element in input order. A naive scan over `seen` takes quadratic time:

```python
from collections.abc import Sequence


def dedup_naive(values: Sequence[int]) -> list[int]:
	seen: list[int] = []
	for value in values:
		if value not in seen:
			seen.append(value)
	return seen
```

Prove the contract on `naive`, then replace the list scan with `Std.HashSet` and `Array.push` in one tail-recursive pass:

```lean
import Std

namespace StableDedup

def naiveAux (seen : List Int) : List Int → List Int
  | [] => []
  | x :: xs => if x ∈ seen then naiveAux seen xs else x :: naiveAux (x :: seen) xs

def naive (xs : List Int) : List Int := naiveAux [] xs

theorem mem_naiveAux (seen xs : List Int) (y : Int) :
    y ∈ naiveAux seen xs ↔ y ∈ xs ∧ y ∉ seen := by
  induction xs generalizing seen with
  | nil => simp [naiveAux]
  | cons x xs ih => simp only [naiveAux]; split <;> simp_all <;> grind

theorem nodup_naiveAux (seen xs : List Int) : (naiveAux seen xs).Nodup := by
  induction xs generalizing seen with
  | nil => simp [naiveAux]
  | cons x xs ih =>
    simp only [naiveAux]; split
    · exact ih seen
    · simp [List.nodup_cons, mem_naiveAux, ih (x :: seen)]

theorem naive_contract (xs : List Int) :
    (naive xs).Nodup ∧ ∀ y, y ∈ naive xs ↔ y ∈ xs :=
  ⟨nodup_naiveAux [] xs, fun y => by simp [naive, mem_naiveAux]⟩

def fastAux (seen : Std.HashSet Int) (acc : Array Int) : List Int → Array Int
  | [] => acc
  | x :: xs =>
    if seen.contains x then fastAux seen acc xs
    else fastAux (seen.insert x) (acc.push x) xs

def fast (xs : List Int) : Array Int := fastAux ∅ #[] xs

theorem fastAux_eq (xs : List Int) (seenList : List Int) (seenSet : Std.HashSet Int)
    (acc : Array Int) (hseen : ∀ z, z ∈ seenSet ↔ z ∈ seenList) :
    (fastAux seenSet acc xs).toList = acc.toList ++ naiveAux seenList xs := by
  induction xs generalizing seenList seenSet acc with
  | nil => simp [fastAux, naiveAux]
  | cons x xs ih =>
    simp only [fastAux, naiveAux, Std.HashSet.contains_iff_mem, hseen x]
    split
    · exact ih seenList seenSet acc hseen
    · rw [ih (x :: seenList) (seenSet.insert x) (acc.push x)]
      · simp [Array.toList_push, List.append_assoc]
      · intro z; simp [Std.HashSet.mem_insert, hseen z]; grind

theorem fast_eq_naive (xs : List Int) : (fast xs).toList = naive xs := by
  simpa [fast, naive] using fastAux_eq xs [] ∅ #[] (by simp)

#print axioms naive_contract
#print axioms fast_eq_naive

end StableDedup
```

Generalize every mutated accumulator in `induction xs generalizing seenList seenSet acc` and carry `∀ z, z ∈ seenSet ↔ z ∈ seenList`. After `simp [Std.HashSet.mem_insert]`, `grind` closes the equality split. Do not pass `eq_comm` to `simp`, which can loop.

Port `fastAux` as an iterative `for` loop rather than Python recursion, which hits `RecursionError` near 1,000 items. Differential-test and benchmark candidates against `dedup_naive`:

```python
from collections.abc import Sequence
from hypothesis import given, strategies as st


def dedup_set(values: Sequence[int]) -> list[int]:
	seen: set[int] = set()
	unique_values: list[int] = []
	for value in values:
		if value not in seen:
			seen.add(value)
			unique_values.append(value)
	return unique_values


def dedup(values: Sequence[int]) -> list[int]:
	return list(dict.fromkeys(values))


@given(st.lists(st.integers()))
def test_dedup_matches_baseline(values: list[int]) -> None:
	assert dedup_set(values) == dedup_naive(values)
	assert dedup(values) == dedup_naive(values)
```

CPython's insertion-ordered `dict.fromkeys` runs the same hash-table pass in C, beats `dedup_set` on wall time, and passes the `hypothesis` check against `dedup_naive`. Keep `dedup` over `dedup_set`.
