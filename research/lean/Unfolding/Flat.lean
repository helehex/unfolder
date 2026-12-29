import Unfolding.Start

/-!
The ways G lies flat in U(G, r) (`docs/rule/geometry.md`).

A *section* gives each vertex v of G a depth h v, so that (v, h v) is a node of
U(G, r) and every edge of G stays an edge. Here: the distance is a section,
x ↦ (π x, dist (π x)) is a retraction, sections are closed under max and min,
and if an edge at the root is a bridge there are exactly two.

Throughout, G is symmetric, two-coloured and connected, as every G_k is.
-/

namespace Unfolding
namespace Graph

variable {G : Graph} {r : G.V}

/-- (u, a) - (v, b) is an edge of U(G, r): the shallower end is alive. -/
def Tie (G : Graph) (r u : G.V) (a : Nat) (v : G.V) (b : Nat) : Prop :=
  (b = a + 1 ∧ (G.at_ r).HasPath u a) ∨ (a = b + 1 ∧ (G.at_ r).HasPath v b)

/-- A section of U(G, r) → G. -/
structure Section (G : Graph) (r : G.V) (h : G.V → Nat) : Prop where
  node : ∀ v, (G.at_ r).Node v (h v)
  edge : ∀ u v, G.adj u v → Tie G r u (h u) v (h v)

/-- A section is a graph map G → U(G, r). -/
theorem Section.adj (sym : Symm G) {h} (s : Section G r h) {u v : G.V} (a : G.adj u v) :
    (G.grow r).adj ⟨(u, h u), s.node u⟩ ⟨(v, h v), s.node v⟩ := by
  rcases s.edge u v a with ⟨e, p⟩ | ⟨e, p⟩
  · exact Or.inl ⟨e, p, Or.inr a⟩
  · exact Or.inr ⟨e, p, Or.inr (sym _ _ a)⟩

/-- `e` is the distance from `r`. -/
def IsDist (G : Graph) (r : G.V) (e : G.V → Nat) : Prop :=
  ∀ v, (G.at_ r).HasPath v (e v) ∧ ∀ d, (G.at_ r).HasPath v d → e v ≤ d

theorem path_root {d} (h : (G.at_ r).HasPath r d) : d = 0 := by
  obtain ⟨l, p, rfl⟩ := h
  have nd := p.nodup
  cases p with
  | start => rfl
  | @step u _ l p a new =>
    exfalso
    have key : ∀ l, (G.at_ r).IsPath l → r ∈ l := by
      intro l p
      induction p with
      | @start v s =>
        change v = r at s
        exact List.mem_singleton.mpr s.symm
      | step _ _ _ ih => exact List.mem_cons_of_mem _ ih
    exact new (key _ p)

theorem path_zero {v} (h : (G.at_ r).HasPath v 0) : v = r := by
  obtain ⟨l, p, len⟩ := h
  cases p with
  | start s => exact s
  | step => simp at len

/-- The last step of a path of length d + 1. -/
theorem path_pred {v d} (h : (G.at_ r).HasPath v (d + 1)) :
    ∃ u, (G.at_ r).HasPath u d ∧ G.adj u v := by
  obtain ⟨l, p, len⟩ := h
  cases p with
  | start => simp at len
  | @step u _ l p a _ => exact ⟨u, ⟨l, p, by simpa using len⟩, a⟩

/-- A step from a path of length d gives a path of length at most d + 1. -/
theorem path_step {u v d} (p : (G.at_ r).HasPath u d) (a : G.adj u v) :
    ∃ n, n ≤ d + 1 ∧ (G.at_ r).HasPath v n := by
  obtain ⟨l, p, rfl⟩ := p
  by_cases h : v ∈ u :: l
  · obtain ⟨s, t, e⟩ := List.append_of_mem h
    have q := IsPath.suffix (G := G.at_ r) (x := v) (t := t) _ p ⟨s, e.symm⟩
    have len : t.length ≤ l.length := by
      have h := congrArg List.length e
      have h' := @List.length_append _ s (v :: t)
      have : (u :: l).length = (s ++ v :: t).length := h
      have c1 : (v :: t).length = t.length + 1 := rfl
      have c2 : (u :: l).length = l.length + 1 := rfl
      omega
    exact ⟨t.length, by omega, t, q, rfl⟩
  · exact ⟨_, Nat.le_refl _, u :: l, .step (G := G.at_ r) p a h, rfl⟩

theorem dist_le_node {e} (he : IsDist G r e) {v d} (n : (G.at_ r).Node v d) : e v ≤ d := by
  rcases n with ⟨rfl, s⟩ | ⟨u, m, rfl, p, n⟩
  · change v = r at s
    exact (he v).2 0 (.zero (G := G.at_ r) s)
  · rcases n with rfl | a
    · have := (he v).2 m p; omega
    · obtain ⟨k, hk, q⟩ := path_step p a
      have := (he v).2 k q; omega

section Two
variable {c : G.V → Nat} (sym : Symm G) (col : ∀ u v, G.adj u v → (c u + c v) % 2 = 1)

include sym col

/-- Distances across an edge differ by exactly one. -/
theorem dist_adj {e} (he : IsDist G r e) {u v} (a : G.adj u v) :
    e v = e u + 1 ∨ e u = e v + 1 := by
  obtain ⟨n, hn, q⟩ := path_step (he u).1 a
  obtain ⟨m, hm, q'⟩ := path_step (he v).1 (sym _ _ a)
  have := (he v).2 n q
  have := (he u).2 m q'
  have := path_parity (c := c) col (he u).1
  have := path_parity (c := c) col (he v).1
  have := col u v a
  omega

/-- The distance is a section: the copy of G. -/
theorem copy_section {e} (he : IsDist G r e) : Section G r e where
  node v := (he v).1.node
  edge u v a := by
    rcases dist_adj sym col he a with h | h
    · exact Or.inl ⟨h, (he u).1⟩
    · exact Or.inr ⟨h, (he v).1⟩

/-- **The copy is a retract.** x ↦ (π x, e (π x)) sends every edge of U(G, r)
to an edge or to a single node. It fixes the copy. -/
theorem copy_retract {e} (he : IsDist G r e) (x y : (G.grow r).V) (a : (G.grow r).adj x y) :
    x.val.1 = y.val.1 ∨
    (G.grow r).adj ⟨(x.val.1, e x.val.1), (he _).1.node⟩ ⟨(y.val.1, e y.val.1), (he _).1.node⟩ := by
  have h : x.val.1 = y.val.1 ∨ G.adj x.val.1 y.val.1 := by
    rcases a with ⟨_, _, n⟩ | ⟨_, _, n⟩
    · rcases n with n | n
      · exact Or.inl n.symm
      · exact Or.inr n
    · rcases n with n | n
      · exact Or.inl n
      · exact Or.inr (sym _ _ n)
  rcases h with h | h
  · exact Or.inl h
  · exact Or.inr ((copy_section sym col he).adj sym h)

omit sym in
/-- The depths of a section have the parity of the distance. -/
theorem Section.parity {h} (s : Section G r h) {u v} (a : G.adj u v) :
    (h u + c r + c u) % 2 = 0 := by
  have := col u v a
  rcases s.edge u v a with ⟨e, p⟩ | ⟨e, p⟩
  · exact path_parity (c := c) col p
  · have := path_parity (c := c) col p; omega

/-- **Sections are closed under max and min**, so they form a distributive lattice. -/
theorem Section.sup {s t} (hs : Section G r s) (ht : Section G r t) :
    Section G r (fun v => max (s v) (t v)) where
  node v := by
    rcases Nat.le_total (s v) (t v) with h | h
    · rw [Nat.max_eq_right h]; exact ht.node v
    · rw [Nat.max_eq_left h]; exact hs.node v
  edge u v a := by
    have su := hs.parity col a
    have sv := hs.parity col (sym _ _ a)
    have tu := ht.parity col a
    have tv := ht.parity col (sym _ _ a)
    have := col u v a
    have se : s v = s u + 1 ∨ s u = s v + 1 := by
      rcases hs.edge u v a with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
    have te : t v = t u + 1 ∨ t u = t v + 1 := by
      rcases ht.edge u v a with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
    -- at the deeper end, one of s and t attains the max; its own edge serves
    have pick : ∀ x y, G.adj x y → max (s y) (t y) = max (s x) (t x) + 1 →
        (G.at_ r).HasPath x (max (s x) (t x)) := by
      intro x y b h
      have : ∀ q, Section G r q → q y = max (s y) (t y) → q x ≤ max (s x) (t x) →
          (G.at_ r).HasPath x (max (s x) (t x)) := by
        intro q hq hy hx
        rcases hq.edge x y b with ⟨e, p⟩ | ⟨e, _⟩
        · have : q x = max (s x) (t x) := by omega
          exact this ▸ p
        · omega
      rcases Nat.le_total (s y) (t y) with l | l
      · exact this t ht (by omega) (by omega)
      · exact this s hs (by omega) (by omega)
    have gap : max (s v) (t v) = max (s u) (t u) + 1 ∨
        max (s u) (t u) = max (s v) (t v) + 1 := by omega
    rcases gap with h | h
    · exact Or.inl ⟨h, pick u v a h⟩
    · exact Or.inr ⟨h, pick v u (sym _ _ a) h⟩

theorem Section.inf {s t} (hs : Section G r s) (ht : Section G r t) :
    Section G r (fun v => min (s v) (t v)) where
  node v := by
    rcases Nat.le_total (s v) (t v) with h | h
    · rw [Nat.min_eq_left h]; exact hs.node v
    · rw [Nat.min_eq_right h]; exact ht.node v
  edge u v a := by
    have su := hs.parity col a
    have sv := hs.parity col (sym _ _ a)
    have tu := ht.parity col a
    have tv := ht.parity col (sym _ _ a)
    have := col u v a
    have se : s v = s u + 1 ∨ s u = s v + 1 := by
      rcases hs.edge u v a with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
    have te : t v = t u + 1 ∨ t u = t v + 1 := by
      rcases ht.edge u v a with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
    -- at the shallower end, one of s and t attains the min; its own edge serves
    have pick : ∀ x y, G.adj x y → min (s y) (t y) = min (s x) (t x) + 1 →
        (G.at_ r).HasPath x (min (s x) (t x)) := by
      intro x y b h
      have ex : s y = s x + 1 ∨ s x = s y + 1 := by
        rcases hs.edge x y b with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
      have ey : t y = t x + 1 ∨ t x = t y + 1 := by
        rcases ht.edge x y b with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
      have : ∀ q, Section G r q → q x = min (s x) (t x) → min (s y) (t y) ≤ q y →
          (q y = q x + 1 ∨ q x = q y + 1) → (G.at_ r).HasPath x (min (s x) (t x)) := by
        intro q hq hx hy _
        rcases hq.edge x y b with ⟨_, p⟩ | ⟨e, _⟩
        · exact hx ▸ p
        · omega
      rcases Nat.le_total (s x) (t x) with l | l
      · exact this s hs (by omega) (by omega) ex
      · exact this t ht (by omega) (by omega) ey
    have gap : min (s v) (t v) = min (s u) (t u) + 1 ∨
        min (s u) (t u) = min (s v) (t v) + 1 := by omega
    rcases gap with h | h
    · exact Or.inl ⟨h, pick u v a h⟩
    · exact Or.inr ⟨h, pick v u (sym _ _ a) h⟩

omit sym col in
/-- **Two sections.** Let w be a neighbour of r reached only by paths of length 1
(the edge r - w is a bridge). Then a section is the copy away from r, and has
depth 0 or 2 at r. -/
theorem two_sections {e} (he : IsDist G r e) {w} (rw_ : G.adj r w)
    (bridge : ∀ d, (G.at_ r).HasPath w d → d = 1) {h} (s : Section G r h) :
    (h r = 0 ∨ h r = 2) ∧ ∀ v, v ≠ r → h v = e v := by
  have top : h r ≠ 0 → ∀ u, G.adj r u → h r = h u + 1 ∧ (G.at_ r).HasPath u (h u) := by
    intro ne u a
    rcases s.edge r u a with ⟨_, p⟩ | ⟨x, p⟩
    · exact absurd (path_root p) ne
    · exact ⟨x, p⟩
  have root : h r = 0 ∨ h r = 2 := by
    by_cases z : h r = 0
    · exact Or.inl z
    · obtain ⟨x, p⟩ := top z w rw_
      have := bridge _ p
      omega
  have near : ∀ u, G.adj r u → h u = 1 := by
    intro u a
    rcases root with z | z
    · rcases s.edge r u a with ⟨x, _⟩ | ⟨x, _⟩ <;> omega
    · obtain ⟨x, _⟩ := top (by omega) u a
      omega
  have far : ∀ k v, e v = k → v ≠ r → h v = e v := by
    intro k
    induction k with
    | zero =>
      intro v ev ne
      exact absurd (path_zero (ev ▸ (he v).1)) ne
    | succ k ih =>
      intro v ev ne
      obtain ⟨u, p, a⟩ := path_pred (ev ▸ (he v).1)
      by_cases ur : u = r
      · rw [ur] at a
        have := near v a
        have := (he v).2 1 (by
          obtain ⟨n, hn, q⟩ := path_step (G := G) (r := r) (.zero (G := G.at_ r) rfl) a
          have : n ≠ 0 := fun z => ne (path_zero (z ▸ q))
          have : n = 1 := by omega
          exact this ▸ q)
        have : e v ≠ 0 := by omega
        omega
      · have eu : e u = k := by
          have := (he u).2 k p
          obtain ⟨n, hn, q⟩ := path_step (he u).1 a
          have := (he v).2 n q
          omega
        have hu : h u = e u := ih u eu ur
        have := dist_le_node he (s.node v)
        rcases s.edge u v a with ⟨x, _⟩ | ⟨x, _⟩ <;> omega
  exact ⟨root, fun v ne => far _ v rfl ne⟩

/-- The second section exists: the copy with the root raised to depth 2. -/
theorem raised_section [DecidableEq G.V] {e} (he : IsDist G r e) {w} (rw_ : G.adj r w) :
    Section G r (fun v => if v = r then 2 else e v) := by
  have ne : ∀ u v, G.adj u v → u ≠ v := by
    intro u v a h
    subst h
    have := col u u a
    omega
  have near : ∀ u, G.adj r u → e u = 1 ∧ (G.at_ r).HasPath u 1 := by
    intro u a
    obtain ⟨n, hn, q⟩ := path_step (G := G) (r := r) (.zero (G := G.at_ r) rfl) a
    have : n ≠ 0 := fun z => ne _ _ a (path_zero (z ▸ q)).symm
    have h1 : n = 1 := by omega
    subst h1
    refine ⟨?_, q⟩
    have := (he u).2 1 q
    have : e u ≠ 0 := fun z => ne _ _ a (path_zero (z ▸ (he u).1)).symm
    omega
  refine ⟨fun (v : G.V) => ?_, fun u v a => ?_⟩
  · show (G.at_ r).Node v (if v = r then 2 else e v)
    by_cases h : v = r
    · rw [if_pos h, h]
      exact Or.inr ⟨w, 1, rfl, (near w rw_).2, Or.inr (sym _ _ rw_)⟩
    · rw [if_neg h]
      exact (he v).1.node
  · by_cases hu : u = r
    · have hv : v ≠ r := fun h => ne _ _ a (hu.trans h.symm)
      have := near v (hu ▸ a)
      simp only [hu, hv, ↓reduceIte]
      exact Or.inr ⟨by omega, this.1 ▸ this.2⟩
    · by_cases hv : v = r
      · have := near u (hv ▸ sym _ _ a)
        simp only [hu, hv, ↓reduceIte]
        exact Or.inl ⟨by omega, this.1 ▸ this.2⟩
      · simp only [hu, hv, ite_false]
        exact (copy_section sym col he).edge u v a

end Two

end Graph
end Unfolding
