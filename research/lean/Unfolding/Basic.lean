/-!
The unfolding U of a directed graph with a set of starting vertices.
Lean core only, no Mathlib.

One operator, `Graph.unfold`, and two switches cover the four variants of
`docs/other-rules/variants.md`: `Graph.forget` drops the direction of the arrows and
`Graph.everywhere` lets walks start at every vertex.
-/

namespace Unfolding

/-- A directed graph with a set of starting vertices. -/
structure Graph where
  V : Type
  adj : V → V → Prop
  start : V → Prop

namespace Graph

variable (G : Graph)

/-- `G.IsPath l`: `l` lists, newest first, a directed path without repeated
vertices that begins at a starting vertex. -/
inductive IsPath : List G.V → Prop
  | start {v} : G.start v → IsPath [v]
  | step {u w l} : IsPath (u :: l) → G.adj u w → w ∉ u :: l → IsPath (w :: u :: l)

/-- Some path of length `d` ends at `v`, that is, `d ∈ D(v)`. -/
def HasPath (v : G.V) (d : Nat) : Prop :=
  ∃ l, G.IsPath (v :: l) ∧ l.length = d

/-- `v ∈ N⁺[u]`: a walk at `u` may stay, or follow an arrow to `v`. -/
def Next (u v : G.V) : Prop := v = u ∨ G.adj u v

/-- A walk of length `d` that is a path or a lasso ends at `v`: it is a start,
or a path followed by one step that may repeat a vertex. -/
def Node (v : G.V) (d : Nat) : Prop :=
  (d = 0 ∧ G.start v) ∨ ∃ u m, d = m + 1 ∧ G.HasPath u m ∧ G.Next u v

/-- U(G). Walks with the same end and length are merged; the starts of U(G) are
its depth-0 nodes. -/
def unfold : Graph where
  V := { p : G.V × Nat // G.Node p.1 p.2 }
  adj a b := b.val.2 = a.val.2 + 1 ∧ G.HasPath a.val.1 a.val.2 ∧ G.Next a.val.1 b.val.1
  start a := a.val.2 = 0

/-- Forget the direction of the arrows. -/
def forget : Graph where
  V := G.V
  adj a b := G.adj a b ∨ G.adj b a
  start := G.start

/-- Let walks start at every vertex ("rootless"). -/
def everywhere : Graph where
  V := G.V
  adj := G.adj
  start _ := True

/-- One vertex, no arrows. -/
def point : Graph where
  V := Unit
  adj _ _ := False
  start _ := True

variable {G}

/-! ### Paths -/

theorem HasPath.node {v d} (h : G.HasPath v d) : G.Node v d := by
  obtain ⟨l, p, rfl⟩ := h
  cases p with
  | start s => exact Or.inl ⟨rfl, s⟩
  | step p a _ => exact Or.inr ⟨_, _, rfl, ⟨_, p, rfl⟩, Or.inr a⟩

theorem HasPath.zero {v} (s : G.start v) : G.HasPath v 0 := ⟨[], .start s, rfl⟩

theorem IsPath.nodup {l} (p : G.IsPath l) : l.Nodup := by
  induction p with
  | start => simp
  | step _ _ new ih => exact List.nodup_cons.mpr ⟨new, ih⟩

/-- A sequence of distinct vertices, joined by arrows, that begins at a start is
a path. -/
theorem hasPath_of_seq (q : Nat → G.V) (n : Nat) (s : G.start (q 0))
    (a : ∀ i, i < n → G.adj (q i) (q (i + 1)))
    (inj : ∀ i j, i ≤ n → j ≤ n → q i = q j → i = j) : G.HasPath (q n) n := by
  suffices h : ∀ m, m ≤ n →
      ∃ l, G.IsPath (q m :: l) ∧ l.length = m ∧ ∀ x ∈ q m :: l, ∃ i, i ≤ m ∧ q i = x by
    obtain ⟨l, p, len, _⟩ := h n (Nat.le_refl _)
    exact ⟨l, p, len⟩
  intro m
  induction m with
  | zero =>
    intro _
    exact ⟨[], .start s, rfl, fun x hx => ⟨0, Nat.le_refl _, (List.mem_singleton.mp hx).symm⟩⟩
  | succ m ih =>
    intro hm
    obtain ⟨l, p, len, mem⟩ := ih (by omega)
    refine ⟨q m :: l, .step p (a m (by omega)) ?_, by simp [len], ?_⟩
    · intro h
      obtain ⟨i, hi, e⟩ := mem _ h
      have := inj i (m + 1) (by omega) hm e
      omega
    · intro x hx
      rcases List.mem_cons.mp hx with rfl | hx
      · exact ⟨m + 1, Nat.le_refl _, rfl⟩
      · obtain ⟨i, hi, e⟩ := mem x hx
        exact ⟨i, by omega, e⟩

/-! ### Inclusions: monotonicity -/

/-- `G` sits inside `H`: an injective map keeping arrows and starts. -/
structure Hom (G H : Graph) where
  f : G.V → H.V
  inj : ∀ a b, f a = f b → a = b
  adj : ∀ a b, G.adj a b → H.adj (f a) (f b)
  start : ∀ a, G.start a → H.start (f a)

namespace Hom

variable {H : Graph} (φ : Hom G H)

include φ

theorem isPath {l} (p : G.IsPath l) : H.IsPath (l.map φ.f) := by
  induction p with
  | start s => exact .start (φ.start _ s)
  | step _ a new ih =>
    refine .step ih (φ.adj _ _ a) ?_
    intro h
    rw [← List.map_cons] at h
    obtain ⟨x, hx, e⟩ := List.mem_map.mp h
    exact new (φ.inj _ _ e ▸ hx)

theorem hasPath {v d} (h : G.HasPath v d) : H.HasPath (φ.f v) d := by
  obtain ⟨l, p, rfl⟩ := h
  exact ⟨l.map φ.f, φ.isPath p, by simp⟩

theorem next {u v} (h : G.Next u v) : H.Next (φ.f u) (φ.f v) :=
  h.elim (fun e => Or.inl (congrArg φ.f e)) (fun a => Or.inr (φ.adj _ _ a))

theorem node {v d} (h : G.Node v d) : H.Node (φ.f v) d := by
  rcases h with ⟨rfl, s⟩ | ⟨u, m, e, p, n⟩
  · exact Or.inl ⟨rfl, φ.start _ s⟩
  · exact Or.inr ⟨φ.f u, m, e, φ.hasPath p, φ.next n⟩

/-- **Monotonicity**: U(G) sits inside U(H), by (v, d) ↦ (φ v, d). -/
def unfold : Hom G.unfold H.unfold where
  f a := ⟨(φ.f a.val.1, a.val.2), φ.node a.property⟩
  inj a b h := by
    have h' := congrArg Subtype.val h
    simp only [Prod.mk.injEq] at h'
    exact Subtype.ext (Prod.ext (φ.inj _ _ h'.1) h'.2)
  adj _ _ h := ⟨h.1, φ.hasPath h.2.1, φ.next h.2.2⟩
  start _ h := h

def forget : Hom G.forget H.forget where
  f := φ.f
  inj := φ.inj
  adj _ _ h := h.elim (fun a => Or.inl (φ.adj _ _ a)) (fun a => Or.inr (φ.adj _ _ a))
  start := φ.start

def everywhere : Hom G.everywhere H.everywhere where
  f := φ.f
  inj := φ.inj
  adj := φ.adj
  start _ _ := trivial

end Hom

def Hom.id (G : Graph) : Hom G G := ⟨fun x => x, fun _ _ h => h, fun _ _ h => h, fun _ h => h⟩

def Hom.comp {A B C : Graph} (ψ : Hom B C) (φ : Hom A B) : Hom A C where
  f x := ψ.f (φ.f x)
  inj _ _ h := φ.inj _ _ (ψ.inj _ _ h)
  adj _ _ h := ψ.adj _ _ (φ.adj _ _ h)
  start _ h := ψ.start _ (φ.start _ h)

def toForget (G : Graph) : Hom G G.forget := ⟨fun x => x, fun _ _ h => h, fun _ _ h => Or.inl h, fun _ h => h⟩

def toEverywhere (G : Graph) : Hom G G.everywhere :=
  ⟨fun x => x, fun _ _ h => h, fun _ _ h => h, fun _ _ => trivial⟩

/-- Isomorphism: inclusions both ways that undo each other. -/
structure Iso (G H : Graph) where
  to : Hom G H
  inv : Hom H G
  inv_to : ∀ x, inv.f (to.f x) = x
  to_inv : ∀ y, to.f (inv.f y) = y

def Iso.unfold {G H : Graph} (e : Iso G H) : Iso G.unfold H.unfold where
  to := e.to.unfold
  inv := e.inv.unfold
  inv_to _ := Subtype.ext (Prod.ext (e.inv_to _) rfl)
  to_inv _ := Subtype.ext (Prod.ext (e.to_inv _) rfl)

def Iso.comp {A B C : Graph} (e : Iso B C) (d : Iso A B) : Iso A C where
  to := e.to.comp d.to
  inv := d.inv.comp e.inv
  inv_to x := by simp only [Hom.comp, e.inv_to, d.inv_to]
  to_inv y := by simp only [Hom.comp, d.to_inv, e.to_inv]

end Graph

/-! ### Counting -/

/-- `l` lists every element of `α` exactly once. -/
def Lists {α : Type} (l : List α) : Prop := l.Nodup ∧ ∀ x, x ∈ l

/-- `α` has exactly `n` elements. -/
def HasSize (α : Type) (n : Nat) : Prop := ∃ l : List α, Lists l ∧ l.length = n

theorem length_le_of_nodup {α : Type} {l l' : List α} (d : l.Nodup) (all : ∀ x, x ∈ l') :
    l.length ≤ l'.length :=
  d.length_le_of_subset fun x _ => all x

/-- The size of a type is unique. -/
theorem HasSize.unique {α n m} (a : HasSize α n) (b : HasSize α m) : n = m := by
  obtain ⟨l, ⟨dl, al⟩, rfl⟩ := a
  obtain ⟨l', ⟨dl', al'⟩, rfl⟩ := b
  exact Nat.le_antisymm (length_le_of_nodup dl al') (length_le_of_nodup dl' al)

theorem pairwise_map_of_inj {α β : Type} {f : α → β} (inj : ∀ a b, f a = f b → a = b)
    {l : List α} (d : l.Nodup) : (l.map f).Nodup :=
  List.pairwise_map.mpr (d.imp fun ne h => ne (inj _ _ h))

/-- An inclusion cannot lower the size. -/
theorem Graph.Hom.size_le {G H : Graph} (φ : Graph.Hom G H) {n m}
    (a : HasSize G.V n) (b : HasSize H.V m) : n ≤ m := by
  obtain ⟨l, ⟨dl, _⟩, rfl⟩ := a
  obtain ⟨l', ⟨_, al'⟩, rfl⟩ := b
  simpa using length_le_of_nodup (pairwise_map_of_inj φ.inj dl) al'

end Unfolding
