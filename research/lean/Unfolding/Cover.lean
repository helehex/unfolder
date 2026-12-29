import Unfolding.NoStay

/-!
Independent sets bound paths, and lift from G to U(G, r) (`docs/paths/window.md`,
"What bounds the core").
-/

namespace Unfolding

/-- Each element is related to the next. -/
def Steps {α : Type} (R : α → α → Prop) : List α → Prop
  | x :: y :: t => R x y ∧ Steps R (y :: t)
  | _ => True

/-- If every element after one with `p` has `q`, a list has at most one more `p` than `q`. -/
theorem countP_follow {α : Type} {R : α → α → Prop} (p q : α → Bool)
    (h : ∀ x y, R x y → p x = true → q y = true) :
    ∀ l : List α, Steps R l → l.countP p ≤ l.tail.countP q + 1
  | [], _ => by simp
  | [x], _ => by
    have := List.countP_le_length (p := p) (l := [x])
    simpa using this
  | x :: y :: t, c => by
    have ih := countP_follow p q h (y :: t) c.2
    have hx := h x y c.1
    simp only [List.tail_cons] at ih ⊢
    rw [List.countP_cons (a := x), List.countP_cons (a := y) (p := q)]
    cases e : p x
    · simp; omega
    · simp [hx e]; omega

namespace Graph

/-- A path, newest vertex first, is a chain of the reversed arrows. -/
theorem isPath_chain {G : Graph} (s : Symm G) {l} (p : G.IsPath l) : Steps G.adj l := by
  induction p with
  | start => trivial
  | step _ a _ ih => exact ⟨s _ _ a, ih⟩

/-- **Independent set bound.** If `N` holds every neighbour of `I`, a path has at most
(nodes outside `I`) + (nodes of `N`) + 1 nodes. It is useful when `I` is independent, so
that `N` can lie outside `I`. -/
theorem IsPath.length_le_independent {G : Graph} (s : Symm G) (I N : G.V → Bool)
    (nbr : ∀ x y, G.adj x y → I x = true → N y = true)
    {l} (p : G.IsPath l) : l.length ≤ l.countP (fun x => !I x) + l.countP N + 1 := by
  have h1 := countP_follow I N nbr l (isPath_chain s p)
  have h2 : l.tail.countP N ≤ l.countP N := (List.tail_sublist l).countP_le
  have h3 := List.length_eq_countP_add_countP I (l := l)
  have h4 : l.countP (fun x => !I x) = l.countP (fun a => decide ¬I a = true) :=
    List.countP_congr fun x _ => by simp
  omega

/-- On a two-coloured graph, the nodes of U(G, r) over an independent set that a path
reaches are independent. -/
theorem lift_independent {G : Graph} (two : TwoColoured G) (r : G.V) (S : G.V → Prop)
    (indep : ∀ u v, G.adj u v → S u → ¬ S v) (a b : (G.grow r).V)
    (sa : S a.val.1) (pa : (G.at_ r).HasPath a.val.1 a.val.2)
    (sb : S b.val.1) (pb : (G.at_ r).HasPath b.val.1 b.val.2) :
    ¬ (G.grow r).adj a b := by
  obtain ⟨c, col⟩ := two
  have key : ∀ x y : (G.grow r).V, S x.val.1 → S y.val.1 →
      (G.at_ r).HasPath x.val.1 x.val.2 → (G.at_ r).HasPath y.val.1 y.val.2 →
      (G.at_ r).unfold.adj x y → False := by
    intro x y sx sy px py h
    obtain ⟨d, _, n⟩ := h
    rcases n with n | n
    · have h1 := path_parity col px
      have h2 := path_parity col py
      rw [n] at h2
      omega
    · exact indep _ _ n sx sy
  intro h
  rcases h with h | h
  · exact key a b sa sb pa pb h
  · exact key b a sb sa pb pa h

/-- On a two-coloured graph every path of length d to v gives the leaf (v, d + 1) of
U(G, r), joined only to (v, d). -/
theorem stay_leaf {G : Graph} (s : Symm G) (two : TwoColoured G) (r : G.V) {v d}
    (p : (G.at_ r).HasPath v d) (a : (G.grow r).V) (e : a.val = (v, d + 1))
    (b : (G.grow r).V) (h : (G.grow r).adj a b) : b.val = (v, d) := by
  have no : ¬ (G.at_ r).NodeS a.val.1 a.val.2 := by
    rw [e]
    obtain ⟨c, col⟩ := two
    rintro (⟨h, _⟩ | ⟨u, m, e, q, n⟩)
    · exact Nat.succ_ne_zero _ h
    · have hm : m = d := (Nat.succ.inj e).symm
      subst hm
      have h1 := path_parity col p
      have h2 := path_parity col q
      have h3 := col u v n
      omega
  have ⟨_, leaf⟩ := stay_node_is_leaf s two r a no
  have ⟨h1, h2⟩ := leaf b h
  rw [e] at h1 h2
  exact Prod.ext h1 (Nat.succ.inj h2)

end Graph
end Unfolding

#print axioms Unfolding.Graph.IsPath.length_le_independent
#print axioms Unfolding.Graph.lift_independent
#print axioms Unfolding.Graph.stay_leaf
