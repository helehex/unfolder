/-!
Symmetries of the unfolding U(G, r). Lean core only, no Mathlib.

* `edge_lift`: an automorphism of (G, r) lifts to U(G, r).
* `localLift_adj`: the lift can be applied to one side of a wall of fixed
  nodes and nowhere else.
-/

namespace Unfolding

variable {V : Type}

/-- `Path adj r w d l`: `l` lists, newest first, a self-avoiding path of length
`d` from `r` to `w`. -/
inductive Path (adj : V → V → Prop) (r : V) : V → Nat → List V → Prop
  | root : Path adj r r 0 [r]
  | step {u w d l} : Path adj r u d l → adj u w → w ∉ l → Path adj r w (d + 1) (w :: l)

/-- The edge (u, d) → (w, d + 1) of U(G, r). -/
def Edge (adj : V → V → Prop) (r u : V) (d : Nat) (w : V) : Prop :=
  (∃ l, Path adj r u d l) ∧ (w = u ∨ adj u w)

theorem path_map {adj : V → V → Prop} {r : V} (σ : V → V)
    (inj : ∀ a b, σ a = σ b → a = b) (hom : ∀ a b, adj a b → adj (σ a) (σ b))
    (fix : σ r = r) {w d l} (p : Path adj r w d l) :
    Path adj r (σ w) d (l.map σ) := by
  induction p with
  | root =>
    simp only [List.map_cons, List.map_nil, fix]
    exact Path.root
  | step _ a new ih =>
    refine Path.step ih (hom _ _ a) ?_
    intro h
    obtain ⟨x, hx, e⟩ := List.mem_map.mp h
    exact new (inj _ _ e ▸ hx)

/-- (v, d) ↦ (σ v, d) sends edges of U(G, r) to edges. -/
theorem edge_lift {adj : V → V → Prop} {r : V} (σ : V → V)
    (inj : ∀ a b, σ a = σ b → a = b) (hom : ∀ a b, adj a b → adj (σ a) (σ b))
    (fix : σ r = r) {u d w} (e : Edge adj r u d w) :
    Edge adj r (σ u) d (σ w) := by
  obtain ⟨⟨l, p⟩, h⟩ := e
  refine ⟨⟨_, path_map σ inj hom fix p⟩, ?_⟩
  cases h with
  | inl h => exact Or.inl (congrArg σ h)
  | inr h => exact Or.inr (hom _ _ h)

/-- Apply `f` on `X` and the identity elsewhere. -/
def localLift {N : Type} (f : N → N) (X : N → Prop) [DecidablePred X] (x : N) : N :=
  if X x then f x else x

/-- If every edge leaving `X` ends at a fixed point of `f`, then applying `f`
on `X` alone preserves adjacency. -/
theorem localLift_adj {N : Type} {adj : N → N → Prop} (f : N → N)
    (hom : ∀ a b, adj a b → adj (f a) (f b))
    (X : N → Prop) [DecidablePred X]
    (wall : ∀ a b, adj a b → X a → ¬ X b → f b = b)
    (wall' : ∀ a b, adj a b → ¬ X a → X b → f a = a)
    {a b : N} (h : adj a b) : adj (localLift f X a) (localLift f X b) := by
  unfold localLift
  by_cases ha : X a <;> by_cases hb : X b <;> simp only [ha, hb, ite_true, ite_false]
  · exact hom a b h
  · simpa only [wall a b h ha hb] using hom a b h
  · simpa only [wall' a b h ha hb] using hom a b h
  · exact h

/-- It is undone by the local lift of the inverse, when `X` is closed under `f`. -/
theorem localLift_inverse {N : Type} (f g : N → N) (X : N → Prop) [DecidablePred X]
    (gf : ∀ x, g (f x) = x) (closed : ∀ x, X x → X (f x)) (x : N) :
    localLift g X (localLift f X x) = x := by
  unfold localLift
  by_cases h : X x
  · simp only [h, ite_true, closed x h, gf]
  · simp only [h, ite_false]

end Unfolding
