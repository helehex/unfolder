import Unfolding.Basic

/-!
What a past must hold (`docs/rule/causal.md`, "Minimal enablings").

An edge of U(G, r) from depth d to d + 1 walks an edge of G, or stays, and needs a path
of length d. Keeping only some edges of G, the first is kept by dropping the last depth
of each node (the shadows), the second is not.
-/

namespace Unfolding
namespace Graph

variable {G H : Graph}

/-- **Necessary**: an edge of U(G) stays, or walks an edge of G, from a vertex at the end
of a path of its depth. Applied to the edges kept, every past holds the shadows. -/
theorem unfold_needs {a b : G.unfold.V} (h : G.unfold.adj a b) :
    G.HasPath a.val.1 a.val.2 ∧ G.Next a.val.1 b.val.1 :=
  h.2

/-- A path of length 1 is one edge from a start. -/
theorem hasPath_one {v : G.V} (h : G.HasPath v 1) : ∃ s, G.start s ∧ G.adj s v := by
  obtain ⟨l, p, len⟩ := h
  cases p with
  | start => simp at len
  | @step u _ l p a _ =>
    cases p with
    | start s => exact ⟨u, s, a⟩
    | step => simp at len

/-- **Sufficient where lengths are unique** (as in a tree): if every path of G to u has one
length, and the part H that was kept still reaches u, it has the path that G had. -/
theorem hasPath_of_unique (φ : Hom H G) {u : H.V}
    (one : ∀ m n, G.HasPath (φ.f u) m → G.HasPath (φ.f u) n → m = n)
    (reach : ∃ m, H.HasPath u m) {d} (p : G.HasPath (φ.f u) d) : H.HasPath u d := by
  obtain ⟨m, q⟩ := reach
  exact one m d (φ.hasPath q) p ▸ q

/-! ### Not sufficient: the square

r = 0, a = 1, b = 2, c = 3, walked from r. The shadows are r — a — b — c. -/

/-- An undirected graph on 0, 1, 2, 3 with start 0. -/
def onFour (edges : List (Fin 4 × Fin 4)) : Graph where
  V := Fin 4
  adj u v := (u, v) ∈ edges ∨ (v, u) ∈ edges
  start v := v = 0

/-- The square. -/
def square : Graph := onFour [(0, 1), (1, 2), (2, 3), (3, 0)]

/-- Its three sides r — a — b — c. -/
def threeSides : Graph := onFour [(0, 1), (1, 2), (2, 3)]

/-- In U(square), (c, 1) — (b, 2) is an edge. -/
theorem square_edge : HasPath square (3 : Fin 4) 1 ∧ square.Next (3 : Fin 4) (2 : Fin 4) := by
  refine ⟨⟨[(0 : Fin 4)], .step (.start rfl) ?_ ?_, rfl⟩, Or.inr ?_⟩
  · exact Or.inr (by simp)
  · show (3 : Fin 4) ∉ [(0 : Fin 4)]
    decide
  · exact Or.inr (by simp)

/-- On the three sides it is not: c is three steps from r, never one. -/
theorem threeSides_no_path : ¬ HasPath threeSides (3 : Fin 4) 1 := by
  intro h
  obtain ⟨s, hs, a⟩ := hasPath_one h
  have s0 : s = (0 : Fin 4) := hs
  subst s0
  simp [threeSides, onFour] at a

end Graph
end Unfolding
