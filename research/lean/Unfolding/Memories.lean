import Unfolding.Criterion

/-!
The repeated edge rule, in either reading (`docs/other-rules/repeat-rules.md`).

Both admit every self-avoiding path, so Theorem E covers their histories. For
directed edges a trail can absorb any unused loop or two-way edge at a vertex
it visits, which is how every length up to the maximum is reached.
-/

namespace Unfolding
namespace Graph

/-- The directed edges a walk used, as (later, earlier), newest first. -/
def arcs {α : Type} : List α → List (α × α)
  | a :: b :: t => (a, b) :: arcs (b :: t)
  | _ => []

theorem mem_of_mem_arcs {α : Type} {x : α × α} :
    ∀ {l : List α}, x ∈ arcs l → x.1 ∈ l ∧ x.2 ∈ l
  | [], h => by simp [arcs] at h
  | [_], h => by simp [arcs] at h
  | a :: b :: t, h => by
    rcases List.mem_cons.mp h with rfl | h
    · simp
    · have := mem_of_mem_arcs (l := b :: t) h
      exact ⟨.tail _ this.1, .tail _ this.2⟩

theorem arcs_split {α : Type} (v : α) (post : List α) :
    ∀ pre : List α, arcs (pre ++ v :: post) = arcs (pre ++ [v]) ++ arcs (v :: post)
  | [] => by simp [arcs]
  | [a] => by simp [arcs]
  | a :: b :: t => by
    simpa [arcs] using arcs_split v post (b :: t)

/-- Repeated directed edge (a stay is a loop, and counts). -/
def arcTrails : Memory where
  allows _ l := (arcs l).Nodup
  paths G l p := by
    have h := p.nodup
    clear p
    induction l with
    | nil => simp [arcs]
    | cons a l ih =>
      cases l with
      | nil => simp [arcs]
      | cons b t =>
        have h' := List.nodup_cons.mp h
        exact List.nodup_cons.mpr
          ⟨fun m => h'.1 (mem_of_mem_arcs m).1, ih h'.2⟩
  earlier _ _ _ _ h := (List.nodup_cons.mp h).2

/-- Repeated edge, in either direction. -/
def edgeTrails : Memory where
  allows _ l := (arcs l).Pairwise fun a b => a ≠ b ∧ a ≠ (b.2, b.1)
  paths G l p := by
    have h := p.nodup
    clear p
    induction l with
    | nil => simp [arcs]
    | cons a l ih =>
      cases l with
      | nil => simp [arcs]
      | cons b t =>
        have h' := List.nodup_cons.mp h
        refine List.pairwise_cons.mpr ⟨fun x m => ?_, ih h'.2⟩
        have := mem_of_mem_arcs m
        constructor
        · intro e
          have ax : a = x.1 := congrArg Prod.fst e
          exact h'.1 (ax ▸ this.1)
        · intro e
          have ax : a = x.2 := congrArg Prod.fst e
          exact h'.1 (ax ▸ this.2)
  earlier _ _ _ _ h := (List.pairwise_cons.mp h).2

theorem IsWalk.splice {G : Graph} {v : G.V} {post ins : List G.V}
    (w : G.IsWalk (v :: post) → G.IsWalk (v :: (ins ++ v :: post))) :
    ∀ pre : List G.V, G.IsWalk (pre ++ v :: post) → G.IsWalk (pre ++ v :: (ins ++ v :: post))
  | [], h => w h
  | [a], .step h n => .step (w h) n
  | a :: b :: t, .step h n => .step (IsWalk.splice w (b :: t) h) n

/-- A trail takes in an unused loop at a vertex it visits: one step longer. -/
theorem trail_add_loop {G : Graph} {v : G.V} {pre post : List G.V}
    (walk : G.IsWalk (pre ++ v :: post)) (trail : (arcs (pre ++ v :: post)).Nodup)
    (free : (v, v) ∉ arcs (pre ++ v :: post)) :
    G.IsWalk (pre ++ v :: v :: post) ∧ (arcs (pre ++ v :: v :: post)).Nodup := by
  refine ⟨IsWalk.splice (ins := []) (fun h => .step h (Or.inl rfl)) pre walk, ?_⟩
  have e : arcs (pre ++ v :: v :: post)
      = arcs (pre ++ [v]) ++ (v, v) :: arcs (v :: post) := by
    rw [arcs_split v (v :: post) pre]; rfl
  rw [e, List.perm_middle.nodup_iff, List.nodup_cons, ← arcs_split]
  exact ⟨free, trail⟩

/-- A trail takes in an unused two-way edge at a vertex it visits: two steps
longer. -/
theorem trail_add_edge {G : Graph} {v w : G.V} {pre post : List G.V}
    (there : G.adj v w) (back : G.adj w v) (ne : v ≠ w)
    (walk : G.IsWalk (pre ++ v :: post)) (trail : (arcs (pre ++ v :: post)).Nodup)
    (out : (w, v) ∉ arcs (pre ++ v :: post)) (home : (v, w) ∉ arcs (pre ++ v :: post)) :
    G.IsWalk (pre ++ v :: w :: v :: post) ∧ (arcs (pre ++ v :: w :: v :: post)).Nodup := by
  refine ⟨IsWalk.splice (ins := [w]) (fun h => .step (.step h (Or.inr there)) (Or.inr back))
    pre walk, ?_⟩
  have e : arcs (pre ++ v :: w :: v :: post)
      = arcs (pre ++ [v]) ++ (v, w) :: (w, v) :: arcs (v :: post) := by
    rw [arcs_split v (w :: v :: post) pre]; rfl
  have two : (v, w) ≠ (w, v) := fun h => ne (Prod.mk.inj h).1
  rw [arcs_split] at trail out home
  rw [e, List.perm_middle.nodup_iff, List.nodup_cons, List.perm_middle.nodup_iff,
    List.nodup_cons]
  refine ⟨?_, out, trail⟩
  intro m
  rcases List.mem_append.mp m with m | m
  · exact home (List.mem_append_left _ m)
  · rcases List.mem_cons.mp m with m | m
    · exact two m
    · exact home (List.mem_append_right _ m)

end Graph
end Unfolding
