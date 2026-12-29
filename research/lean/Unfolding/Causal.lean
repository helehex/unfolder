import Unfolding.Rooted

/-!
Causal time and birth order (`docs/rule/causal.md`), for every rooted history.

`Traced G` carries what a history knows about its graph besides the edges: each
node's depth, its causal time, and the birth arrows with their height.
-/

namespace Unfolding
namespace Graph

/-- A graph of a history with its depth, causal time, birth arrows and birth height. -/
structure Traced (G : Graph) where
  dep : G.V → Nat
  time : G.V → Nat
  birth : G.V → G.V → Prop
  height : G.V → Nat
  symm : Symm G
  level : ∀ u v, G.adj u v → dep v = dep u + 1 ∨ dep u = dep v + 1
  oriented : ∀ u v, G.adj u v → birth u v ∨ birth v u
  born : ∀ u v, birth u v → G.adj u v ∧ height v = height u + 1
  /-- `time - dep` is the same for every node of one graph. -/
  clock : ∀ u v, time u + dep v = time v + dep u
  /-- `height + dep` has the same parity on every node of one graph. -/
  parity : ∀ u v, (height u + dep v) % 2 = (height v + dep u) % 2

variable {G : Graph}

/-- A path from `r` of length `m` ends at depth at most `dep r + m`, and has the
parity of the difference in depth. -/
theorem Traced.path (T : Traced G) (r : G.V) {u : G.V} {m : Nat}
    (p : (G.at_ r).HasPath u m) :
    T.dep u ≤ T.dep r + m ∧ (m + T.dep r + T.dep u) % 2 = 0 := by
  obtain ⟨l, p, rfl⟩ := p
  suffices h : ∀ l, (G.at_ r).IsPath l → ∀ u t, l = u :: t →
      T.dep u ≤ T.dep r + t.length ∧ (t.length + T.dep r + T.dep u) % 2 = 0 from
    h _ p u l rfl
  intro l p
  induction p with
  | start s =>
    intro u t e
    cases e
    cases s
    simp only [List.length_nil]
    omega
  | @step u w l _ a _ ih =>
    intro x t e
    cases e
    have h := ih u l rfl
    have := T.level u w a
    simp only [List.length_cons]
    omega

/-- **The causal inequality**: the vertex `v` under a new node `(v, d)` has
depth at most `dep r + d`. -/
theorem Traced.under (T : Traced G) (r : G.V) (x : (G.grow r).V) :
    T.dep x.val.1 ≤ T.dep r + x.val.2 := by
  have h := x.property
  rcases h with ⟨_, s⟩ | ⟨u, m, e, p, n⟩
  · have : x.val.1 = r := s
    rw [this]; omega
  · have h := (T.path r p).1
    rcases n with n | n
    · rw [n]; omega
    · have := T.level _ _ n
      omega

/-- One step of a history, with everything it carries. -/
def Traced.step (T : Traced G) (r : G.V) : Traced (G.grow r) where
  dep x := x.val.2
  time x := T.time r + 1 + x.val.2
  birth a b := (G.grow r).adj a b ∧
    (T.birth a.val.1 b.val.1 ∨ (a.val.1 = b.val.1 ∧ b.val.2 = a.val.2 + 1))
  height x := T.height x.val.1 + (x.val.2 + T.dep r + T.dep x.val.1) % 2
  symm _ _ h := Or.symm h
  level _ _ h := by
    rcases h with ⟨e, _⟩ | ⟨e, _⟩
    · exact Or.inl e
    · exact Or.inr e
  oriented a b h := by
    have h' : (G.grow r).adj b a := Or.symm h
    have key : ∀ a b : (G.grow r).V, ((G.at_ r).unfold).adj a b →
        (T.birth a.val.1 b.val.1 ∨ (a.val.1 = b.val.1 ∧ b.val.2 = a.val.2 + 1)) ∨
          T.birth b.val.1 a.val.1 := by
      intro a b ⟨e, _, n⟩
      rcases n with n | n
      · exact Or.inl (Or.inr ⟨n.symm, e⟩)
      · rcases T.oriented _ _ n with o | o
        · exact Or.inl (Or.inl o)
        · exact Or.inr o
    rcases h with f | f
    · rcases key a b f with k | k
      · exact Or.inl ⟨Or.inl f, k⟩
      · exact Or.inr ⟨h', Or.inl k⟩
    · rcases key b a f with k | k
      · exact Or.inr ⟨h', k⟩
      · exact Or.inl ⟨Or.inr f, Or.inl k⟩
  born a b := by
    intro ⟨h, o⟩
    refine ⟨h, ?_⟩
    rcases h with ⟨e, p, n⟩ | ⟨e, p, n⟩
    · -- walked from a to b
      have pa := (T.path r p).2
      rcases n with n | n
      · rcases o with o | ⟨_, _⟩
        · have := (T.born _ _ o).1
          rw [show b.val.1 = a.val.1 from n] at this
          have := T.level _ _ this; omega
        · rw [show b.val.1 = a.val.1 from n]
          omega
      · have l := T.level _ _ n
        rcases o with o | ⟨same, _⟩
        · have := (T.born _ _ o).2
          omega
        · rw [show a.val.1 = b.val.1 from same] at l; omega
    · -- walked from b to a
      have pb := (T.path r p).2
      rcases n with n | n
      · rcases o with o | ⟨_, e'⟩
        · have := (T.born _ _ o).1
          rw [show a.val.1 = b.val.1 from n] at this
          have := T.level _ _ this; omega
        · omega
      · have l := T.level _ _ n
        rcases o with o | ⟨same, e'⟩
        · have := (T.born _ _ o).2
          omega
        · omega
  clock _ _ := by omega
  parity x y := by
    have := T.parity x.val.1 y.val.1
    omega

/-- G1. -/
def Traced.point : Traced Graph.point where
  dep _ := 0
  time _ := 0
  birth _ _ := False
  height _ := 0
  symm _ _ h := h.elim
  level _ _ h := h.elim
  oriented _ _ h := h.elim
  born _ _ h := h.elim
  clock _ _ := rfl
  parity _ _ := rfl

/-- **Every rooted history is traced.** -/
theorem Rooted.traced {k G} : Rooted k G → Nonempty (Traced G)
  | .point => ⟨.point⟩
  | .step h r => h.traced.elim fun T => ⟨T.step r⟩

/-- **A node comes strictly after the vertex under it.** With `dep`, `time` and
the root fixed by the history, the gaps in time along a node's ancestors are all
at least 1 and name the node. -/
theorem Traced.later (T : Traced G) (r : G.V) (x : (G.grow r).V) :
    T.time x.val.1 < (T.step r).time x := by
  have := T.under r x
  have := T.clock x.val.1 r
  show T.time x.val.1 < T.time r + 1 + x.val.2
  omega

/-- **Birth arrows are graded**: every edge of a graph of a history joins birth
heights that differ by one, and depths that differ by one. -/
theorem Traced.diagonal (T : Traced G) {u v : G.V} (a : G.adj u v) :
    (T.dep v = T.dep u + 1 ∨ T.dep u = T.dep v + 1) ∧
      (T.height v = T.height u + 1 ∨ T.height u = T.height v + 1) := by
  refine ⟨T.level _ _ a, ?_⟩
  rcases T.oriented _ _ a with o | o
  · exact Or.inl (T.born _ _ o).2
  · exact Or.inr (T.born _ _ o).2

end Graph
end Unfolding
