import Unfolding.Balls
import Unfolding.Flat

/-!
**Stuttering a history only adds** (`docs/hardness/compute.md`).

Insert one more origin step (`false`) anywhere in a word of origin and stay leaf
steps from one vertex: the graph of the old word embeds in the graph of the new
one, root to root (`stutter`). So the same holds for balls about the root
(`stutter_ball`).
-/

namespace Unfolding
namespace Graph

def Hom.step {G H : Graph} (φ : Hom G H) (a : Bool) : Hom (G.step a) (H.step a) :=
  ⟨φ.unfold.f, φ.unfold.inj, φ.unfold.forget.adj, fun _ h => ⟨φ.start _ h.1, h.2⟩⟩

def Hom.run {G H : Graph} (φ : Hom G H) : (w : List Bool) → Hom (Graph.run w G) (Graph.run w H)
  | [] => φ
  | a :: w => Hom.run (φ.step a) w

/-- What every graph of a history has, and what the copy needs. -/
structure Seedlike (X : Graph) : Prop where
  rootlike : Rootlike X
  symm : Symm X
  two : TwoColoured X
  reach : ∀ v, ∃ d, X.HasPath v d

theorem Seedlike.point : Seedlike Graph.point where
  rootlike := ⟨⟨(), trivial⟩, fun _ _ _ _ => rfl, fun _ h => h⟩
  symm _ _ h := h.elim
  two := ⟨fun _ => 0, fun _ _ h => h.elim⟩
  reach _ := ⟨0, .zero (G := Graph.point) trivial⟩

theorem isPath_to_root {X : Graph} (h : Rootlike X) {r : X.V} (s : X.start r) {l : List X.V}
    (p : X.IsPath l) : @IsPath (X.at_ r) l := by
  induction p with
  | start sv => exact .start (G := X.at_ r) (h.unique _ _ sv s)
  | step _ a new ih => exact .step (G := X.at_ r) ih a new

theorem isPath_of_root {X : Graph} {r : X.V} (s : X.start r) {l : List (X.at_ r).V}
    (p : (X.at_ r).IsPath l) : @IsPath X l := by
  induction p with
  | @start w sv =>
    change w = r at sv
    exact .start (sv ▸ s)
  | step _ a new ih => exact .step ih a new

/-- The paths of a rooted graph are the paths from its root. -/
theorem hasPath_at_root {X : Graph} (h : Rootlike X) {r : X.V} (s : X.start r) (v : X.V) (d : Nat) :
    X.HasPath v d ↔ (X.at_ r).HasPath v d :=
  ⟨fun ⟨l, p, len⟩ => ⟨l, isPath_to_root h s p, len⟩,
    fun ⟨l, p, len⟩ => ⟨l, isPath_of_root s p, len⟩⟩

/-- The node (u, m) is reached from the origin along the path itself. -/
theorem walk_to_path_end {X : Graph} (h : Rootlike X) {r : X.V} (s : X.start r) (a : Bool)
    (o : (X.step a).V) (ho : o.val = (r, 0)) {l} (p : X.IsPath l) :
    ∀ u t, l = u :: t → ∀ n : (X.step a).V, n.val = (u, t.length) → Walk (X.step a) o n := by
  induction p with
  | @start v sv =>
    intro u t e n hn
    cases e
    have : n = o := Subtype.ext (by rw [hn, ho, h.unique _ _ sv s]; rfl)
    exact this ▸ .nil
  | @step u w l p adj new ih =>
    intro v t e n hn
    cases e
    have path : X.HasPath u l.length := ⟨l, p, rfl⟩
    refine .cons (ih u l rfl ⟨(u, l.length), path.node⟩ rfl) (Or.inl ?_)
    refine ⟨by rw [hn]; rfl, path, ?_⟩
    rw [hn]
    exact Or.inr adj

theorem Seedlike.step {X : Graph} (h : Seedlike X) (a : Bool) : Seedlike (X.step a) where
  rootlike := h.rootlike.step a
  symm _ _ e := Or.symm e
  two := ⟨fun n => n.val.2, fun p q e => by
    show (p.val.2 + q.val.2) % 2 = 1
    rcases e with ⟨e, _⟩ | ⟨e, _⟩ <;> omega⟩
  reach n := by
    obtain ⟨r, s⟩ := h.rootlike.root
    let o : (X.step a).V := ⟨(r, 0), Or.inl ⟨rfl, s⟩⟩
    have from_origin : Walk (X.step a) o n := by
      rcases n.property with ⟨z, sv⟩ | ⟨u, m, e, path, next⟩
      · have : n = o := Subtype.ext (Prod.ext (h.rootlike.unique _ _ sv s) z)
        exact this ▸ .nil
      · obtain ⟨l, p, len⟩ := path
        have path : X.HasPath u m := ⟨l, p, len⟩
        refine .cons (walk_to_path_end h.rootlike s a o rfl p u l rfl ⟨(u, m), path.node⟩
          (by simp [len])) (Or.inl ?_)
        exact ⟨e, path, next⟩
    obtain ⟨t, st⟩ := (h.rootlike.step a).root
    have from_root : Walk (X.step a) t o := by
      have z : t.val.1 = r := h.rootlike.unique _ _ st.1 s
      cases a
      · have : t = o := Subtype.ext (Prod.ext z st.2)
        exact this ▸ .nil
      · have one : t.val.2 = 1 := st.2
        refine .cons .nil (Or.inr ?_)
        refine ⟨by rw [one], .zero (G := X) s, ?_⟩
        exact Or.inl z
    obtain ⟨d, path⟩ := (from_root.trans from_origin).hasPath
    exact ⟨d, (hasPath_at_root (h.rootlike.step a) st _ _).2 path⟩

theorem Seedlike.run {X : Graph} (h : Seedlike X) : (w : List Bool) → Seedlike (Graph.run w X)
  | [] => h
  | a :: w => Seedlike.run (h.step a) w

theorem least' {P : Nat → Prop} : ∀ n, P n → ∃ m, P m ∧ ∀ k, P k → m ≤ k := by
  intro n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro pn
    by_cases h : ∃ k, k < n ∧ P k
    · obtain ⟨k, lt, pk⟩ := h
      exact ih k lt pk
    · refine ⟨n, pn, fun k pk => Nat.le_of_not_lt fun lt => h ⟨k, lt, pk⟩⟩

/-- **The copy.** v ↦ (v, dist v) embeds X in the next graph, root to origin. -/
theorem Seedlike.copy {X : Graph} (h : Seedlike X) : Nonempty (Hom X (X.step false)) := by
  obtain ⟨r, s⟩ := h.rootlike.root
  have far : ∀ v, ∃ d, (X.at_ r).HasPath v d ∧ ∀ k, (X.at_ r).HasPath v k → d ≤ k := by
    intro v
    obtain ⟨d, p⟩ := h.reach v
    exact least' d ((hasPath_at_root h.rootlike s _ _).1 p)
  let e : X.V → Nat := fun v => Classical.choose (far v)
  have he : IsDist X r e := fun v => Classical.choose_spec (far v)
  obtain ⟨c, col⟩ := h.two
  have path : ∀ v, X.HasPath v (e v) := fun v => (hasPath_at_root h.rootlike s _ _).2 (he v).1
  refine ⟨⟨fun v => ⟨(v, e v), (path v).node⟩, fun _ _ q => (Prod.mk.inj (congrArg Subtype.val q)).1,
    fun u v adj => ?_, fun v sv => ⟨sv, ?_⟩⟩⟩
  · rcases dist_adj h.symm col he adj with d | d
    · exact Or.inl ⟨d, path u, Or.inr adj⟩
    · exact Or.inr ⟨d, path v, Or.inr (h.symm _ _ adj)⟩
  · have := (he v).2 0 (.zero (G := X.at_ r) (h.rootlike.unique _ _ sv s))
    show e v = 0
    omega

/-- **Stuttering only adds.** One more origin step anywhere in the history. -/
theorem stutter (u w : List Bool) :
    Nonempty (Hom (Graph.run (u ++ w) point) (Graph.run (u ++ false :: w) point)) := by
  obtain ⟨φ⟩ := (Seedlike.point.run u).copy
  rw [run_append, run_append]
  exact ⟨φ.run w⟩

theorem stutter_ball (u w : List Bool) (R : Nat) :
    Nonempty (Hom ((Graph.run (u ++ w) point).ball R) ((Graph.run (u ++ false :: w) point).ball R)) :=
  (stutter u w).elim fun φ => ⟨φ.ball R⟩

end Graph
end Unfolding
#print axioms Unfolding.Graph.stutter_ball
