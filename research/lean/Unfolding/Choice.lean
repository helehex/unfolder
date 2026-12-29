import Unfolding.Basic

/-!
Every path and lasso is the orbit of the root under one choice function.

A *choice function* `f` sends each vertex `v` to a member of `N⁺[v]`. With one start
`r`, the edges of U(G) are exactly the steps `f^d r → f^(d+1) r` taken before the orbit
of `r` first repeats, over all `f`. Written up in `docs/walks/walks.md`.
-/

namespace Unfolding

namespace Graph

variable {G : Graph}

/-- `f` chooses, at every vertex, to stay or to follow an arrow. -/
def Choice (G : Graph) (f : G.V → G.V) : Prop := ∀ v, G.Next v (f v)

/-- `f^d r`. -/
def orbit {α : Type} (f : α → α) (r : α) : Nat → α
  | 0 => r
  | d + 1 => f (orbit f r d)

/-- The first `m + 1` points of the orbit are distinct. -/
def Fresh {α : Type} (f : α → α) (r : α) (m : Nat) : Prop :=
  ∀ i j, i ≤ m → j ≤ m → orbit f r i = orbit f r j → i = j

theorem orbit_congr {α : Type} {f g : α → α} {r : α} :
    ∀ n, (∀ i, i < n → g (orbit f r i) = f (orbit f r i)) → orbit g r n = orbit f r n
  | 0, _ => rfl
  | n + 1, h => by
      have ih := orbit_congr n (fun i hi => h i (by omega))
      show g (orbit g r n) = f (orbit f r n)
      rw [ih]
      exact h n (by omega)

open Classical in
/-- Every path of a graph with one start is an initial piece of an orbit. -/
theorem path_is_orbit {r : G.V} (hr : ∀ v, G.start v → v = r) {l : List G.V}
    (p : G.IsPath l) :
    ∀ u t, l = u :: t → ∃ f, G.Choice f ∧ Fresh f r t.length ∧ orbit f r t.length = u ∧
      ∀ i, i ≤ t.length → orbit f r i ∈ l := by
  induction p with
  | @start v s =>
    intro u t e
    cases e
    refine ⟨fun x => x, fun _ => Or.inl rfl, ?_, (hr _ s).symm, ?_⟩
    · intro i j hi hj _
      simp only [List.length_nil] at hi hj
      omega
    · intro i hi
      have : i = 0 := by simpa using hi
      subst this
      simp [orbit, hr _ s]
  | @step u w t _ a new ih =>
    intro x y e
    cases e
    obtain ⟨f, hf, fresh, last, mem⟩ := ih u t rfl
    let g : G.V → G.V := fun x => if x = u then w else f x
    have same : ∀ n, n ≤ t.length → orbit g r n = orbit f r n := by
      intro n hn
      refine orbit_congr n (fun i hi => ?_)
      have ne : orbit f r i ≠ u := by
        intro h
        have := fresh i t.length (by omega) (Nat.le_refl _) (h.trans last.symm)
        omega
      simp [g, ne]
    have top : orbit g r (t.length + 1) = w := by
      show g (orbit g r t.length) = w
      rw [same _ (Nat.le_refl _), last]
      simp [g]
    have below : ∀ n, n ≤ t.length → orbit g r n ≠ w := by
      intro n hn h
      rw [same n hn] at h
      exact new (h ▸ mem n hn)
    refine ⟨g, ?_, ?_, top, ?_⟩
    · intro v
      by_cases h : v = u
      · subst h
        show G.Next v (g v)
        have e : g v = w := by simp [g]
        rw [e]
        exact Or.inr a
      · simpa [g, h] using hf v
    · intro i j hi hj h
      simp only [List.length_cons] at hi hj
      by_cases ci : i ≤ t.length <;> by_cases cj : j ≤ t.length
      · exact fresh i j ci cj (by rwa [same i ci, same j cj] at h)
      · have : j = t.length + 1 := by omega
        subst this
        exact absurd (h.trans top) (below i ci)
      · have : i = t.length + 1 := by omega
        subst this
        exact absurd (h.symm.trans top) (below j cj)
      · omega
    · intro i hi
      simp only [List.length_cons] at hi
      by_cases ci : i ≤ t.length
      · rw [same i ci]
        exact List.mem_cons_of_mem _ (mem i ci)
      · have : i = t.length + 1 := by omega
        subst this
        rw [top]
        exact List.mem_cons_self

/-- `d ∈ D(u)` exactly when some choice function walks from `r` to `u` in `d` steps
without a repeat. -/
theorem hasPath_iff_orbit {r : G.V} (hs : G.start r) (hr : ∀ v, G.start v → v = r)
    (u : G.V) (d : Nat) :
    G.HasPath u d ↔ ∃ f, G.Choice f ∧ Fresh f r d ∧ orbit f r d = u := by
  constructor
  · rintro ⟨t, p, rfl⟩
    obtain ⟨f, hf, fresh, last, _⟩ := path_is_orbit hr p u t rfl
    exact ⟨f, hf, fresh, last⟩
  · rintro ⟨f, hf, fresh, rfl⟩
    refine hasPath_of_seq (orbit f r) d hs (fun i hi => ?_) fresh
    rcases hf (orbit f r i) with h | h
    · have := fresh (i + 1) i (by omega) (by omega) h
      omega
    · exact h

/-- **The edges of U(G) are the orbit steps.** `(u, d) → (w, d + 1)` exactly when some
choice function reaches `u` at time `d` without a repeat and goes on to `w`. -/
theorem unfold_adj_iff_orbit {r : G.V} (hs : G.start r) (hr : ∀ v, G.start v → v = r)
    (a b : G.unfold.V) :
    G.unfold.adj a b ↔ ∃ f, G.Choice f ∧ b.val.2 = a.val.2 + 1 ∧ Fresh f r a.val.2 ∧
      orbit f r a.val.2 = a.val.1 ∧ orbit f r b.val.2 = b.val.1 := by
  constructor
  · rintro ⟨e, hp, hn⟩
    obtain ⟨f, hf, fresh, last⟩ := (hasPath_iff_orbit hs hr _ _).mp hp
    -- Redirect the last vertex of the path; the path itself does not move.
    classical
    let g : G.V → G.V := fun x => if x = a.val.1 then b.val.1 else f x
    have same : ∀ n, n ≤ a.val.2 → orbit g r n = orbit f r n := by
      intro n hn'
      refine orbit_congr n (fun i hi => ?_)
      have ne : orbit f r i ≠ a.val.1 := by
        intro h
        have := fresh i a.val.2 (by omega) (Nat.le_refl _) (h.trans last.symm)
        omega
      simp [g, ne]
    refine ⟨g, ?_, e, ?_, (same _ (Nat.le_refl _)).trans last, ?_⟩
    · intro v
      by_cases h : v = a.val.1
      · subst h
        show G.Next a.val.1 (g a.val.1)
        have e' : g a.val.1 = b.val.1 := by simp [g]
        rw [e']
        exact hn
      · simpa [g, h] using hf v
    · intro i j hi hj h
      exact fresh i j hi hj (by rwa [same i hi, same j hj] at h)
    · rw [e]
      show g (orbit g r a.val.2) = b.val.1
      rw [same _ (Nat.le_refl _), last]
      simp [g]
  · rintro ⟨f, hf, e, fresh, ha, hb⟩
    refine ⟨e, (hasPath_iff_orbit hs hr _ _).mpr ⟨f, hf, fresh, ha⟩, ?_⟩
    rw [e] at hb
    show G.Next a.val.1 b.val.1
    rw [← ha, ← hb]
    exact hf _

end Graph

end Unfolding
