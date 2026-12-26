import Unfolding.Gap
import Unfolding.Start

/-!
**Gap-free from the origin.** Open. This file reduces it, for every history over the
letters 0 and 1, to one statement about a single unfolding step (`Missing`), and shows
why that statement needs its hypothesis (`bowtie_unfolds_to_a_gap`).
-/

namespace Unfolding
namespace Gap

open Graph

/-- From `r`, the path lengths to every vertex have no holes of the right parity. -/
def GapFreeFrom (G : Graph) (r : G.V) : Prop :=
  ∀ (v : G.V) (d k e : Nat), (G.at_ r).HasPath v d → (G.at_ r).HasPath v e →
    d ≤ k → k ≤ e → k % 2 = d % 2 → (G.at_ r).HasPath v k

/-- `o` does not split `G`: any two of its neighbours that are not leaves are joined
by a walk that avoids `o`. -/
def Unsplit (G : Graph) (o : G.V) : Prop :=
  ∀ x y, G.adj o x → G.adj o y → (∃ z, z ≠ o ∧ G.adj x z) → (∃ z, z ≠ o ∧ G.adj y z) →
    WalkIn G (· ≠ o) x y

/-- `x`, read as a vertex of `G` with the single root `o`. -/
abbrev vtx {G : Graph} (o x : G.V) : (G.at_ o).V := x

/-! ### Short paths from a single root -/

variable {G : Graph} {r : G.V}

theorem path_root {l : List (G.at_ r).V} (p : (G.at_ r).IsPath l) : vtx r r ∈ l := by
  induction p with
  | start s => exact List.mem_singleton.mpr (Eq.symm s)
  | step _ _ _ ih => exact List.mem_cons_of_mem _ ih

theorem path_at_root {t : List G.V} (p : Graph.IsPath (G := G.at_ r) (r :: t)) : t = [] := by
  cases p with
  | start => rfl
  | step p _ new => exact absurd (path_root p) new

theorem length_zero {v : G.V} (h : (G.at_ r).HasPath v 0) : v = r := by
  obtain ⟨l, p, len⟩ := h
  cases List.eq_nil_of_length_eq_zero len
  cases p with
  | start s => exact s

theorem length_at_root {d} (h : (G.at_ r).HasPath r d) : d = 0 := by
  obtain ⟨l, p, len⟩ := h
  rw [← len, path_at_root p]
  rfl

/-! ### The origin of an unfolding is never split -/

/-- The node (r, 0). -/
def origin (r : G.V) : (G.grow r).V := ⟨(r, 0), Or.inl ⟨rfl, rfl⟩⟩

/-- The stay leaf (r, 1) on the origin. -/
def stayLeaf (r : G.V) : (G.grow r).V :=
  ⟨(r, 1), Or.inr ⟨r, 0, rfl, HasPath.zero (G := G.at_ r) rfl, Or.inl rfl⟩⟩

theorem leaf_only (r : G.V) : ∀ z : (G.grow r).V, (G.grow r).adj (stayLeaf r) z → z = origin r := by
  intro ⟨⟨v, d⟩, node⟩ h
  rcases h with ⟨_, p, _⟩ | ⟨e, p, _⟩
  · exact absurd (length_at_root p : (1 : Nat) = 0) (by omega)
  · have e' : (1 : Nat) = d + 1 := e
    have d0 : d = 0 := by omega
    subst d0
    exact Subtype.ext (Prod.ext (length_zero p) rfl)

theorem origin_leaf (r : G.V) : (G.grow r).adj (origin r) (stayLeaf r) :=
  Or.inl ⟨rfl, HasPath.zero (G := G.at_ r) rfl, Or.inl rfl⟩

/-- Every neighbour of the origin other than the stay leaf is joined to (r, 2). -/
theorem origin_unsplit (s : Symm G) (r : G.V) : Unsplit (G.grow r) (origin r) := by
  intro x y hx hy zx zy
  -- what a neighbour of the origin that is not a leaf looks like
  have shape : ∀ x : (G.grow r).V, (G.grow r).adj (origin r) x →
      (∃ z, z ≠ origin r ∧ (G.grow r).adj x z) →
      x.val.2 = 1 ∧ G.adj r x.val.1 ∧ x.val.1 ≠ r := by
    intro x h ⟨z, ne, hz⟩
    rcases h with ⟨e, _, n⟩ | ⟨e, _, _⟩
    · have d1 : x.val.2 = 1 := e
      have far : x.val.1 ≠ r := by
        intro ar
        have : x = stayLeaf r := Subtype.ext (Prod.ext ar d1)
        exact ne (leaf_only r z (this ▸ hz))
      exact ⟨d1, n.resolve_left far, far⟩
    · exact absurd (e : (0 : Nat) = x.val.2 + 1) (Nat.succ_ne_zero _).symm
  obtain ⟨x1, ax, fx⟩ := shape x hx zx
  obtain ⟨y1, ay, fy⟩ := shape y hy zy
  have one : ∀ a, G.adj r a → a ≠ r → (G.at_ r).HasPath a 1 := by
    intro a h ne
    exact ⟨[r], .step (G := G.at_ r) (.start rfl) h (fun m => ne (List.mem_singleton.mp m)), rfl⟩
  have node : (G.at_ r).Node r 2 := Or.inr ⟨x.val.1, 1, rfl, one _ ax fx, Or.inr (s _ _ ax)⟩
  let top : (G.grow r).V := ⟨(r, 2), node⟩
  have up : ∀ w : (G.grow r).V, w.val.2 = 1 → G.adj r w.val.1 → w.val.1 ≠ r →
      (G.grow r).adj w top := by
    intro w w1 a f
    refine Or.inl ⟨by show (2 : Nat) = w.val.2 + 1; omega, ?_, Or.inr (s _ _ a)⟩
    rw [w1]
    exact one _ a f
  have off : ∀ w : (G.grow r).V, w.val.2 ≠ 0 → w ≠ origin r := by
    intro w h e
    exact h (congrArg (fun v => v.val.2) e)
  have down : (G.grow r).adj top y := Or.symm (up y y1 ay fy)
  exact (WalkIn.one (up x x1 ax fx) (off top (Nat.succ_ne_zero 1))).trans
    (WalkIn.one down (off y (by omega)))

/-! ### A root on a leaf -/

/-! Paths from a leaf, and from its neighbour. -/

theorem path_longer (s : Symm G) {o : G.V} (ne : r ≠ o) (a : G.adj o r)
    (only : ∀ z, G.adj r z → z = o) : ∀ l : List (G.at_ o).V, (G.at_ o).IsPath l →
      ∀ (v : (G.at_ o).V) (t : List (G.at_ o).V), l = v :: t → v ≠ vtx o r →
      vtx o r ∉ v :: t ∧ (G.at_ r).IsPath (v :: t ++ [vtx o r]) := by
  intro l p
  induction p with
  | @start x sx =>
    intro v t e vr
    cases e
    have xo : x = o := sx
    have av : G.adj x r := by rw [xo]; exact a
    have xr : x ≠ r := by rw [xo]; exact Ne.symm ne
    refine ⟨fun h => ?_, .step (G := G.at_ r) (.start rfl) (s _ _ av) fun h => xr ?_⟩
    · exact xr (List.mem_singleton.mp h).symm
    · exact List.mem_singleton.mp h
  | @step u w l p adj new ih =>
    intro v t e vr
    cases e
    have ur : u ≠ r := by
      intro ur
      have adj' : G.adj r w := by rw [← show u = r from ur]; exact adj
      have wo : w = o := only _ adj'
      have mem : (o : (G.at_ o).V) ∈ u :: l := path_root p
      exact new (by rw [show w = o from wo]; exact mem)
    obtain ⟨out, q⟩ := ih u l rfl ur
    refine ⟨List.not_mem_cons_of_ne_of_not_mem (Ne.symm vr) out,
      .step (G := G.at_ r) q adj ?_⟩
    intro m
    rcases List.mem_cons.mp m with h | h
    · exact new (h ▸ List.mem_cons_self)
    · rcases List.mem_append.mp h with h | h
      · exact new (List.mem_cons_of_mem _ h)
      · exact vr (List.mem_singleton.mp h)

theorem path_shorter {o : G.V} (only : ∀ z, G.adj r z → z = o) :
    ∀ l : List (G.at_ r).V, (G.at_ r).IsPath l →
      ∀ (v : (G.at_ r).V) (t : List (G.at_ r).V), l = v :: t → v ≠ vtx r r →
      ∃ m : List (G.at_ r).V, t = m ++ [vtx r r] ∧ (G.at_ o).IsPath (v :: m) := by
  intro l p
  induction p with
  | @start x sx =>
    intro v t e vr
    cases e
    exact absurd sx vr
  | @step u w l p adj new ih =>
    intro v t e vr
    cases e
    by_cases ur : u = r
    · have adj' : G.adj r w := by rw [← show u = r from ur]; exact adj
      have wo : w = o := only _ adj'
      have nil : l = [] := path_at_root (r := r) (by rw [show u = r from ur] at p; exact p)
      refine ⟨[], ?_, .start wo⟩
      rw [nil, show u = r from ur]
      rfl
    · obtain ⟨m, e, q⟩ := ih u l rfl ur
      subst e
      refine ⟨u :: m, rfl, .step (G := G.at_ o) q adj fun h => new ?_⟩
      rcases List.mem_cons.mp h with h | h
      · exact h ▸ List.mem_cons_self
      · exact List.mem_cons_of_mem _ (List.mem_append_left _ h)

/-- If `r` is a leaf on `o`, paths from `r` are paths from `o` with one more step. -/
theorem gapFree_leaf (s : Symm G) {o : G.V} (ne : r ≠ o) (a : G.adj o r)
    (only : ∀ z, G.adj r z → z = o) (free : GapFreeFrom G o) : GapFreeFrom G r := by
  have shift : ∀ v : G.V, v ≠ r → ∀ d, (G.at_ r).HasPath v d ↔
      ∃ c, d = c + 1 ∧ (G.at_ o).HasPath v c := by
    intro v vr d
    constructor
    · intro ⟨l, p, len⟩
      obtain ⟨m, e, q⟩ := path_shorter only _ p v l rfl vr
      subst e
      exact ⟨m.length, len.symm.trans (List.length_append ..), m, q, rfl⟩
    · intro ⟨c, e, m, p, len⟩
      let m' : List G.V := m
      refine ⟨m' ++ [r], (path_longer s ne a only _ p v m' rfl vr).2, ?_⟩
      have len' : m'.length = c := len
      show (m' ++ [r]).length = d
      rw [List.length_append, len', e]
      rfl
  intro v d k e hd he dk ke par
  by_cases vr : v = r
  · subst vr
    have := length_at_root hd
    have := length_at_root he
    have : k = d := by omega
    exact this ▸ hd
  · obtain ⟨d', rfl, pd⟩ := (shift v vr d).mp hd
    obtain ⟨e', rfl, pe⟩ := (shift v vr e).mp he
    cases k with
    | zero => omega
    | succ k =>
      exact (shift v vr _).mpr ⟨k, rfl, free v d' k e' pd pe (by omega) (by omega) (by omega)⟩

/-! ### The reduction -/

/-- **The missing statement.** One unfolding step keeps gap-freeness at the origin,
if the origin of the old graph does not split it and the root is that origin or a
leaf on it. -/
def Missing : Prop :=
  ∀ (k : Nat) (G : Graph) (r o : G.V), Rooted k G → Unsplit G o →
    (r = o ∨ (G.adj o r ∧ ∀ z, G.adj r z → z = o)) → GapFreeFrom G r →
    GapFreeFrom (G.grow r) (origin r)

/-- The histories over the letters 0 and 1: `Anchored k G r o` says that `G` is
G_{k+1}, `r` its next root and `o` its origin. Each root is the old root plus a letter. -/
inductive Anchored : Nat → (G : Graph) → G.V → G.V → Prop
  | point : Anchored 0 point () ()
  | zero {k G r o} : Anchored k G r o → Anchored (k + 1) (G.grow r) (origin r) (origin r)
  | one {k G r o} : Anchored k G r o → Anchored (k + 1) (G.grow r) (stayLeaf r) (origin r)

/-- **The reduction**: if `Missing` holds, then in every such history the path lengths
from the next root have no gaps, at every step. -/
theorem gapFree_of_missing (missing : Missing) {k G r o} (h : Anchored k G r o) :
    GapFreeFrom G r := by
  suffices all : Rooted k G ∧ Unsplit G o ∧
      (r = o ∨ (G.adj o r ∧ ∀ z, G.adj r z → z = o)) ∧ GapFreeFrom G r from all.2.2.2
  induction h with
  | point =>
    refine ⟨.point, fun _ _ h => h.elim, Or.inl rfl, ?_⟩
    intro v d k e hd he dk ke _
    have zero : ∀ n, (Graph.point.at_ ()).HasPath v n → n = 0 := by
      intro n ⟨l, p, len⟩
      cases p with
      | start => exact len.symm
      | step _ a _ => exact a.elim
    have := zero d hd
    have := zero e he
    have : k = d := by omega
    exact this ▸ hd
  | @zero k G r o _ ih =>
    obtain ⟨rooted, unsplit, kind, free⟩ := ih
    exact ⟨.step rooted r, origin_unsplit rooted.symm r, Or.inl rfl,
      missing k G r o rooted unsplit kind free⟩
  | @one k G r o _ ih =>
    obtain ⟨rooted, unsplit, kind, free⟩ := ih
    have next : Rooted (k + 1) (G.grow r) := .step rooted r
    refine ⟨next, origin_unsplit rooted.symm r, Or.inr ⟨origin_leaf r, leaf_only r⟩, ?_⟩
    refine gapFree_leaf next.symm ?_ (origin_leaf r) (leaf_only r)
      (missing k G r o rooted unsplit kind free)
    intro e
    have : (1 : Nat) = 0 := congrArg (fun v => v.val.2) e
    omega

/-! ### The hypothesis is needed -/

/-- Two squares that share the corner `0`. -/
def bowtie : Fin where
  n := 7
  nbr v := [[1, 3, 4, 6], [0, 2], [1, 3], [0, 2], [0, 5], [4, 6], [0, 5]][v]?.getD []

def bowtieModel : Models (bowtie.graph 0) bowtie where
  f x := x
  inj _ _ h := h
  surj x := ⟨x, rfl⟩
  adj _ _ := Iff.rfl

theorem bowtie_table :
    ∀ v ∈ List.range 7, ∀ d ∈ List.range 7, ∀ k ∈ List.range 7, ∀ e ∈ List.range 7,
      bit (search bowtie 0 8) v d = true → bit (search bowtie 0 8) v e = true →
      d ≤ k → k ≤ e → k % 2 = d % 2 → bit (search bowtie 0 8) v k = true := by
  native_decide

theorem bowtie_gapFree : GapFreeFrom (bowtie.graph 0) ⟨0, by decide⟩ := by
  intro v d k e hd he dk ke par
  have p := fun n => bowtieModel.hasPath ⟨0, by decide⟩ v n
  replace hd := (p d).mp hd
  replace he := (p e).mp he
  have d7 : d < 7 := length_lt (F := bowtie) (r := 0) v d hd
  have e7 : e < 7 := length_lt (F := bowtie) (r := 0) v e he
  have s := fun n => search_spec (F := bowtie) (r := 0) (by decide) 8 v n
  refine (p k).mpr ((s k).mp ?_).1
  have m : ∀ n, n < 7 → n ∈ List.range 7 := fun _ => List.mem_range.mpr
  exact bowtie_table v.val (m _ v.property) d (m _ d7) k (m _ (by omega)) e (m _ e7)
    ((s d).mpr ⟨hd, by omega⟩) ((s e).mpr ⟨he, by omega⟩) dk ke par

/-- Node 6 of U(bowtie, 0) is (0, 2). -/
theorem bowtie_computed :
    bit (search (unfold bowtie 0) 0 12) 6 4 = true ∧
    bit (search (unfold bowtie 0) 0 12) 6 8 = true ∧
    bit (search (unfold bowtie 0) 0 12) 6 6 = false ∧ 6 < (unfold bowtie 0).n ∧
    ((nodes bowtie 0 (search bowtie 0 (bowtie.n + 1))).toArray[0]?.getD (0, 0)).2 = 0 := by
  native_decide

/-- **A root that splits the graph can lose gap-freeness at the origin**: (0, 2) is
reached in 4 and 8 steps but not in 6. -/
theorem bowtie_unfolds_to_a_gap : ∃ o : ((bowtie.graph 0).grow ⟨0, by decide⟩).V,
    (∀ x : ((bowtie.graph 0).grow ⟨0, by decide⟩).V,
      ((bowtie.graph 0).grow ⟨0, by decide⟩).adj o x → x.val.2 = 1) ∧
    ¬ GapFreeFrom ((bowtie.graph 0).grow ⟨0, by decide⟩) o := by
  refine ⟨origin _, fun x h => ?_, fun free => ?_⟩
  · rcases h with ⟨e, _⟩ | ⟨e, _⟩
    · exact e
    · exact absurd (e : (0 : Nat) = x.val.2 + 1) (Nat.succ_ne_zero _).symm
  · obtain ⟨m, depth⟩ := bowtieModel.growDepth ⟨0, by decide⟩
    obtain ⟨h4, h8, h6, lt, first⟩ := bowtie_computed
    have zero : 0 < (unfold bowtie 0).n := by omega
    have s := fun n => search_spec (F := unfold bowtie 0) zero 12 ⟨6, lt⟩ n
    have p := fun n => m.hasPath ⟨0, zero⟩ ⟨6, lt⟩ n
    have o : m.f ⟨0, zero⟩ = origin (G := bowtie.graph 0) ⟨0, by decide⟩ := by
      have d0 := (depth ⟨0, zero⟩).trans first
      generalize m.f ⟨0, zero⟩ = x at d0
      obtain ⟨⟨v, d⟩, node⟩ := x
      have d0' : d = 0 := d0
      subst d0'
      rcases node with ⟨_, h⟩ | ⟨_, _, h, _⟩
      · exact Subtype.ext (Prod.ext h rfl)
      · exact absurd h (Nat.succ_ne_zero _).symm
    rw [o] at p
    have := free (m.f ⟨6, lt⟩) 4 6 8 ((p 4).mpr ((s 4).mp h4).1) ((p 8).mpr ((s 8).mp h8).1)
      (by omega) (by omega) rfl
    exact Bool.false_ne_true (h6.symm.trans ((s 6).mpr ⟨(p 6).mp this, by omega⟩))

end Gap
end Unfolding
