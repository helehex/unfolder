import Unfolding.Basic

/-!
The growth results of `docs/other-rules/variants.md`.

A history is `G₁ = point`, `G_{k+1} = next G_k`. Lean counts from 0, so
`history next n` is `G_{n+1}`.

|             | arrows kept    | arrows forgotten |
| ----------- | -------------- | ---------------- |
| rooted      | `rootedKept`   | `rootedForgot`   |
| rootless    | `rootlessKept` | `rootlessForgot` |

"Rooted" always means the stationary history 0^ω: the next root is the origin,
which is what `Graph.unfold` leaves as the only kind of start (depth 0).
-/

namespace Unfolding
open Graph

def history (next : Graph → Graph) : Nat → Graph
  | 0 => point
  | n + 1 => next (history next n)

def rootedKept := history unfold
def rootlessKept := history fun G => G.unfold.everywhere
def rootedForgot := history fun G => G.unfold.forget
def rootlessForgot := history fun G => G.unfold.forget.everywhere

/-! ## Monotonicity of the four worlds -/

theorem history_mono {f g : Graph → Graph}
    (step : ∀ A B, Nonempty (Hom A B) → Nonempty (Hom (f A) (g B))) :
    ∀ n, Nonempty (Hom (history f n) (history g n))
  | 0 => ⟨Hom.id _⟩
  | n + 1 => step _ _ (history_mono step n)

theorem rootedKept_le_rootlessKept (n) : Nonempty (Hom (rootedKept n) (rootlessKept n)) :=
  history_mono (fun _ _ ⟨φ⟩ => ⟨(toEverywhere _).comp φ.unfold⟩) n

theorem rootedKept_le_rootedForgot (n) : Nonempty (Hom (rootedKept n) (rootedForgot n)) :=
  history_mono (fun _ _ ⟨φ⟩ => ⟨(toForget _).comp φ.unfold⟩) n

theorem rootlessKept_le_rootlessForgot (n) :
    Nonempty (Hom (rootlessKept n) (rootlessForgot n)) :=
  history_mono (fun _ _ ⟨φ⟩ => ⟨(toForget _).comp φ.unfold |>.everywhere⟩) n

theorem rootedForgot_le_rootlessForgot (n) :
    Nonempty (Hom (rootedForgot n) (rootlessForgot n)) :=
  history_mono (fun _ _ ⟨φ⟩ => ⟨(toEverywhere _).comp φ.unfold.forget⟩) n

/-! ## Theorem A: rooted, arrows kept, gives binomial trees -/

/-- A new leaf under every vertex. -/
def addLeaf (G : Graph) : Graph where
  V := G.V × Bool
  adj a b := a.2 = false ∧ (b.2 = false ∧ G.adj a.1 b.1 ∨ b.2 = true ∧ b.1 = a.1)
  start a := a.2 = false ∧ G.start a.1

/-- The binomial tree B_n. -/
def binomial : Nat → Graph
  | 0 => point
  | n + 1 => addLeaf (binomial n)

/-- Every path from a start to `v` has the same length `δ v`. -/
structure Levelled (G : Graph) (δ : G.V → Nat) : Prop where
  start : ∀ v, G.start v → δ v = 0
  adj : ∀ u v, G.adj u v → δ v = δ u + 1
  path : ∀ v, G.HasPath v (δ v)

theorem Levelled.isPath {G δ} (L : Levelled G δ) {l} (p : G.IsPath l) :
    ∀ v t, l = v :: t → t.length = δ v := by
  induction p with
  | start s =>
    intro v t e
    cases e
    simp [L.start _ s]
  | step _ a _ ih =>
    intro v t e
    cases e
    simp [ih _ _ rfl, L.adj _ _ a]

/-- D(v) = {δ v}. -/
theorem Levelled.hasPath_iff {G δ} (L : Levelled G δ) (v d) : G.HasPath v d ↔ d = δ v := by
  constructor
  · rintro ⟨l, p, rfl⟩
    exact L.isPath p _ _ rfl
  · rintro rfl
    exact L.path v

theorem Levelled.node_iff {G δ} (L : Levelled G δ) (v d) :
    G.Node v d ↔ d = δ v ∨ d = δ v + 1 := by
  constructor
  · rintro (⟨rfl, s⟩ | ⟨u, m, rfl, p, n⟩)
    · exact Or.inl (L.start v s).symm
    · rw [L.hasPath_iff] at p
      rcases n with rfl | a
      · exact Or.inr (by rw [p])
      · exact Or.inl (by rw [p, L.adj _ _ a])
  · rintro (rfl | rfl)
    · exact (L.path v).node
    · exact Or.inr ⟨v, δ v, rfl, L.path v, Or.inl rfl⟩

/-- U only adds the stays: U(G) ≅ G with a leaf under every vertex. -/
def Levelled.unfoldIso {G δ} (L : Levelled G δ) : Iso G.unfold (addLeaf G) where
  to := {
    f := fun a => (a.val.1, a.val.2 != δ a.val.1)
    inj := by
      intro ⟨⟨u, d⟩, hu⟩ ⟨⟨v, e⟩, hv⟩ h
      have h1 : u = v := congrArg Prod.fst h
      replace h : (d != δ u) = (e != δ v) := congrArg Prod.snd h
      subst h1
      have hd := (L.node_iff u d).mp hu
      have he := (L.node_iff u e).mp hv
      have : d = e := by
        rcases hd with hd | hd <;> rcases he with he | he <;> simp [hd, he] at h ⊢
      subst this
      rfl
    adj := by
      intro ⟨⟨u, d⟩, hu⟩ ⟨⟨v, e⟩, hv⟩ ⟨h1, h2, h3⟩
      simp only at h1 h2 h3
      rw [L.hasPath_iff] at h2
      subst h1 h2
      refine ⟨by simp, ?_⟩
      rcases h3 with rfl | a
      · exact Or.inr ⟨by simp, rfl⟩
      · exact Or.inl ⟨by simp [L.adj _ _ a], a⟩
    start := by
      intro ⟨⟨u, d⟩, hu⟩ (h : d = 0)
      subst h
      rcases hu with ⟨_, s⟩ | ⟨_, _, e, _⟩
      · exact ⟨by simp [L.start u s], s⟩
      · simp at e }
  inv := {
    f := fun p => ⟨(p.1, δ p.1 + p.2.toNat),
      (L.node_iff _ _).mpr (by cases p.2 <;> simp)⟩
    inj := by
      intro ⟨u, b⟩ ⟨v, c⟩ h
      have h' := congrArg Subtype.val h
      simp only [Prod.mk.injEq] at h'
      obtain ⟨rfl, h'⟩ := h'
      cases b <;> cases c <;> first | rfl | (simp at h')
    adj := by
      intro ⟨u, b⟩ ⟨v, c⟩ ⟨(hb : b = false), h⟩
      subst hb
      refine ⟨?_, by simpa using L.path u, ?_⟩
      · rcases h with ⟨(hc : c = false), a⟩ | ⟨(hc : c = true), (e : v = u)⟩
        · subst hc; simp [L.adj _ _ a]
        · subst hc e; simp
      · rcases h with ⟨_, a⟩ | ⟨_, e⟩
        · exact Or.inr a
        · exact Or.inl e
    start := by
      intro ⟨u, b⟩ ⟨(hb : b = false), s⟩
      subst hb
      show δ u + 0 = 0
      simp [L.start u s] }
  inv_to := by
    intro ⟨⟨u, d⟩, hu⟩
    apply Subtype.ext
    rcases (L.node_iff u d).mp hu with h | h <;> simp [h]
  to_inv := by
    intro ⟨u, b⟩
    exact Prod.ext rfl (by cases b <;> simp)

theorem Levelled.addLeaf {G δ} (L : Levelled G δ) :
    Levelled (addLeaf G) fun p => δ p.1 + p.2.toNat where
  start := by
    intro ⟨u, b⟩ ⟨(hb : b = false), s⟩
    simp [hb, L.start u s]
  adj := by
    intro ⟨u, b⟩ ⟨v, c⟩ ⟨(hb : b = false), h⟩
    rcases h with ⟨(hc : c = false), a⟩ | ⟨(hc : c = true), (e : v = u)⟩
    · simp [hb, hc, L.adj _ _ a]
    · simp [hb, hc, e]
  path := by
    let keep : Hom G (Unfolding.addLeaf G) :=
      ⟨fun v => (v, false), fun _ _ h => (Prod.mk.inj h).1,
        fun _ _ a => ⟨rfl, Or.inl ⟨rfl, a⟩⟩, fun _ s => ⟨rfl, s⟩⟩
    have old : ∀ v, (Unfolding.addLeaf G).HasPath (v, false) (δ v) :=
      fun v => keep.hasPath (L.path v)
    intro ⟨u, b⟩
    cases b
    · simpa using old u
    · obtain ⟨l, p, len⟩ := old u
      refine ⟨(u, false) :: l, .step p ⟨rfl, Or.inr ⟨rfl, rfl⟩⟩ ?_, congrArg (· + 1) len⟩
      intro h
      -- the new leaf is not on a path to its parent, since depths only grow
      rcases List.mem_cons.mp h with h | h
      · exact Bool.noConfusion (congrArg Prod.snd h)
      · have : ∀ m, (Unfolding.addLeaf G).IsPath m → ∀ x t, m = x :: t →
            x.2 = false → ∀ y ∈ t, y.2 = false := by
          intro m q
          induction q with
          | start => intro x t e _ y hy; cases e; simp at hy
          | step _ a _ ih =>
            intro x t e _ y hy
            cases e
            rcases List.mem_cons.mp hy with rfl | hy
            · exact a.1
            · exact ih _ _ rfl a.1 y hy
        exact Bool.noConfusion (this _ p _ _ rfl rfl _ h)

theorem binomial_levelled : ∀ n, ∃ δ, Levelled (binomial n) δ
  | 0 => ⟨fun _ => 0, fun _ _ => rfl, fun _ _ h => h.elim, fun _ => .zero trivial⟩
  | n + 1 =>
    have ⟨_, L⟩ := binomial_levelled n
    ⟨_, L.addLeaf⟩

/-- **Theorem A**: every G_k of the rooted history that keeps arrows is a
binomial tree. -/
theorem theorem_A : ∀ n, Nonempty (Iso (rootedKept n) (binomial n))
  | 0 => ⟨⟨Hom.id _, Hom.id _, fun _ => rfl, fun _ => rfl⟩⟩
  | n + 1 =>
    have ⟨e⟩ := theorem_A n
    have ⟨_, L⟩ := binomial_levelled n
    ⟨L.unfoldIso.comp e.unfold⟩

theorem binomial_size : ∀ n, HasSize (binomial n).V (2 ^ n)
  | 0 => ⟨[()], ⟨show [()].Nodup by simp, fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩
  | n + 1 => by
    obtain ⟨l, ⟨d, all⟩, len⟩ := binomial_size n
    let l' : List ((binomial n).V × Bool) :=
      l.map (fun v => (v, false)) ++ l.map (fun v => (v, true))
    refine ⟨l', ⟨?_, ?_⟩, ?_⟩
    · refine List.nodup_append.mpr
        ⟨pairwise_map_of_inj (fun _ _ h => (Prod.mk.inj h).1) d,
          pairwise_map_of_inj (fun _ _ h => (Prod.mk.inj h).1) d, ?_⟩
      intro a ha b hb e
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp ha
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp hb
      exact Bool.noConfusion (congrArg Prod.snd e)
    · intro ⟨v, b⟩
      cases b
      · exact List.mem_append_left _ (List.mem_map.mpr ⟨v, all v, rfl⟩)
      · exact List.mem_append_right _ (List.mem_map.mpr ⟨v, all v, rfl⟩)
    · show l'.length = 2 ^ (n + 1)
      simp [l', len, Nat.pow_succ]
      omega

/-- |G_k| = 2^(k-1). -/
theorem theorem_A_size (n) : HasSize (rootedKept n).V (2 ^ n) := by
  obtain ⟨e⟩ := theorem_A n
  obtain ⟨l, ⟨d, all⟩, len⟩ := binomial_size n
  refine ⟨l.map e.inv.f, ⟨pairwise_map_of_inj e.inv.inj d, fun x => ?_⟩, by simpa using len⟩
  exact List.mem_map.mpr ⟨e.to.f x, all _, e.inv_to x⟩

/-! ## Theorem B: rootless, arrows kept, gives Catalan numbers -/

/-- `h v` is the length of the longest path ending at `v`, and walks start
everywhere. -/
structure Heights (G : Graph) (h : G.V → Nat) : Prop where
  start : ∀ v, G.start v
  adj : ∀ u v, G.adj u v → h u < h v
  pred : ∀ v m, h v = m + 1 → ∃ u, G.adj u v ∧ h u = m

theorem Heights.isPath {G h} (H : Heights G h) {l} (p : G.IsPath l) :
    ∀ v t, l = v :: t → t.length ≤ h v ∧ ∀ x ∈ t, h x < h v := by
  induction p with
  | start => intro v t e; cases e; simp
  | step _ a _ ih =>
    intro v t e
    cases e
    obtain ⟨len, below⟩ := ih _ _ rfl
    have := H.adj _ _ a
    refine ⟨by simp; omega, fun x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact this
    · exact Nat.lt_trans (below x hx) this

/-- D(v) = {0, …, h v}. -/
theorem Heights.hasPath_iff {G h} (H : Heights G h) (v d) : G.HasPath v d ↔ d ≤ h v := by
  constructor
  · rintro ⟨l, p, rfl⟩
    exact (H.isPath p _ _ rfl).1
  · induction d generalizing v with
    | zero => intro _; exact .zero (H.start v)
    | succ d ih =>
      intro hd
      obtain ⟨u, a, hu⟩ := H.pred v (h v - 1) (by omega)
      obtain ⟨l, p, len⟩ := ih u (by omega)
      refine ⟨u :: l, .step p a ?_, by simp [len]⟩
      intro mem
      have := H.adj _ _ a
      rcases List.mem_cons.mp mem with e | mem
      · rw [e] at this; omega
      · have := (H.isPath p _ _ rfl).2 v mem; omega

theorem Heights.node_iff {G h} (H : Heights G h) (v d) : G.Node v d ↔ d < h v + 2 := by
  constructor
  · rintro (⟨rfl, _⟩ | ⟨u, m, rfl, p, n⟩)
    · omega
    · rw [H.hasPath_iff] at p
      rcases n with rfl | a
      · omega
      · have := H.adj _ _ a; omega
  · intro hd
    cases d with
    | zero => exact Or.inl ⟨rfl, H.start v⟩
    | succ d =>
      exact Or.inr ⟨v, d, rfl, (H.hasPath_iff _ _).mpr (by omega), Or.inl rfl⟩

/-- Whatever `G` is, in rootless U(G) the height of a node is its depth. -/
theorem heights_unfold (G : Graph) : Heights G.unfold.everywhere fun a => a.val.2 where
  start _ := trivial
  adj a b := fun (e : G.unfold.adj a b) => by have := e.1; omega
  pred := by
    intro ⟨⟨v, d⟩, hv⟩ m (e : d = m + 1)
    rcases hv with ⟨z, _⟩ | ⟨u, k, ek, p, n⟩
    · omega
    · have : k = m := by omega
      subst this
      exact ⟨⟨(u, k), p.node⟩, ⟨e, p, n⟩, rfl⟩

/-- The succession rule: a node of height `k` has children of heights
`0, 1, …, k+1`. -/
def children (k : Nat) : List Nat := List.range (k + 2)

/-- Generation `n` of the generating tree, starting from the heights `l`. -/
def generation : Nat → List Nat → List Nat
  | 0, l => l
  | n + 1, l => generation n (l.flatMap children)

theorem generation_succ (n l) : generation (n + 1) l = (generation n l).flatMap children := by
  induction n generalizing l with
  | zero => rfl
  | succ n ih => exact ih (l.flatMap children)

/-- The number of descendants, `n` generations on, of a node of height `k`. -/
def desc : Nat → Nat → Nat
  | 0, _ => 1
  | n + 1, k => ((List.range (k + 2)).map (desc n)).sum

theorem length_generation (n l) : (generation n l).length = (l.map (desc n)).sum := by
  induction n generalizing l with
  | zero => induction l <;> simp_all [generation, desc, Nat.add_comm]
  | succ n ih =>
    rw [generation, ih]
    induction l with
    | nil => rfl
    | cons a l ihl =>
      simp only [List.flatMap_cons, List.map_append, List.sum_append, List.map_cons,
        List.sum_cons, ihl]
      rfl

theorem desc_zero_right (n) : desc (n + 1) 0 = desc n 0 + desc n 1 := by
  simp [desc, List.range_succ]

theorem desc_succ_right (n k) : desc (n + 1) (k + 1) = desc (n + 1) k + desc n (k + 2) := by
  simp only [desc, List.range_succ (n := k + 2), List.map_append, List.sum_append,
    List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero]

/-- `∑_{i ≤ n} a i * b (n - i)`. -/
def conv (a b : Nat → Nat) (n : Nat) : Nat :=
  ((List.range (n + 1)).map fun i => a i * b (n - i)).sum

theorem sum_map_add (l : List Nat) (f g : Nat → Nat) :
    (l.map fun i => f i + g i).sum = (l.map f).sum + (l.map g).sum := by
  induction l with
  | nil => rfl
  | cons a l ih => simp only [List.map_cons, List.sum_cons, ih]; omega

theorem conv_last (a b : Nat → Nat) (n) :
    conv a b (n + 1) = ((List.range (n + 1)).map fun i => a i * b (n - i + 1)).sum
      + a (n + 1) * b 0 := by
  unfold conv
  rw [List.range_succ, List.map_append, List.sum_append]
  simp only [List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero,
    Nat.sub_self]
  congr 2
  apply List.map_congr_left
  intro i hi
  have := List.mem_range.mp hi
  rw [show n + 1 - i = n - i + 1 by omega]

/-- The key identity, F₀ · F_k = F_{k+2} for the series F_k = ∑ desc n k xⁿ. -/
theorem conv_desc (n k) : conv (desc · 0) (desc · k) n = desc n (k + 2) := by
  induction n generalizing k with
  | zero => rfl
  | succ n ih =>
    induction k with
    | zero =>
      rw [conv_last]
      simp only [desc_zero_right (n - _), Nat.mul_add, sum_map_add]
      change conv (desc · 0) (desc · 0) n + conv (desc · 0) (desc · 1) n
        + desc (n + 1) 0 * 1 = _
      rw [ih, ih, desc_succ_right n 1, desc_succ_right n 0]
      omega
    | succ k ihk =>
      rw [conv_last] at ihk ⊢
      simp only [desc_succ_right (n - _), Nat.mul_add, sum_map_add]
      change _ + conv (desc · 0) (desc · (k + 2)) n + desc (n + 1) 0 * 1 = _
      rw [ih, desc_succ_right n (k + 2)]
      have z : ∀ j, desc 0 j = 1 := fun _ => rfl
      rw [z] at ihk
      omega

/-- Catalan numbers: C₀ = 1, C_{n+1} = ∑_{i ≤ n} C_i C_{n-i}. -/
def catalan : Nat → Nat
  | 0 => 1
  | n + 1 => ((List.finRange (n + 1)).map fun i => catalan i.val * catalan (n - i.val)).sum
  decreasing_by all_goals omega

#guard (List.range 9).map catalan == [1, 1, 2, 5, 14, 42, 132, 429, 1430]

theorem catalan_succ (n) : catalan (n + 1) = conv catalan catalan n := by
  rw [catalan, conv]
  congr 1
  apply List.ext_getElem <;> simp

theorem desc_eq_catalan (n) : desc n 0 = catalan (n + 1) := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    match n, ih with
    | 0, _ => simp [desc, catalan_succ, conv, catalan]
    | 1, ih =>
      rw [catalan_succ]
      simp [conv, List.range_succ, ← ih 0 (by omega), desc, catalan]
    | n + 2, ih =>
      have recur : desc (n + 2) 0 = 2 * desc (n + 1) 0 + conv (desc · 0) (desc · 0) n := by
        rw [desc_zero_right (n + 1), conv_desc, desc_succ_right n 0]; omega
      have split : conv catalan catalan (n + 2) =
          2 * catalan (n + 2) + conv (fun i => catalan (i + 1)) (fun i => catalan (i + 1)) n := by
        have inner : (List.range (n + 1)).map
              ((fun i => catalan i * catalan (n + 1 - i + 1)) ∘ Nat.succ)
            = (List.range (n + 1)).map fun i => catalan (i + 1) * catalan (n - i + 1) := by
          apply List.map_congr_left
          intro i hi
          have := List.mem_range.mp hi
          simp only [Function.comp, Nat.succ_eq_add_one]
          rw [show n + 1 - (i + 1) + 1 = n - i + 1 by omega]
        have c0 : catalan 0 = 1 := by simp [catalan]
        rw [conv_last, List.range_succ_eq_map (n := n + 1)]
        simp only [List.map_cons, List.sum_cons, List.map_map]
        rw [inner, c0]
        unfold conv
        simp only [Nat.sub_zero, Nat.one_mul, Nat.mul_one]
        rw [show n + 1 + 1 = n + 2 from rfl]
        omega
      have same : conv (desc · 0) (desc · 0) n
          = conv (fun i => catalan (i + 1)) (fun i => catalan (i + 1)) n := by
        unfold conv
        congr 1
        apply List.map_congr_left
        intro i hi
        have := List.mem_range.mp hi
        simp only [ih i (by omega), ih (n - i) (by omega)]
      rw [recur, ih (n + 1) (by omega), same, catalan_succ (n + 2), split]

theorem map_depth_pmap {α : Type} {P : α → Nat → Prop} {Q : Nat → Prop} (v : α)
    (f : ∀ d, Q d → P v d) (l : List Nat) (H : ∀ d ∈ l, Q d) :
    (l.pmap (fun d hd => (⟨(v, d), f d hd⟩ : { p : α × Nat // P p.1 p.2 })) H).map
      (·.val.2) = l := by
  induction l with
  | nil => rfl
  | cons a l ih => exact congrArg (a :: ·) (ih _)

/-- The listing of rootless U(G) over a listing of `G`. -/
theorem Heights.listing {G h} (H : Heights G h) {l : List G.V} (L : Lists l) :
    ∃ l' : List G.unfold.V, Lists l' ∧ l'.map (·.val.2) = (l.map h).flatMap children := by
  let col : G.V → List G.unfold.V := fun v =>
    (children (h v)).pmap (fun d hd => ⟨(v, d), (H.node_iff v d).mpr (List.mem_range.mp hd)⟩)
      (fun _ hd => hd)
  refine ⟨l.flatMap col, ⟨List.pairwise_flatMap.mpr ⟨?_, ?_⟩, ?_⟩, ?_⟩
  · intro v _
    refine List.Pairwise.pmap (R := (· ≠ ·)) List.nodup_range _ ?_
    intro a _ b _ ne e
    exact ne (Prod.mk.inj (congrArg Subtype.val e)).2
  · refine L.1.imp ?_
    intro v w ne x hx y hy e
    obtain ⟨_, _, rfl⟩ := List.mem_pmap.mp hx
    obtain ⟨_, _, rfl⟩ := List.mem_pmap.mp hy
    exact ne (Prod.mk.inj (congrArg Subtype.val e)).1
  · intro ⟨⟨v, d⟩, hv⟩
    exact List.mem_flatMap.mpr ⟨v, L.2 v,
      List.mem_pmap.mpr ⟨d, List.mem_range.mpr ((H.node_iff v d).mp hv), rfl⟩⟩
  · rw [List.map_flatMap, List.flatMap_map]
    congr 1
    funext v
    exact map_depth_pmap v _ _ _

/-- **Theorem B**, in full: the heights of G_k are generation k of the
generating tree with rule `k ↦ 0, 1, …, k+1`, one vertex per tree node. -/
theorem theorem_B (n) : ∃ (h : (rootlessKept n).V → Nat) (l : List (rootlessKept n).V),
    Heights (rootlessKept n) h ∧ Lists l ∧ l.map h = generation n [0] := by
  induction n with
  | zero =>
    refine ⟨fun _ => 0, [()], ⟨fun _ => trivial, fun _ _ a => a.elim, fun _ _ e => ?_⟩,
      ⟨show [()].Nodup by simp, fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩
    omega
  | succ n ih =>
    obtain ⟨h, l, H, L, e⟩ := ih
    obtain ⟨l', L', e'⟩ := H.listing L
    exact ⟨_, l', heights_unfold _, L', by rw [generation_succ, ← e]; exact e'⟩

/-- |G_k| is the k-th Catalan number. -/
theorem theorem_B_size (n) : HasSize (rootlessKept n).V (catalan (n + 1)) := by
  obtain ⟨h, l, _, L, e⟩ := theorem_B n
  refine ⟨l, L, ?_⟩
  have := congrArg List.length e
  rw [List.length_map, length_generation] at this
  simpa [desc_eq_catalan] using this

/-! ## Theorem C: rootless, arrows forgotten, the snake -/

/-- Column and row of step `m` of a snake with columns of height `h + 1`. -/
def pos (h : Nat) : Nat → Nat × Nat
  | 0 => (0, 0)
  | m + 1 => if (pos h m).2 < h then ((pos h m).1, (pos h m).2 + 1) else ((pos h m).1 + 1, 0)

theorem pos_spec (h m) : (pos h m).1 * (h + 1) + (pos h m).2 = m ∧ (pos h m).2 ≤ h := by
  induction m with
  | zero => simp [pos]
  | succ m ih =>
    rw [pos]
    split
    · simp only; omega
    · simp only [Nat.add_mul, Nat.one_mul]; omega

/-- The snake in the strip: (column, depth). It climbs column 0 from depth 0 to
`h + 1`, comes down column 1 from `h` to 0, climbs column 2 from 1 to `h + 1`,
and so on. -/
def snake (h : Nat) : Nat → Nat × Nat
  | 0 => (0, 0)
  | m + 1 => ((pos h m).1, if (pos h m).1 % 2 = 0 then (pos h m).2 + 1 else h - (pos h m).2)

theorem snake_depth (h m) : (snake h m).2 ≤ h + 1 := by
  cases m with
  | zero => simp [snake]
  | succ m =>
    have := (pos_spec h m).2
    simp only [snake]; split <;> omega

theorem snake_column (h L m) (hm : m ≤ (L + 1) * (h + 1)) : (snake h m).1 ≤ L := by
  cases m with
  | zero => simp [snake]
  | succ m =>
    have := (pos_spec h m).1
    have : (pos h m).1 * (h + 1) < (L + 1) * (h + 1) := by omega
    have := Nat.lt_of_mul_lt_mul_right this
    simp only [snake]; omega

theorem snake_inj (h i j) (e : snake h i = snake h j) : i = j := by
  have down : ∀ m, snake h (m + 1) ≠ (0, 0) := by
    intro m e
    simp only [snake, Prod.mk.injEq] at e
    obtain ⟨c, d⟩ := e
    simp [c] at d
  cases i with
  | zero =>
    cases j with
    | zero => rfl
    | succ j => exact absurd e.symm (down j)
  | succ i =>
    cases j with
    | zero => exact absurd e (down i)
    | succ j =>
      simp only [snake, Prod.mk.injEq] at e
      obtain ⟨c, d⟩ := e
      have a := pos_spec h i
      have b := pos_spec h j
      rw [c] at d a
      have : (pos h i).2 = (pos h j).2 := by split at d <;> omega
      omega

/-- Consecutive cells of the snake are one row and at most one column apart. -/
theorem snake_step (h m) :
    ((snake h (m + 1)).1 = (snake h m).1 ∨ (snake h (m + 1)).1 = (snake h m).1 + 1) ∧
    ((snake h (m + 1)).2 = (snake h m).2 + 1 ∨ (snake h m).2 = (snake h (m + 1)).2 + 1) := by
  cases m with
  | zero => simp [snake, pos]
  | succ m =>
    have := (pos_spec h m).2
    simp only [snake, pos]
    by_cases c : (pos h m).2 < h <;> simp only [c, ite_true, ite_false]
    · refine ⟨Or.inl trivial, ?_⟩
      split <;> omega
    · refine ⟨Or.inr trivial, ?_⟩
      by_cases p : (pos h m).1 % 2 = 0
      · have q : ¬ ((pos h m).1 + 1) % 2 = 0 := by omega
        simp only [p, q, ite_true, ite_false]; omega
      · have q : ((pos h m).1 + 1) % 2 = 0 := by omega
        simp only [p, q, ite_true, ite_false]; omega

/-- **Theorem C**: if walks start everywhere, arrows go both ways and `G` has a
path of length `L`, then U(G), arrows forgotten, has a path of length
`(L+1)(⌊L/2⌋+1)`. -/
theorem theorem_C {G : Graph} (all : ∀ v, G.start v) (symm : ∀ u v, G.adj u v → G.adj v u)
    {v L} (p : G.HasPath v L) :
    ∃ w, G.unfold.forget.everywhere.HasPath w ((L + 1) * (L / 2 + 1)) := by
  -- the path as a sequence `q 0, …, q L`
  have seq : ∀ (l : List G.V), G.IsPath l → ∀ i (hi : i + 1 < l.length),
      G.adj (l[i]'(by omega)) (l[i + 1]) := by
    intro l p
    induction p with
    | start => intro i hi; simp at hi
    | step _ a _ ih =>
      intro i hi
      cases i with
      | zero => exact symm _ _ a
      | succ i => exact ih i (by simpa using hi)
  obtain ⟨l, p, len⟩ := p
  have hl : (v :: l).length = L + 1 := by simp [len]
  let q : Nat → G.V := fun i => (v :: l)[i]?.getD v
  have qe : ∀ i (hi : i ≤ L), q i = (v :: l)[i]'(by omega) := by
    intro i hi
    simp only [q]
    rw [List.getElem?_eq_getElem (by omega)]
    rfl
  have qadj : ∀ i, i < L → G.adj (q i) (q (i + 1)) := by
    intro i hi
    rw [qe i (by omega), qe (i + 1) (by omega)]
    exact seq _ p i (by omega)
  have qinj : ∀ i j, i ≤ L → j ≤ L → q i = q j → i = j := by
    intro i j hi hj e
    rw [qe i hi, qe j hj] at e
    exact (List.getElem_inj p.nodup).mp e
  -- every vertex of the path ends paths of every length up to ⌊L/2⌋
  have low : ∀ i d, i ≤ L → d ≤ L / 2 → G.HasPath (q i) d := by
    intro i d hi hd
    by_cases h : d ≤ i
    · have := hasPath_of_seq (G := G) (fun j => q (i - d + j)) d (all _)
        (fun j hj => by
          have e : i - d + (j + 1) = i - d + j + 1 := by omega
          rw [e]; exact qadj _ (by omega))
        (fun a b ha hb e => by have := qinj _ _ (by omega) (by omega) e; omega)
      simpa [show i - d + d = i by omega] using this
    · have := hasPath_of_seq (G := G) (fun j => q (i + d - j)) d (all _)
        (fun j hj => by
          have e : i + d - j = i + d - (j + 1) + 1 := by omega
          rw [e]; exact symm _ _ (qadj _ (by omega)))
        (fun a b ha hb e => by have := qinj _ _ (by omega) (by omega) e; omega)
      simpa [show i + d - d = i by omega] using this
  -- so the strip of depths 0 … ⌊L/2⌋+1 over the path lies in U(G)
  have node : ∀ i d, i ≤ L → d ≤ L / 2 + 1 → G.Node (q i) d := by
    intro i d hi hd
    by_cases h : d ≤ L / 2
    · exact (low i d hi h).node
    · exact Or.inr ⟨q i, L / 2, by omega, low i _ hi (Nat.le_refl _), Or.inl rfl⟩
  have edge : ∀ i j d, i ≤ L → j ≤ L → d ≤ L / 2 → (j = i ∨ j = i + 1 ∨ i = j + 1) →
      ∀ x y : G.unfold.V, x.val = (q i, d) → y.val = (q j, d + 1) → G.unfold.adj x y := by
    intro i j d hi hj hd near x y ex ey
    refine ⟨by rw [ex, ey], by rw [ex]; exact low i d hi hd, ?_⟩
    rw [ex, ey]
    rcases near with rfl | rfl | rfl
    · exact Or.inl rfl
    · exact Or.inr (qadj i (by omega))
    · exact Or.inr (symm _ _ (qadj j (by omega)))
  -- walk the snake
  let M := (L + 1) * (L / 2 + 1)
  let s := snake (L / 2)
  have col : ∀ m, m ≤ M → (s m).1 ≤ L := fun m hm => snake_column _ _ _ hm
  have inStrip : ∀ m, G.Node (q (s (min m M)).1) (s (min m M)).2 :=
    fun m => node _ _ (col _ (Nat.min_le_right _ _)) (snake_depth _ _)
  let cell : Nat → G.unfold.forget.everywhere.V := fun m => ⟨(_, _), inStrip m⟩
  refine ⟨cell M, hasPath_of_seq cell M trivial ?_ ?_⟩
  · intro m hm
    have e0 : (cell m).val = (q (s m).1, (s m).2) := by
      simp only [cell, Nat.min_eq_left (Nat.le_of_lt hm)]
      rfl
    have e1 : (cell (m + 1)).val = (q (s (m + 1)).1, (s (m + 1)).2) := by
      simp only [cell, Nat.min_eq_left (Nat.succ_le_of_lt hm)]
      rfl
    have c0 := col m (by omega)
    have c1 := col (m + 1) (by omega)
    have d0 : (s m).2 ≤ L / 2 + 1 := snake_depth _ _
    have d1 : (s (m + 1)).2 ≤ L / 2 + 1 := snake_depth _ _
    obtain ⟨hc, hd⟩ := snake_step (L / 2) m
    change (s (m + 1)).1 = (s m).1 ∨ (s (m + 1)).1 = (s m).1 + 1 at hc
    change (s (m + 1)).2 = (s m).2 + 1 ∨ (s m).2 = (s (m + 1)).2 + 1 at hd
    rcases hd with hd | hd
    · exact Or.inl (edge _ _ (s m).2 c0 c1 (by omega) (by omega) _ _ e0 (hd ▸ e1))
    · exact Or.inr (edge _ _ (s (m + 1)).2 c1 c0 (by omega) (by omega) _ _ e1 (hd ▸ e0))
  · intro a b ha hb e
    have e' := congrArg Subtype.val e
    simp only [cell, Nat.min_eq_left ha, Nat.min_eq_left hb, Prod.mk.injEq] at e'
    exact snake_inj _ _ _ (Prod.ext (qinj _ _ (col a ha) (col b hb) e'.1) e'.2)

/-! ### Corollary: doubly exponential growth -/

theorem rootlessForgot_start : ∀ n v, (rootlessForgot n).start v
  | 0, _ => trivial
  | _ + 1, _ => trivial

theorem rootlessForgot_symm : ∀ n u v, (rootlessForgot n).adj u v → (rootlessForgot n).adj v u
  | 0, _, _, h => h.elim
  | _ + 1, _, _, h => Or.symm h

/-- G₃ has a path of length 4. -/
theorem path_four : ∃ v, (rootlessForgot 2).HasPath v 4 := by
  -- two adjacent vertices `a`, `b` of G₂
  have z : point.HasPath () 0 := .zero trivial
  let a : (rootlessForgot 1).V := ⟨((), 0), z.node⟩
  let b : (rootlessForgot 1).V := ⟨((), 1), Or.inr ⟨(), 0, rfl, z, Or.inl rfl⟩⟩
  have ab : (rootlessForgot 1).adj a b := Or.inl ⟨rfl, z, Or.inl rfl⟩
  have ba := rootlessForgot_symm 1 _ _ ab
  have ne : a ≠ b := fun e => Nat.zero_ne_one (Prod.mk.inj (congrArg Subtype.val e)).2
  have p0 : ∀ x, (rootlessForgot 1).HasPath x 0 := fun x => .zero trivial
  have p1 : ∀ x y, x ≠ y → (rootlessForgot 1).adj x y → (rootlessForgot 1).HasPath y 1 :=
    fun x y ne h => ⟨[x], .step (.start trivial) h (by simpa using Ne.symm ne), rfl⟩
  let G := rootlessForgot 1
  let n (x : G.V) (d : Nat) (h : G.Node x d) : (rootlessForgot 2).V := ⟨(x, d), h⟩
  have up : ∀ x y d (hx : G.Node x d) (hy : G.Node y (d + 1)), G.HasPath x d → G.Next x y →
      (rootlessForgot 2).adj (n x d hx) (n y (d + 1) hy) ∧
      (rootlessForgot 2).adj (n y (d + 1) hy) (n x d hx) :=
    fun _ _ _ _ _ p s => ⟨Or.inl ⟨rfl, p, s⟩, Or.inr ⟨rfl, p, s⟩⟩
  have a1 := p1 _ _ (Ne.symm ne) ba
  have n0 : G.Node a 0 := (p0 a).node
  have n1 : G.Node a 1 := a1.node
  have n2 : G.Node a 2 := Or.inr ⟨a, 1, rfl, a1, Or.inl rfl⟩
  have m1 : G.Node b 1 := (p1 _ _ ne ab).node
  have m0 : G.Node b 0 := (p0 b).node
  let q : Nat → (rootlessForgot 2).V
    | 0 => n a 0 n0
    | 1 => n a 1 n1
    | 2 => n a 2 n2
    | 3 => n b 1 m1
    | _ => n b 0 m0
  refine ⟨q 4, hasPath_of_seq q 4 trivial ?_ ?_⟩
  · intro i hi
    match i, hi with
    | 0, _ => exact (up a a 0 n0 n1 (p0 a) (Or.inl rfl)).1
    | 1, _ => exact (up a a 1 n1 n2 a1 (Or.inl rfl)).1
    | 2, _ => exact (up b a 1 m1 n2 (p1 _ _ ne ab) (Or.inr ba)).2
    | 3, _ => exact (up b b 0 m0 m1 (p0 b) (Or.inl rfl)).2
  · intro i j hi hj e
    have key : ∀ k, k ≤ 4 → (q k).val = if k ≤ 2 then (a, k) else (b, 4 - k) := by
      intro k hk
      match k, hk with
      | 0, _ | 1, _ | 2, _ | 3, _ | 4, _ => rfl
    have e' := congrArg Subtype.val e
    rw [key i hi, key j hj] at e'
    split at e' <;> split at e' <;> have e'' := Prod.mk.inj e'
    · exact e''.2
    · exact absurd e''.1 ne
    · exact absurd e''.1.symm ne
    · have := e''.2; omega

/-- G_{m+3} has a path of length at least 2^(2^m + 1). -/
theorem long_path (m) : ∃ v d, (rootlessForgot (m + 2)).HasPath v d ∧ 2 ^ (2 ^ m + 1) ≤ d := by
  induction m with
  | zero =>
    obtain ⟨v, p⟩ := path_four
    exact ⟨v, 4, p, by decide⟩
  | succ m ih =>
    obtain ⟨v, d, p, hd⟩ := ih
    obtain ⟨w, q⟩ := theorem_C (rootlessForgot_start _) (rootlessForgot_symm _) p
    refine ⟨w, _, q, ?_⟩
    have e : 2 ^ (2 ^ (m + 1) + 1) = 2 ^ (2 ^ m + 1) * 2 ^ (2 ^ m) := by
      rw [← Nat.pow_add, Nat.pow_succ 2 m]; congr 1; omega
    have half : 2 ^ (2 ^ m) ≤ d / 2 := by rw [Nat.pow_succ] at hd; omega
    rw [e]
    exact Nat.mul_le_mul (by omega) (by omega)

/-- A path of length `d` has `d + 1` distinct vertices. -/
theorem lt_size_of_hasPath {G : Graph} {v d n} (p : G.HasPath v d) (s : HasSize G.V n) : d < n := by
  obtain ⟨l, p, rfl⟩ := p
  obtain ⟨all, ⟨_, mem⟩, rfl⟩ := s
  exact length_le_of_nodup p.nodup mem

/-- U(G) of a graph with `n` vertices is finite, with at most `n (n + 1)` nodes. -/
theorem unfold_size {G : Graph} {n} (s : HasSize G.V n) :
    ∃ N, HasSize G.unfold.V N ∧ N ≤ n * (n + 1) := by
  classical
  have depth : ∀ v d, G.Node v d → d < n + 1 := by
    rintro v d (⟨rfl, _⟩ | ⟨u, m, rfl, p, _⟩)
    · omega
    · have := lt_size_of_hasPath p s; omega
  obtain ⟨l, ⟨dl, all⟩, len⟩ := s
  let col : G.V → List G.unfold.V := fun v =>
    (List.range (n + 1)).filterMap fun d =>
      if h : G.Node v d then some ⟨(v, d), h⟩ else none
  have mem : ∀ v x, x ∈ col v → x.val.1 = v := by
    intro v x hx
    obtain ⟨d, _, e⟩ := List.mem_filterMap.mp hx
    split at e
    · cases e; rfl
    · cases e
  refine ⟨_, ⟨l.flatMap col, ⟨List.pairwise_flatMap.mpr ⟨?_, ?_⟩, ?_⟩, rfl⟩, ?_⟩
  · intro v _
    refine List.Pairwise.filterMap _ ?_ (List.nodup_range (n := n + 1))
    intro a b ne x hx y hy e
    split at hx <;> cases hx
    split at hy <;> cases hy
    exact ne (Prod.mk.inj (congrArg Subtype.val e)).2
  · refine dl.imp ?_
    intro v w ne x hx y hy e
    exact ne (by rw [← mem v x hx, ← mem w y hy, e])
  · intro ⟨⟨v, d⟩, h⟩
    refine List.mem_flatMap.mpr ⟨v, all v, List.mem_filterMap.mpr ⟨d, ?_, by simp [h]⟩⟩
    exact List.mem_range.mpr (depth v d h)
  · have : ∀ l : List G.V, (l.flatMap col).length ≤ l.length * (n + 1) := by
      intro l
      induction l with
      | nil => simp
      | cons a l ih =>
        have : (col a).length ≤ n + 1 :=
          Nat.le_trans (List.length_filterMap_le _ _) (by simp)
        simp only [List.flatMap_cons, List.length_append, List.length_cons, Nat.add_mul]
        omega
    exact len ▸ this l

theorem size_upper (n) : ∃ N, HasSize (rootlessForgot n).V N ∧ N + 1 ≤ 2 ^ 2 ^ n := by
  induction n with
  | zero =>
    exact ⟨1, ⟨[()], ⟨show [()].Nodup by simp, fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩,
      by decide⟩
  | succ n ih =>
    obtain ⟨N, s, h⟩ := ih
    obtain ⟨N', s', h'⟩ := unfold_size s
    refine ⟨N', s', ?_⟩
    have sq : 2 ^ 2 ^ (n + 1) = 2 ^ 2 ^ n * 2 ^ 2 ^ n := by
      rw [← Nat.pow_add, Nat.pow_succ 2 n]; congr 1; omega
    have expand : (N + 1) * (N + 1) = N * (N + 1) + (N + 1) := by
      rw [Nat.add_mul, Nat.one_mul]
    have := Nat.mul_le_mul h h
    omega

/-- **Corollary**: doubly exponential growth. For k = m + 3 ≥ 3,
2^(2^(k-3) + 1) < |G_k| < 2^(2^(k-1)). -/
theorem theorem_C_growth (m) : ∃ N, HasSize (rootlessForgot (m + 2)).V N ∧
    2 ^ (2 ^ m + 1) < N ∧ N < 2 ^ 2 ^ (m + 2) := by
  obtain ⟨N, s, h⟩ := size_upper (m + 2)
  obtain ⟨v, d, p, hd⟩ := long_path m
  exact ⟨N, s, Nat.lt_of_le_of_lt hd (lt_size_of_hasPath p s), by omega⟩

/-- The rooted rule of the plan has at least 2^(k-1) nodes (along 0^ω). -/
theorem rootedForgot_lower (n N) (s : HasSize (rootedForgot n).V N) : 2 ^ n ≤ N := by
  obtain ⟨φ⟩ := rootedKept_le_rootedForgot n
  exact φ.size_le (theorem_A_size n) s

end Unfolding
