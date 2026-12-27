import Unfolding.Basic

/-!
**Paths and lassos are orbits** (`docs/notation.md`).

A `Choice` picks, at every vertex, one next vertex: itself or a neighbour along an
arrow. Following it from a start gives an orbit. `unfold_adj_iff` says that the
arrows of U(G) are exactly the steps of all such orbits, each taken up to and
including the first repeat. So U(G) can also be written

    U(G) = { f^d r · d → f^(d+1) r · (d+1) : f a choice, r a start, d < τ },

with τ the time of the first repeat. It covers every variant with stays: directed
or not, and any set of starts.
-/

namespace Unfolding
namespace Graph

variable {G : Graph}

/-- One next vertex for every vertex: itself or an out-neighbour. -/
structure Choice (G : Graph) where
  f : G.V → G.V
  step : ∀ v, G.Next v (f v)

/-- `orbit c r d` is f^d r. -/
def orbit (c : Choice G) (r : G.V) : Nat → G.V
  | 0 => r
  | d + 1 => c.f (orbit c r d)

/-- No vertex repeats up to time `d`, that is, d < τ. -/
def Fresh (c : Choice G) (r : G.V) (d : Nat) : Prop :=
  ∀ i j, i ≤ d → j ≤ d → orbit c r i = orbit c r j → i = j

/-- A fresh orbit is a path. -/
theorem hasPath_orbit (c : Choice G) {r : G.V} (s : G.start r) {d} (h : Fresh c r d) :
    G.HasPath (orbit c r d) d := by
  refine hasPath_of_seq (orbit c r) d s (fun i hi => ?_) h
  rcases c.step (orbit c r i) with e | a
  · have := h (i + 1) i (by omega) (by omega) e
    omega
  · exact a

/-- Every path is a fresh orbit of some choice. -/
theorem exists_orbit {l} (p : G.IsPath l) :
    ∀ v t, l = v :: t → ∃ (c : Choice G) (r : G.V), G.start r ∧ Fresh c r t.length ∧
      orbit c r t.length = v ∧ ∀ i, i ≤ t.length → orbit c r i ∈ l := by
  classical
  induction p with
  | @start v s =>
    intro v' t e
    cases e
    refine ⟨⟨fun x => x, fun _ => Or.inl rfl⟩, v, s, fun i j hi hj _ => ?_, rfl, fun i hi => ?_⟩
    · simp at hi hj; omega
    · have : i = 0 := by simpa using hi
      subst this
      exact List.mem_singleton.mpr rfl
  | @step u w l p a new ih =>
    intro v' t e
    cases e
    obtain ⟨c, r, s, fresh, last, mem⟩ := ih u l rfl
    -- send u to w and leave every other choice alone
    let c' : Choice G := ⟨fun x => if x = u then w else c.f x, fun x => by
      by_cases h : x = u
      · simp only [h, ite_true]; exact Or.inr a
      · simp only [h, ite_false]; exact c.step x⟩
    have same : ∀ i, i ≤ l.length → orbit c' r i = orbit c r i := by
      intro i
      induction i with
      | zero => intro _; rfl
      | succ i ih =>
        intro hi
        have ne : orbit c r i ≠ u := by
          intro e
          have := fresh i l.length (by omega) (Nat.le_refl _) (e.trans last.symm)
          omega
        show c'.f (orbit c' r i) = c.f (orbit c r i)
        rw [ih (by omega)]
        exact if_neg ne
    have top : orbit c' r (l.length + 1) = w := by
      show c'.f (orbit c' r l.length) = w
      rw [same _ (Nat.le_refl _), last]
      exact if_pos rfl
    have old : ∀ i, i ≤ l.length → orbit c' r i ≠ w := by
      intro i hi e
      rw [same i hi] at e
      exact new (e ▸ mem i hi)
    have len : (u :: l).length = l.length + 1 := rfl
    refine ⟨c', r, s, ?_, ?_, ?_⟩
    · intro i j hi hj e
      rw [len] at hi hj
      by_cases hi' : i ≤ l.length <;> by_cases hj' : j ≤ l.length
      · rw [same i hi', same j hj'] at e
        exact fresh i j hi' hj' e
      · have : j = l.length + 1 := by omega
        rw [this, top] at e
        exact absurd e (old i hi')
      · have : i = l.length + 1 := by omega
        rw [this, top] at e
        exact absurd e.symm (old j hj')
      · omega
    · exact top
    · intro i hi
      rw [len] at hi
      by_cases hi' : i ≤ l.length
      · rw [same i hi']
        exact List.mem_cons_of_mem _ (mem i hi')
      · have : i = l.length + 1 := by omega
        rw [this, top]
        exact List.mem_cons_self ..

/-- The paths are the fresh orbits. -/
theorem hasPath_iff_orbit (v : G.V) (d : Nat) :
    G.HasPath v d ↔
      ∃ (c : Choice G) (r : G.V), G.start r ∧ Fresh c r d ∧ orbit c r d = v := by
  constructor
  · rintro ⟨l, p, rfl⟩
    obtain ⟨c, r, s, fresh, last, _⟩ := exists_orbit p v l rfl
    exact ⟨c, r, s, fresh, last⟩
  · rintro ⟨c, r, s, fresh, rfl⟩
    exact hasPath_orbit c s fresh

/-- **The arrows of U(G) are the steps of orbits up to their first repeat.** -/
theorem unfold_adj_iff (x y : G.unfold.V) :
    G.unfold.adj x y ↔ y.val.2 = x.val.2 + 1 ∧
      ∃ (c : Choice G) (r : G.V), G.start r ∧ Fresh c r x.val.2 ∧
        orbit c r x.val.2 = x.val.1 ∧ orbit c r (x.val.2 + 1) = y.val.1 := by
  classical
  constructor
  · rintro ⟨depth, path, next⟩
    obtain ⟨c, r, s, fresh, last⟩ := (hasPath_iff_orbit _ _).mp path
    -- redirect the end of the path to y
    let c' : Choice G := ⟨fun z => if z = x.val.1 then y.val.1 else c.f z, fun z => by
      by_cases h : z = x.val.1
      · simp only [h, ite_true]; exact next
      · simp only [h, ite_false]; exact c.step z⟩
    have same : ∀ i, i ≤ x.val.2 → orbit c' r i = orbit c r i := by
      intro i
      induction i with
      | zero => intro _; rfl
      | succ i ih =>
        intro hi
        have ne : orbit c r i ≠ x.val.1 := by
          intro e
          have := fresh i x.val.2 (by omega) (Nat.le_refl _) (e.trans last.symm)
          omega
        show c'.f (orbit c' r i) = c.f (orbit c r i)
        rw [ih (by omega)]
        exact if_neg ne
    refine ⟨depth, c', r, s, fun i j hi hj e => ?_, ?_, ?_⟩
    · rw [same i hi, same j hj] at e
      exact fresh i j hi hj e
    · rw [same _ (Nat.le_refl _), last]
    · show c'.f (orbit c' r x.val.2) = y.val.1
      rw [same _ (Nat.le_refl _), last]
      exact if_pos rfl
  · rintro ⟨depth, c, r, s, fresh, ex, ey⟩
    refine ⟨depth, ex ▸ hasPath_orbit c s fresh, ?_⟩
    rw [← ex, ← ey]
    exact c.step _

end Graph
end Unfolding
