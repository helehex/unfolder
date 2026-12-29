import Unfolding.Criterion

/-!
Unfolding without stays (`docs/other-rules/no-stay.md`): a walk must move at every step.

`unfoldS` has the edges (u, d) → (w, d+1) with d a path length of u and w a
neighbour of u. `NoStay k G` says that `G` is G'_{k+1}: k unfoldings, about any
roots, of the graph with one edge.

The main result is `theorem_G`: every such history contains L(80x, 16x) with
x = 2^(2^j) in G'_{4130+j}. It needs no computer search.
-/

namespace Unfolding
namespace Graph

/-! ## The rule -/

/-- A walk of length `d` that moves at every step ends at `v`. -/
def NodeS (G : Graph) (v : G.V) (d : Nat) : Prop :=
  (d = 0 ∧ G.start v) ∨ ∃ u m, d = m + 1 ∧ G.HasPath u m ∧ G.adj u v

/-- U'(G). -/
def unfoldS (G : Graph) : Graph where
  V := { p : G.V × Nat // G.NodeS p.1 p.2 }
  adj a b := b.val.2 = a.val.2 + 1 ∧ G.HasPath a.val.1 a.val.2 ∧ G.adj a.val.1 b.val.1
  start a := a.val.2 = 0

/-- One step: unfold about `r` without stays, then forget the arrows. -/
def growS (G : Graph) (r : G.V) : Graph := (G.at_ r).unfoldS.forget

theorem HasPath.nodeS {G : Graph} {v d} (h : G.HasPath v d) : G.NodeS v d := by
  obtain ⟨l, p, rfl⟩ := h
  cases p with
  | start s => exact Or.inl ⟨rfl, s⟩
  | step p a _ => exact Or.inr ⟨_, _, rfl, ⟨_, p, rfl⟩, a⟩

theorem NodeS.node {G : Graph} {v d} (h : G.NodeS v d) : G.Node v d :=
  h.imp id fun ⟨u, m, e, p, a⟩ => ⟨u, m, e, p, Or.inr a⟩

/-- G'_{k+1} sits inside the graph with stays about the same root. -/
def growS_sub (G : Graph) (r : G.V) : Sub (growS G r) (G.grow r) where
  f a := ⟨a.val, NodeS.node (G := G.at_ r) a.property⟩
  inj a b h := by
    have e : a.val = b.val := congrArg (fun x : (G.at_ r).unfold.V => x.val) h
    exact Subtype.ext e
  adj _ _ h := h.imp (fun h => ⟨h.1, h.2.1, Or.inr h.2.2⟩) (fun h => ⟨h.1, h.2.1, Or.inr h.2.2⟩)

/-- On a two-coloured graph, what the stay adds are leaves: a node of U(G, r)
that is not one of U'(G, r) is (v, m+1) with m a path length of v, and its only
neighbour is (v, m). -/
theorem stay_node_is_leaf {G : Graph} (s : Symm G) (two : TwoColoured G) (r : G.V)
    (a : (G.grow r).V) (no : ¬ (G.at_ r).NodeS a.val.1 a.val.2) :
    (∃ m, a.val.2 = m + 1 ∧ (G.at_ r).HasPath a.val.1 m) ∧
      ∀ b : (G.grow r).V, (G.grow r).adj a b → b.val.1 = a.val.1 ∧ b.val.2 + 1 = a.val.2 := by
  obtain ⟨c, col⟩ := two
  have par : ∀ v d, (G.at_ r).HasPath v d → (c v + d + c r) % 2 = 0 := by
    intro v d h
    have := path_parity col h
    omega
  have stay : ∃ m, a.val.2 = m + 1 ∧ (G.at_ r).HasPath a.val.1 m := by
    have ha := a.property
    rcases ha with h | ⟨u, m, e, p, n⟩
    · exact absurd (Or.inl h) no
    · rcases n with h | h
      · exact ⟨m, e, h ▸ p⟩
      · exact absurd (Or.inr ⟨u, m, e, p, h⟩) no
  refine ⟨stay, fun b h => ?_⟩
  obtain ⟨m, e, p⟩ := stay
  rcases h with ⟨h, q, _⟩ | ⟨h, q, n⟩
  · -- a path of length m + 1 to the same vertex would have the wrong parity
    have h1 := par _ _ p
    have h2 := par _ _ q
    omega
  · rcases n with n | n
    · exact ⟨n.symm, by omega⟩
    · have h1 := par _ _ p
      have h2 := par _ _ q
      have h3 := col _ _ n
      exact absurd (Or.inr ⟨b.val.1, b.val.2, h, q, n⟩) no

/-! ## Histories from one edge -/

/-- One edge. -/
def edge : Graph where
  V := Bool
  adj a b := a ≠ b
  start _ := False

inductive NoStay : Nat → Graph → Prop
  | edge : NoStay 0 edge
  | step {k G} (h : NoStay k G) (r : G.V) : NoStay (k + 1) (growS G r)

theorem growS_symm (G : Graph) (r : G.V) : Symm (growS G r) := fun _ _ h => Or.symm h

theorem growS_two (G : Graph) (r : G.V) : TwoColoured (growS G r) :=
  ⟨fun a => a.val.2, fun a b h => by rcases h with ⟨h, _⟩ | ⟨h, _⟩ <;> simp only <;> omega⟩

theorem growS_connected (G : Graph) (r : G.V) : ∀ u v : (growS G r).V, Walk (growS G r) u v := by
  have o : (G.at_ r).NodeS r 0 := Or.inl ⟨rfl, rfl⟩
  have down : ∀ d (x : (growS G r).V), x.val.2 = d → Walk (growS G r) ⟨(r, 0), o⟩ x := by
    intro d
    induction d with
    | zero =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = 0)
      subst he
      have hv' := hv
      rcases hv' with ⟨_, (h : v = r)⟩ | ⟨_, _, h, _⟩
      · have e : (⟨(v, 0), hv⟩ : (growS G r).V) = ⟨(r, 0), o⟩ := Subtype.ext (Prod.ext h rfl)
        rw [e]; exact .nil
      · omega
    | succ d ih =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = d + 1)
      subst he
      have hv' := hv
      rcases hv' with ⟨h, _⟩ | ⟨u, m, h, p, n⟩
      · omega
      · have : m = d := by omega
        subst this
        refine .cons (ih ⟨(u, m), p.nodeS⟩ rfl) ?_
        exact Or.inl ⟨rfl, p, n⟩
  intro u v
  exact ((down _ u rfl).symm (growS_symm G r)).trans (down _ v rfl)

theorem NoStay.symm {k G} : NoStay k G → Symm G
  | .edge => fun _ _ h => Ne.symm h
  | .step _ _ => growS_symm _ _

theorem NoStay.connected {k G} : NoStay k G → ∀ u v : G.V, Walk G u v
  | .edge => fun u v => by
    by_cases h : u = v
    · exact h ▸ .nil
    · exact .cons .nil h
  | .step _ _ => growS_connected _ _

theorem NoStay.two {k G} : NoStay k G → TwoColoured G
  | .edge => ⟨Bool.toNat, fun a b h => by
      cases a <;> cases b <;> first | rfl | exact absurd rfl h⟩
  | .step _ _ => growS_two _ _

/-! ## Distances -/

/-- Every vertex has a shortest path from `r`. -/
theorem shortest {G : Graph} (conn : ∀ u v : G.V, Walk G u v) (r v : G.V) :
    ∃ d, (G.at_ r).HasPath v d ∧ ∀ k, (G.at_ r).HasPath v k → d ≤ k := by
  have ⟨n, h⟩ := (conn r v).hasPath
  exact least _ n h

/-- A path never leaves the range of a potential that changes by at most one. -/
theorem path_rise {G : Graph} {r : G.V} (f : G.V → Nat) (lip : ∀ u v, G.adj u v → f v ≤ f u + 1)
    {v d} (h : (G.at_ r).HasPath v d) : f v ≤ f r + d := by
  obtain ⟨l, p, rfl⟩ := h
  generalize e : (v :: l : List (G.at_ r).V) = m at p
  induction p generalizing v l with
  | start s =>
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    have : v = r := s
    simp [this]
  | @step u w t p a new ih =>
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    have h1 := ih (v := u) (l := t) rfl
    have h2 := lip _ _ a
    simp only [List.length_cons]
    omega

/-- Along a path each step is an edge and no vertex comes twice. -/
theorem path_seq {G : Graph} {r v : G.V} {d} (h : (G.at_ r).HasPath v d) :
    ∃ x : Nat → G.V, x 0 = r ∧ x d = v ∧ (∀ i, i < d → G.adj (x i) (x (i + 1))) ∧
      (∀ i, i ≤ d → (G.at_ r).HasPath (x i) i) := by
  obtain ⟨l, p, rfl⟩ := h
  generalize e : (v :: l : List (G.at_ r).V) = m at p
  induction p generalizing v l with
  | start s =>
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    refine ⟨fun _ => v, s, rfl, fun i h => absurd h (Nat.not_lt_zero _), fun i h => ?_⟩
    have : i = 0 := Nat.le_zero.mp h
    subst this
    exact .zero (G := G.at_ r) s
  | @step u w t p a new ih =>
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    obtain ⟨x, x0, xd, adj, has⟩ := ih (v := u) (l := t) rfl
    refine ⟨fun i => if i ≤ t.length then x i else v, ?_, ?_, ?_, ?_⟩
    · simp [x0]
    · show (if t.length + 1 ≤ t.length then x (t.length + 1) else v) = v
      rw [if_neg (by omega)]
    · intro i hi
      simp only [List.length_cons] at hi
      by_cases h : i + 1 ≤ t.length
      · simp only [h, show i ≤ t.length by omega, ite_true]
        exact adj i (by omega)
      · have : i = t.length := by omega
        subst this
        simp only [Nat.le_refl, ite_true, h, ite_false, xd]
        exact a
    · intro i hi
      simp only [List.length_cons] at hi
      by_cases h : i ≤ t.length
      · simp only [h, ite_true]; exact has i h
      · have : i = t.length + 1 := by omega
        subst this
        simp only [h, ite_false]
        exact ⟨u :: t, .step p a new, rfl⟩

/-- Distances along a shortest path are 0, 1, 2, … -/
theorem geodesic {G : Graph} (conn : ∀ u v : G.V, Walk G u v) {r v : G.V} {d}
    (h : (G.at_ r).HasPath v d) (short : ∀ k, (G.at_ r).HasPath v k → d ≤ k) :
    ∃ x : Nat → G.V, x 0 = r ∧ (∀ i, i < d → G.adj (x i) (x (i + 1))) ∧
      (∀ i, i ≤ d → (G.at_ r).HasPath (x i) i) ∧
      (∀ i k, i ≤ d → (G.at_ r).HasPath (x i) k → i ≤ k) := by
  obtain ⟨x, x0, xd, adj, has⟩ := path_seq h
  refine ⟨x, x0, adj, has, fun i k hi p => ?_⟩
  -- a shorter way to x i would give a shorter way to v
  have onward : ∀ j, i + j ≤ d → ∃ k', k' ≤ k + j ∧ (G.at_ r).HasPath (x (i + j)) k' := by
    intro j
    induction j with
    | zero => intro _; exact ⟨k, Nat.le_refl _, p⟩
    | succ j ih =>
      intro hj
      obtain ⟨k', le, l, q, len⟩ := ih (by omega)
      have a := adj (i + j) (by omega)
      by_cases mem : x (i + j + 1) ∈ x (i + j) :: l
      · obtain ⟨s, t, e⟩ := List.append_of_mem mem
        have := IsPath.suffix (G := G.at_ r) (x := x (i + j + 1)) (t := t) _ q ⟨s, e.symm⟩
        have short : t.length ≤ l.length := by
          have h' : l.length + 1 = s.length + (t.length + 1) :=
            (congrArg List.length e).trans List.length_append
          omega
        exact ⟨t.length, by omega, t, this, rfl⟩
      · exact ⟨k' + 1, by omega, _ :: l, .step (G := G.at_ r) q a mem, by show l.length + 1 = k' + 1; omega⟩
  obtain ⟨k', le, q⟩ := onward (d - i) (by omega)
  have e : i + (d - i) = d := by omega
  rw [e, xd] at q
  have := short _ q
  omega

/-! ## Step 1: paths get longer -/

/-- `G` contains a path of `n` edges. -/
def HasLong (n : Nat) (G : Graph) : Prop :=
  ∃ x : Nat → G.V, (∀ i, i < n → G.adj (x i) (x (i + 1))) ∧
    ∀ i j, i ≤ n → j ≤ n → x i = x j → i = j

/-- From any root there is a path of at least half that length: go to the
middle of the long path and follow the longer half. -/
theorem long_from {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) {n}
    (h : HasLong n G) (r : G.V) : ∃ v d, n ≤ 2 * d ∧ (G.at_ r).HasPath v d := by
  obtain ⟨x, adj, inj⟩ := h
  obtain ⟨_, l, p, _⟩ := (conn r (x 0)).hasPath
  obtain ⟨z, t, ⟨j, hj, hz⟩, pz, away⟩ :=
    first_entry (G := G.at_ r) (fun v => ∃ i, i ≤ n ∧ x i = v) _ p
      ⟨x 0, List.mem_cons_self, 0, Nat.zero_le _, rfl⟩
  by_cases half : 2 * j ≤ n
  · have := hasPath_extend (G := G.at_ r) (t := t) (fun i => x (j + i)) (by simpa [hz] using pz)
      (n - j) (fun i hi => adj (j + i) (by omega))
      (fun a b ha hb e => by have := inj (j + a) (j + b) (by omega) (by omega) e; omega)
      (fun i _ hi m => away _ m ⟨j + i, by omega, rfl⟩)
    exact ⟨_, _, by omega, this⟩
  · have := hasPath_extend (G := G.at_ r) (t := t) (fun i => x (j - i)) (by simpa [hz] using pz)
      j (fun i hi => by
        have e : j - i = j - (i + 1) + 1 := by omega
        rw [e]; exact s _ _ (adj _ (by omega)))
      (fun a b ha hb e => by have := inj (j - a) (j - b) (by omega) (by omega) e; omega)
      (fun i _ hi m => away _ m ⟨j - i, by omega, rfl⟩)
    exact ⟨_, _, by omega, this⟩

/-- The copy of a long path, with one more step at an end that is not the root. -/
theorem long_grows {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v)
    (two : TwoColoured G) {n} (pos : 1 ≤ n) (h : HasLong n G) (r : G.V) :
    HasLong (n + 1) (growS G r) := by
  obtain ⟨c, col⟩ := two
  -- distances from r
  have dist : ∀ v, ∃ d, (G.at_ r).HasPath v d ∧ ∀ k, (G.at_ r).HasPath v k → d ≤ k :=
    shortest conn r
  let e : G.V → Nat := fun v => Classical.choose (dist v)
  have he : ∀ v, (G.at_ r).HasPath v (e v) := fun v => (Classical.choose_spec (dist v)).1
  have least_e : ∀ v k, (G.at_ r).HasPath v k → e v ≤ k := fun v =>
    (Classical.choose_spec (dist v)).2
  have near : ∀ u v, G.adj u v → e v = e u + 1 ∨ e u = e v + 1 := by
    intro u v a
    have one : ∀ u v, G.adj u v → e v ≤ e u + 1 := by
      intro u v a
      obtain ⟨x, _, adj, has, lo⟩ := geodesic conn (he u) (least_e u)
      obtain ⟨l, q, len⟩ := he u
      by_cases mem : v ∈ u :: l
      · obtain ⟨s', t, eq⟩ := List.append_of_mem mem
        have := IsPath.suffix (G := G.at_ r) (x := v) (t := t) _ q ⟨s', eq.symm⟩
        have := least_e v t.length ⟨t, this, rfl⟩
        have h' : l.length + 1 = s'.length + (t.length + 1) :=
          (congrArg List.length eq).trans List.length_append
        omega
      · exact least_e v _ ⟨u :: l, .step (G := G.at_ r) q a mem, by show l.length + 1 = e u + 1; omega⟩
    have h1 := one u v a
    have h2 := one v u (s _ _ a)
    have p1 := path_parity col (he u)
    have p2 := path_parity col (he v)
    have p3 := col _ _ a
    omega
  let copy : G.V → (growS G r).V := fun v => ⟨(v, e v), (he v).nodeS⟩
  have copy_adj : ∀ u v, G.adj u v → (growS G r).adj (copy u) (copy v) := by
    intro u v a
    rcases near u v a with h | h
    · exact Or.inl ⟨h, he u, a⟩
    · exact Or.inr ⟨h, he v, s _ _ a⟩
  have copy_inj : ∀ u v, copy u = copy v → u = v := fun u v h =>
    congrArg (fun z : (growS G r).V => z.val.1) h
  obtain ⟨x, adj, inj⟩ := h
  -- a path `y` with the same vertices whose start is not the root
  obtain ⟨y, yadj, yinj, y0⟩ : ∃ y : Nat → G.V, (∀ i, i < n → G.adj (y i) (y (i + 1))) ∧
      (∀ i j, i ≤ n → j ≤ n → y i = y j → i = j) ∧ y 0 ≠ r := by
    by_cases h : x 0 = r
    · refine ⟨fun i => x (n - i), fun i hi => ?_,
        fun i j hi hj h => by have := inj (n - i) (n - j) (by omega) (by omega) h; omega,
        fun h' => ?_⟩
      · have e : n - i = n - (i + 1) + 1 := by omega
        show G.adj (x (n - i)) (x (n - (i + 1)))
        rw [e]; exact s _ _ (adj _ (by omega))
      · have := inj (n - 0) 0 (by omega) (by omega) (h'.trans h.symm)
        omega
    · exact ⟨x, adj, inj, h⟩
  -- the nearer neighbour `p` of the start, seen two steps later
  obtain ⟨d, hd⟩ : ∃ d, e (y 0) = d + 1 := by
    have ne : e (y 0) ≠ 0 := by
      intro h
      have q := he (y 0)
      rw [h] at q
      obtain ⟨l, q, len⟩ := q
      have : l = [] := List.length_eq_zero_iff.mp len
      subst this
      cases q with
      | start st => exact y0 st
    exact ⟨e (y 0) - 1, by omega⟩
  obtain ⟨w, w0, wd, wadj, whas⟩ := path_seq (he (y 0))
  let p := w d
  have pa : G.adj p (y 0) := by
    have := wadj d (by omega)
    rw [← hd, wd] at this
    exact this
  have pe : e p = d := by
    have h1 := least_e p d (whas d (by omega))
    have h2 := near p (y 0) pa
    omega
  have node : (G.at_ r).NodeS p (d + 2) :=
    Or.inr ⟨y 0, d + 1, rfl, hd ▸ he (y 0), s _ _ pa⟩
  let tip : (growS G r).V := ⟨(p, d + 2), node⟩
  have tip_adj : (growS G r).adj tip (copy (y 0)) := by
    refine Or.inr ⟨?_, he (y 0), s _ _ pa⟩
    show d + 2 = e (y 0) + 1
    omega
  have tip_new : ∀ v, copy v ≠ tip := by
    intro v h
    have h1 : v = p := congrArg (fun z : (growS G r).V => z.val.1) h
    have h2 : e v = d + 2 := congrArg (fun z : (growS G r).V => z.val.2) h
    rw [h1, pe] at h2
    omega
  refine ⟨fun i => if i = 0 then tip else copy (y (i - 1)), fun i hi => ?_, fun i j hi hj h => ?_⟩
  · cases i with
    | zero => simpa using tip_adj
    | succ i =>
      simp only [Nat.succ_ne_zero, ite_false, Nat.add_sub_cancel]
      exact copy_adj _ _ (yadj i (by omega))
  · by_cases hi0 : i = 0 <;> by_cases hj0 : j = 0 <;> simp only [hi0, hj0, ite_true, ite_false] at h
    · omega
    · exact absurd h.symm (tip_new _)
    · exact absurd h (tip_new _)
    · have := yinj (i - 1) (j - 1) (by omega) (by omega) (copy_inj _ _ h)
      omega

theorem NoStay.long {k G} (h : NoStay k G) : HasLong (k + 1) G := by
  induction h with
  | edge =>
    refine ⟨fun i => decide (i = 0), fun i hi => ?_, fun i j hi hj h => ?_⟩
    · have : i = 0 := by omega
      subst this
      show decide (0 = 0) ≠ decide (0 + 1 = 0)
      decide
    · have h' : decide (i = 0) = decide (j = 0) := h
      rw [decide_eq_decide] at h'
      omega
  | step h r ih => exact long_grows h.symm h.connected h.two (by omega) ih r

/-! ## Step 2: two vertices far apart -/

/-- Some two vertices are at least `n` apart, seen through a potential. -/
def Far (n : Nat) (G : Graph) : Prop :=
  ∃ (f : G.V → Nat) (a b : G.V), (∀ u v, G.adj u v → f v ≤ f u + 1) ∧ f a = 0 ∧ n ≤ f b

/-- The depth is such a potential, and a long path makes it large. -/
theorem far_grows {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) {n m}
    (h : HasLong n G) (r : G.V) (le : 2 * m ≤ n + 2) (pos : 1 ≤ n) : Far m (growS G r) := by
  have ⟨v, d, hd, p⟩ := long_from s conn h r
  have o : (G.at_ r).NodeS r 0 := Or.inl ⟨rfl, rfl⟩
  -- one step past the end of a long path
  obtain ⟨w, a⟩ : ∃ w, G.adj v w := by
    have ⟨x, adj, inj⟩ := h
    have other : ∃ u : G.V, u ≠ v := by
      by_cases e : x 0 = v
      · refine ⟨x 1, fun e' => ?_⟩
        have := inj 1 0 pos (Nat.zero_le _) (e'.trans e.symm)
        omega
      · exact ⟨x 0, e⟩
    obtain ⟨u, ne⟩ := other
    have leave : ∀ y, Walk G v y → y ≠ v → ∃ w, G.adj v w := by
      intro y walk
      induction walk with
      | nil => exact fun ne => absurd rfl ne
      | @cons b c _ a ih =>
        intro _
        by_cases e : b = v
        · exact ⟨c, e ▸ a⟩
        · exact ih e
    exact leave u (conn v u) ne
  have node : (G.at_ r).NodeS w (d + 1) := Or.inr ⟨v, d, rfl, p, a⟩
  refine ⟨fun z => z.val.2, ⟨(r, 0), o⟩, ⟨(w, d + 1), node⟩, fun u v h => ?_, rfl, ?_⟩
  · rcases h with ⟨h, _⟩ | ⟨h, _⟩ <;> simp only <;> omega
  · show m ≤ d + 1
    omega

/-! ## Step 3: a comb -/

/-- A spine of `M` edges with a private tooth at every vertex but the first. -/
structure Comb (M : Nat) (G : Graph) where
  x : Nat → G.V
  y : Nat → G.V
  spine : ∀ i, i < M → G.adj (x i) (x (i + 1))
  tooth : ∀ i, 1 ≤ i → i ≤ M → G.adj (x i) (y i)
  xx : ∀ i j, i ≤ M → j ≤ M → x i = x j → i = j
  yy : ∀ i j, 1 ≤ i → i ≤ M → 1 ≤ j → j ≤ M → y i = y j → i = j
  xy : ∀ i j, i ≤ M → 1 ≤ j → j ≤ M → x i ≠ y j

theorem comb_grows {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) {M}
    (h : Far (2 * M) G) (r : G.V) : Nonempty (Comb M (growS G r)) := by
  obtain ⟨f, a, b, lip, fa, fb⟩ := h
  -- one of the two is at least `M` from r
  obtain ⟨v, d, le, p, short⟩ : ∃ v d, M ≤ d ∧ (G.at_ r).HasPath v d ∧
      ∀ k, (G.at_ r).HasPath v k → d ≤ k := by
    have ⟨da, pa, sa⟩ := shortest conn r a
    have ⟨db, pb, sb⟩ := shortest conn r b
    by_cases h : M ≤ db
    · exact ⟨b, db, h, pb, sb⟩
    by_cases h' : M ≤ da
    · exact ⟨a, da, h', pa, sa⟩
    exfalso
    have h1 := path_rise f lip pb
    have h2 := path_rise (r := r) (fun z => f r + da - min (f r + da) (f z))
      (fun u v e => by
        have := lip v u (s _ _ e)
        show f r + da - min (f r + da) (f v) ≤ f r + da - min (f r + da) (f u) + 1
        omega) pa
    have h3 := path_rise f lip pa
    simp only [fa] at h2
    omega
  obtain ⟨x, x0, adj, has, lo⟩ := geodesic conn p short
  have inj : ∀ i j, i ≤ d → j ≤ d → x i = x j → i = j := by
    intro i j hi hj e
    have h1 := lo i j hi (e ▸ has j hj)
    have h2 := lo j i hj (e ▸ has i hi)
    omega
  have spine : ∀ i, i ≤ M → (G.at_ r).NodeS (x i) i := fun i hi => (has i (by omega)).nodeS
  have tooth : ∀ i, i ≤ M → 1 ≤ i → (G.at_ r).NodeS (x (i - 1)) (i + 1) := by
    intro i hi pos
    refine Or.inr ⟨x i, i, rfl, has i (by omega), ?_⟩
    have e : i = i - 1 + 1 := by omega
    have := adj (i - 1) (by omega)
    rw [← e] at this
    exact s _ _ this
  have o : (G.at_ r).NodeS r 0 := Or.inl ⟨rfl, rfl⟩
  let X : Nat → (growS G r).V := fun i =>
    if h : i ≤ M then ⟨(x i, i), spine i h⟩ else ⟨(r, 0), o⟩
  let Y : Nat → (growS G r).V := fun i =>
    if h : i ≤ M ∧ 1 ≤ i then ⟨(x (i - 1), i + 1), tooth i h.1 h.2⟩ else ⟨(r, 0), o⟩
  have Xv : ∀ i, i ≤ M → (X i).val = (x i, i) := fun i h =>
    congrArg Subtype.val (dif_pos h)
  have Yv : ∀ i, 1 ≤ i → i ≤ M → (Y i).val = (x (i - 1), i + 1) := fun i h h' =>
    congrArg Subtype.val (dif_pos (And.intro h' h))
  refine ⟨⟨X, Y, fun i hi => ?_, fun i pos hi => ?_, fun i j hi hj e => ?_,
    fun i j pi hi pj hj e => ?_, fun i j hi pj hj e => ?_⟩⟩
  · refine Or.inl ⟨?_, ?_, ?_⟩
    · rw [Xv i (by omega), Xv (i + 1) (by omega)]
    · rw [Xv i (by omega)]; exact has i (by omega)
    · rw [Xv i (by omega), Xv (i + 1) (by omega)]; exact adj i (by omega)
  · refine Or.inl ⟨?_, ?_, ?_⟩
    · rw [Xv i hi, Yv i pos hi]
    · rw [Xv i hi]; exact has i (by omega)
    · rw [Xv i hi, Yv i pos hi]
      have e : i = i - 1 + 1 := by omega
      have := adj (i - 1) (by omega)
      rw [← e] at this
      exact s _ _ this
  · have := congrArg (fun z : (growS G r).V => z.val.2) e
    simpa [Xv i hi, Xv j hj] using this
  · have := congrArg (fun z : (growS G r).V => z.val.2) e
    simp only [Yv i pi hi, Yv j pj hj] at this
    omega
  · have h2 := congrArg (fun z : (growS G r).V => z.val.2) e
    have h1 := congrArg (fun z : (growS G r).V => z.val.1) e
    simp only [Xv i hi, Yv j pj hj] at h1 h2
    have := inj i (j - 1) (by omega) (by omega) h1
    omega

/-! ## Step 4: a chain of squares -/

/-- `N` squares in a row: from `a i` to `a (i+1)` in one step, or in three by
way of `b i` and `c i`. -/
structure Chain (N : Nat) (G : Graph) where
  a : Nat → G.V
  b : Nat → G.V
  c : Nat → G.V
  one : ∀ i, i < N → G.adj (a i) (a (i + 1))
  ab : ∀ i, i < N → G.adj (a i) (b i)
  bc : ∀ i, i < N → G.adj (b i) (c i)
  ca : ∀ i, i < N → G.adj (c i) (a (i + 1))
  aa : ∀ i j, i ≤ N → j ≤ N → a i = a j → i = j
  bb : ∀ i j, i < N → j < N → b i = b j → i = j
  cc : ∀ i j, i < N → j < N → c i = c j → i = j
  ab' : ∀ i j, i ≤ N → j < N → a i ≠ b j
  ac' : ∀ i j, i ≤ N → j < N → a i ≠ c j
  bc' : ∀ i j, i < N → j < N → b i ≠ c j

/-- A comb gives a chain of squares after one unfolding, about any root: enter
the comb, follow the longer side, and use each tooth for a square. -/
theorem chain_grows {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) {M N}
    (h : Comb M G) (r : G.V) (le : 2 * N + 4 ≤ M) : Nonempty (Chain N (growS G r)) := by
  obtain ⟨x, y, spine, tooth, xx, yy, xy⟩ := h
  -- the path in, which meets the comb only at its end
  let S : G.V → Prop := fun v => (∃ i, i ≤ M ∧ x i = v) ∨ ∃ i, 1 ≤ i ∧ i ≤ M ∧ y i = v
  obtain ⟨_, l, p, _⟩ := (conn r (x 0)).hasPath
  obtain ⟨z, t, hz, pz, away⟩ := first_entry (G := G.at_ r) S _ p
    ⟨x 0, List.mem_cons_self, Or.inl ⟨0, Nat.zero_le _, rfl⟩⟩
  -- step onto the spine: at index j, having used at most the tooth of j
  obtain ⟨j, hj, t', pj, used⟩ : ∃ j, j ≤ M ∧ ∃ t', (G.at_ r).IsPath (x j :: t') ∧
      ∀ v ∈ t', (∀ i, i ≤ M → x i ≠ v) ∧ ∀ i, 1 ≤ i → i ≤ M → i ≠ j → y i ≠ v := by
    have clean : ∀ v ∈ t, (∀ i, i ≤ M → x i ≠ v) ∧ ∀ i, 1 ≤ i → i ≤ M → y i ≠ v :=
      fun v hv => ⟨fun i hi e => away v hv (Or.inl ⟨i, hi, e⟩),
        fun i pi hi e => away v hv (Or.inr ⟨i, pi, hi, e⟩)⟩
    rcases hz with ⟨j, hj, e⟩ | ⟨j, pj, hj, e⟩
    · exact ⟨j, hj, t, e ▸ pz, fun v hv => ⟨(clean v hv).1, fun i pi hi _ => (clean v hv).2 i pi hi⟩⟩
    · refine ⟨j, hj, y j :: t, .step (G := G.at_ r) (e ▸ pz) (s _ _ (tooth j pj hj)) ?_, ?_⟩
      · intro mem
        rcases List.mem_cons.mp mem with h | h
        · exact xy j j hj pj hj h
        · exact (clean _ h).1 j hj rfl
      · intro v hv
        rcases List.mem_cons.mp hv with rfl | hv
        · exact ⟨fun i hi => xy i j hi pj hj, fun i pi hi ne e => ne (yy i j pi hi pj hj e)⟩
        · exact ⟨(clean v hv).1, fun i pi hi _ => (clean v hv).2 i pi hi⟩
  -- the longer side, as a comb that starts at x j
  obtain ⟨n, u, w, ln, u0, uadj, wadj, uu, ww, uw, uold, wold⟩ :
      ∃ (n : Nat) (u w : Nat → G.V), N + 2 ≤ n ∧ u 0 = x j ∧
        (∀ i, i < n → G.adj (u i) (u (i + 1))) ∧
        (∀ i, 1 ≤ i → i < n → G.adj (u i) (w i)) ∧
        (∀ i k, i ≤ n → k ≤ n → u i = u k → i = k) ∧
        (∀ i k, 1 ≤ i → i < n → 1 ≤ k → k < n → w i = w k → i = k) ∧
        (∀ i k, i ≤ n → 1 ≤ k → k < n → u i ≠ w k) ∧
        (∀ i, 1 ≤ i → i ≤ n → u i ∉ t') ∧ (∀ i, 1 ≤ i → i < n → w i ∉ t') := by
    by_cases half : 2 * j ≤ M
    · refine ⟨M - j, fun i => x (j + i), fun i => y (j + i), by omega, rfl,
        fun i hi => spine (j + i) (by omega), fun i pi hi => tooth _ (by omega) (by omega),
        fun i k hi hk e => by have := xx (j + i) (j + k) (by omega) (by omega) e; omega,
        fun i k pi hi pk hk e => by
          have := yy (j + i) (j + k) (by omega) (by omega) (by omega) (by omega) e; omega,
        fun i k hi pk hk => xy _ _ (by omega) (by omega) (by omega),
        fun i pi hi m => (used _ m).1 (j + i) (by omega) rfl,
        fun i pi hi m => (used _ m).2 (j + i) (by omega) (by omega) (by omega) rfl⟩
    · refine ⟨j, fun i => x (j - i), fun i => y (j - i), by omega, rfl,
        fun i hi => by
          have e : j - i = j - (i + 1) + 1 := by omega
          show G.adj (x (j - i)) (x (j - (i + 1)))
          rw [e]; exact s _ _ (spine _ (by omega)),
        fun i pi hi => tooth _ (by omega) (by omega),
        fun i k hi hk e => by have := xx (j - i) (j - k) (by omega) (by omega) e; omega,
        fun i k pi hi pk hk e => by
          have := yy (j - i) (j - k) (by omega) (by omega) (by omega) (by omega) e; omega,
        fun i k hi pk hk => xy _ _ (by omega) (by omega) (by omega),
        fun i pi hi m => (used _ m).1 (j - i) (by omega) rfl,
        fun i pi hi m => (used _ m).2 (j - i) (by omega) (by omega) (by omega) rfl⟩
  -- paths to the spine and to the teeth
  have along : ∀ i, i ≤ n → ∃ l, (G.at_ r).IsPath (u i :: l) ∧ l.length = t'.length + i ∧
      ∀ v ∈ l, v ∈ t' ∨ ∃ k, k < i ∧ v = u k := by
    intro i
    induction i with
    | zero => intro _; exact ⟨t', u0 ▸ pj, rfl, fun v hv => Or.inl hv⟩
    | succ i ih =>
      intro hi
      obtain ⟨l, q, len, sub⟩ := ih (by omega)
      refine ⟨u i :: l, .step (G := G.at_ r) q (uadj i (by omega)) ?_, by show l.length + 1 = t'.length + (i + 1); omega, ?_⟩
      · intro mem
        rcases List.mem_cons.mp mem with h | h
        · have := uu (i + 1) i hi (by omega) h
          omega
        rcases sub _ h with h | ⟨k, hk, e⟩
        · exact uold (i + 1) (by omega) hi h
        · have := uu (i + 1) k hi (by omega) e
          omega
      · intro v hv
        rcases List.mem_cons.mp hv with rfl | hv
        · exact Or.inr ⟨i, by omega, rfl⟩
        rcases sub v hv with h | ⟨k, hk, e⟩
        · exact Or.inl h
        · exact Or.inr ⟨k, by omega, e⟩
  have has : ∀ i, i ≤ n → (G.at_ r).HasPath (u i) (t'.length + i) := fun i hi =>
    have ⟨l, q, len, _⟩ := along i hi
    ⟨l, q, len⟩
  have aside : ∀ i, 1 ≤ i → i < n → (G.at_ r).HasPath (w i) (t'.length + i + 1) := by
    intro i pi hi
    obtain ⟨l, q, len, sub⟩ := along i (by omega)
    refine ⟨u i :: l, .step (G := G.at_ r) q (wadj i pi hi) ?_, by show l.length + 1 = t'.length + i + 1; omega⟩
    intro mem
    rcases List.mem_cons.mp mem with h | h
    · exact uw i i (by omega) pi hi h.symm
    rcases sub _ h with h | ⟨k, hk, e⟩
    · exact wold i pi hi h
    · exact uw k i (by omega) pi hi e.symm
  -- the three rows of nodes
  have o : (G.at_ r).NodeS r 0 := Or.inl ⟨rfl, rfl⟩
  have na : ∀ i, i ≤ N → (G.at_ r).NodeS (u (i + 1)) (t'.length + (i + 1)) := fun i hi =>
    (has (i + 1) (by omega)).nodeS
  have nb : ∀ i, i < N → (G.at_ r).NodeS (w (i + 1)) (t'.length + (i + 1) + 1) := fun i hi =>
    (aside (i + 1) (by omega) (by omega)).nodeS
  have nc : ∀ i, i < N → (G.at_ r).NodeS (u (i + 1)) (t'.length + (i + 1) + 2) := fun i hi =>
    Or.inr ⟨w (i + 1), _, rfl, aside (i + 1) (by omega) (by omega),
      s _ _ (wadj (i + 1) (by omega) (by omega))⟩
  let A : Nat → (growS G r).V := fun i =>
    if h : i ≤ N then ⟨(u (i + 1), t'.length + (i + 1)), na i h⟩ else ⟨(r, 0), o⟩
  let B : Nat → (growS G r).V := fun i =>
    if h : i < N then ⟨(w (i + 1), t'.length + (i + 1) + 1), nb i h⟩ else ⟨(r, 0), o⟩
  let C : Nat → (growS G r).V := fun i =>
    if h : i < N then ⟨(u (i + 1), t'.length + (i + 1) + 2), nc i h⟩ else ⟨(r, 0), o⟩
  have Av : ∀ i, i ≤ N → (A i).val = (u (i + 1), t'.length + (i + 1)) := fun i h =>
    congrArg Subtype.val (dif_pos h)
  have Bv : ∀ i, i < N → (B i).val = (w (i + 1), t'.length + (i + 1) + 1) := fun i h =>
    congrArg Subtype.val (dif_pos h)
  have Cv : ∀ i, i < N → (C i).val = (u (i + 1), t'.length + (i + 1) + 2) := fun i h =>
    congrArg Subtype.val (dif_pos h)
  have v1 : ∀ {a b : (growS G r).V}, a = b → a.val.1 = b.val.1 ∧ a.val.2 = b.val.2 :=
    fun e => by subst e; exact ⟨rfl, rfl⟩
  refine ⟨⟨A, B, C, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_, fun i hi => ?_,
    fun i k hi hk e => ?_, fun i k hi hk e => ?_, fun i k hi hk e => ?_,
    fun i k hi hk e => ?_, fun i k hi hk e => ?_, fun i k hi hk e => ?_⟩⟩
  · refine Or.inl ⟨?_, ?_, ?_⟩
    · rw [Av i (by omega), Av (i + 1) (by omega)]; rfl
    · rw [Av i (by omega)]; exact has (i + 1) (by omega)
    · rw [Av i (by omega), Av (i + 1) (by omega)]; exact uadj (i + 1) (by omega)
  · refine Or.inl ⟨?_, ?_, ?_⟩
    · rw [Av i (by omega), Bv i hi]
    · rw [Av i (by omega)]; exact has (i + 1) (by omega)
    · rw [Av i (by omega), Bv i hi]; exact wadj (i + 1) (by omega) (by omega)
  · refine Or.inl ⟨?_, ?_, ?_⟩
    · rw [Bv i hi, Cv i hi]
    · rw [Bv i hi]; exact aside (i + 1) (by omega) (by omega)
    · rw [Bv i hi, Cv i hi]; exact s _ _ (wadj (i + 1) (by omega) (by omega))
  · refine Or.inr ⟨?_, ?_, ?_⟩
    · rw [Cv i hi, Av (i + 1) (by omega)]
      show t'.length + (i + 1) + 2 = t'.length + (i + 1 + 1) + 1
      omega
    · rw [Av (i + 1) (by omega)]; exact has (i + 1 + 1) (by omega)
    · rw [Cv i hi, Av (i + 1) (by omega)]; exact s _ _ (uadj (i + 1) (by omega))
  · have h := (v1 e).2
    rw [Av i hi, Av k hk] at h
    simp only at h; omega
  · have h := (v1 e).2
    rw [Bv i hi, Bv k hk] at h
    simp only at h; omega
  · have h := (v1 e).2
    rw [Cv i hi, Cv k hk] at h
    simp only at h; omega
  · have h := v1 e
    rw [Av i hi, Bv k hk] at h
    exact uw (i + 1) (k + 1) (by omega) (by omega) (by omega) h.1
  · have h := v1 e
    rw [Av i hi, Cv k hk] at h
    simp only at h
    have := uu (i + 1) (k + 1) (by omega) (by omega) h.1
    omega
  · have h := v1 e
    rw [Bv i hi, Cv k hk] at h
    exact uw (k + 1) (i + 1) (by omega) (by omega) (by omega) h.1.symm

/-! ## Step 5: the chain has many lengths -/

theorem lemma0S {G : Graph} (s : Symm G) (M H a : Nat) (one : 1 ≤ M) (high : 1 ≤ H)
    (q : Nat → G.V) (adj : ∀ i, i < M → G.adj (q i) (q (i + 1)))
    (inj : ∀ i j, i ≤ M → j ≤ M → q i = q j → i = j)
    (many : ∀ i d, i ≤ M → a ≤ d → d < a + H → (d + a + i) % 2 = 0 → G.HasPath (q i) d) :
    Nonempty (Sub (lattice M H) G.unfoldS.forget) := by
  have near : ∀ i j, i ≤ M → j ≤ M → j = i + 1 ∨ i = j + 1 → G.adj (q i) (q j) := by
    intro i j hi hj h
    rcases h with h | h <;> subst h
    · exact adj i (by omega)
    · exact s _ _ (adj j (by omega))
  have node : ∀ i y, i ≤ M → y ≤ H → (i + y) % 2 = 0 → G.NodeS (q i) (a + y) := by
    intro i y hi hy par
    by_cases h : y < H
    · exact (many i (a + y) hi (by omega) (by omega) (by omega)).nodeS
    · have ⟨j, hj, hji⟩ : ∃ j, j ≤ M ∧ (j = i + 1 ∨ i = j + 1) := by
        by_cases c : i < M
        · exact ⟨i + 1, by omega, Or.inl rfl⟩
        · exact ⟨i - 1, by omega, Or.inr (by omega)⟩
      refine Or.inr ⟨q j, a + y - 1, by omega, many j _ hj (by omega) (by omega) (by omega), ?_⟩
      exact near j i hj hi (by omega)
  refine ⟨⟨fun p => ⟨(q p.val.1, a + p.val.2),
    node _ _ p.property.1 p.property.2.1 p.property.2.2⟩, ?_, ?_⟩⟩
  · intro x y e
    have e' := congrArg Subtype.val e
    simp only [Prod.mk.injEq] at e'
    exact Subtype.ext (Prod.ext (inj _ _ x.property.1 y.property.1 e'.1) (by omega))
  · intro x y (h : Diag x.val y.val)
    unfold Diag at h
    have hx := x.property
    have hy := y.property
    rcases h with ⟨hc, hr | hr⟩
    · refine Or.inl ⟨by show a + y.val.2 = a + x.val.2 + 1; omega, ?_, ?_⟩
      · exact many _ _ hx.1 (by simp only; omega) (by simp only; omega) (by simp only; omega)
      · exact near _ _ hx.1 hy.1 hc
    · refine Or.inr ⟨by show a + x.val.2 = a + y.val.2 + 1; omega, ?_, ?_⟩
      · exact many _ _ hy.1 (by simp only; omega) (by simp only; omega) (by simp only; omega)
      · exact near _ _ hy.1 hx.1 (by omega)

/-- A long enough chain gives L(160, 32) after one more unfolding. -/
theorem lattice_of_chain {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) {N}
    (h : Chain N G) (r : G.V) (le : 514 ≤ N) : Nonempty (Sub (lattice 160 32) (growS G r)) := by
  obtain ⟨a, b, c, one, ab, bc, ca, aa, bb, cc, ab', ac', bc'⟩ := h
  let S : G.V → Prop := fun v =>
    (∃ i, i ≤ N ∧ a i = v) ∨ (∃ i, i < N ∧ b i = v) ∨ ∃ i, i < N ∧ c i = v
  obtain ⟨_, l, p, _⟩ := (conn r (a 0)).hasPath
  obtain ⟨z, t, hz, pz, away⟩ := first_entry (G := G.at_ r) S _ p
    ⟨a 0, List.mem_cons_self, Or.inl ⟨0, Nat.zero_le _, rfl⟩⟩
  have clean : ∀ v ∈ t, (∀ i, i ≤ N → a i ≠ v) ∧ (∀ i, i < N → b i ≠ v) ∧
      ∀ i, i < N → c i ≠ v := fun v hv =>
    ⟨fun i hi e => away v hv (Or.inl ⟨i, hi, e⟩),
      fun i hi e => away v hv (Or.inr (Or.inl ⟨i, hi, e⟩)),
      fun i hi e => away v hv (Or.inr (Or.inr ⟨i, hi, e⟩))⟩
  -- in which square did we come in?
  obtain ⟨j, hj, inside⟩ : ∃ j, j ≤ N ∧ (z = a j ∨ (j < N ∧ (z = b j ∨ z = c j))) := by
    rcases hz with ⟨j, hj, e⟩ | ⟨j, hj, e⟩ | ⟨j, hj, e⟩
    · exact ⟨j, hj, Or.inl e.symm⟩
    · exact ⟨j, by omega, Or.inr ⟨hj, Or.inl e.symm⟩⟩
    · exact ⟨j, by omega, Or.inr ⟨hj, Or.inr e.symm⟩⟩
  -- the longer side, as a chain `w` of `n` squares reached by a path `t'`
  obtain ⟨n, w, v, u, t', ln, start, s1, sv, svu, su, ww, vv, uu, wv, wu, vu, old⟩ :
      ∃ (n : Nat) (w v u : Nat → G.V) (t' : List G.V), 256 ≤ n ∧ (G.at_ r).IsPath (w 0 :: t') ∧
        (∀ i, i < n → G.adj (w i) (w (i + 1))) ∧ (∀ i, i < n → G.adj (w i) (v i)) ∧
        (∀ i, i < n → G.adj (v i) (u i)) ∧ (∀ i, i < n → G.adj (u i) (w (i + 1))) ∧
        (∀ i k, i ≤ n → k ≤ n → w i = w k → i = k) ∧
        (∀ i k, i < n → k < n → v i = v k → i = k) ∧
        (∀ i k, i < n → k < n → u i = u k → i = k) ∧
        (∀ i k, i ≤ n → k < n → w i ≠ v k) ∧ (∀ i k, i ≤ n → k < n → w i ≠ u k) ∧
        (∀ i k, i < n → k < n → v i ≠ u k) ∧
        (∀ x ∈ t', (∀ i, 1 ≤ i → i ≤ n → w i ≠ x) ∧ (∀ i, i < n → v i ≠ x) ∧
          ∀ i, i < n → u i ≠ x) := by
    by_cases half : 2 * j < N
    · -- go up, from the far end of square j
      obtain ⟨t', q, sub⟩ : ∃ t', (G.at_ r).IsPath (a (j + 1) :: t') ∧
          ∀ x ∈ t', x ∈ t ∨ x = a j ∨ x = b j ∨ x = c j := by
        have jN : j < N := by omega
        have hop : ∀ x (l : List G.V), (G.at_ r).IsPath (x :: l) → G.adj x (a (j + 1)) →
            (∀ y ∈ x :: l, y ∈ t ∨ y = a j ∨ y = b j ∨ y = c j) →
            ∃ t', (G.at_ r).IsPath (a (j + 1) :: t') ∧
              ∀ y ∈ t', y ∈ t ∨ y = a j ∨ y = b j ∨ y = c j := by
          intro x l q e sub
          refine ⟨x :: l, .step (G := G.at_ r) q e (fun m => ?_), sub⟩
          rcases sub _ m with h | h | h | h
          · exact (clean _ h).1 (j + 1) (by omega) rfl
          · have := aa (j + 1) j (by omega) (by omega) h
            omega
          · exact ab' (j + 1) j (by omega) jN h
          · exact ac' (j + 1) j (by omega) jN h
        rcases inside with h | ⟨_, h | h⟩
        · refine hop z t pz (h ▸ one j jN) (fun y hy => ?_)
          rcases List.mem_cons.mp hy with rfl | hy
          · exact Or.inr (Or.inl h)
          · exact Or.inl hy
        · have q : (G.at_ r).IsPath (c j :: b j :: t) :=
            .step (G := G.at_ r) (h ▸ pz) (bc j jN) (fun m => by
              rcases List.mem_cons.mp m with e | m
              · exact bc' j j jN jN e.symm
              · exact (clean _ m).2.2 j jN rfl)
          refine hop _ _ q (ca j jN) (fun y hy => ?_)
          rcases List.mem_cons.mp hy with rfl | hy
          · exact Or.inr (Or.inr (Or.inr rfl))
          rcases List.mem_cons.mp hy with rfl | hy
          · exact Or.inr (Or.inr (Or.inl rfl))
          · exact Or.inl hy
        · refine hop z t pz (h ▸ ca j jN) (fun y hy => ?_)
          rcases List.mem_cons.mp hy with rfl | hy
          · exact Or.inr (Or.inr (Or.inr h))
          · exact Or.inl hy
      refine ⟨N - (j + 1), fun i => a (j + 1 + i), fun i => b (j + 1 + i), fun i => c (j + 1 + i),
        t', by omega, q, fun i hi => one (j + 1 + i) (by omega), fun i hi => ab _ (by omega),
        fun i hi => bc _ (by omega), fun i hi => ca (j + 1 + i) (by omega),
        fun i k hi hk e => by have := aa _ _ (by omega) (by omega) e; omega,
        fun i k hi hk e => by have := bb _ _ (by omega) (by omega) e; omega,
        fun i k hi hk e => by have := cc _ _ (by omega) (by omega) e; omega,
        fun i k hi hk => ab' _ _ (by omega) (by omega),
        fun i k hi hk => ac' _ _ (by omega) (by omega),
        fun i k hi hk => bc' _ _ (by omega) (by omega), fun x hx => ?_⟩
      rcases sub x hx with h | h | h | h
      · exact ⟨fun i _ hi => (clean x h).1 _ (by omega), fun i hi => (clean x h).2.1 _ (by omega),
          fun i hi => (clean x h).2.2 _ (by omega)⟩
      all_goals subst h
      · exact ⟨fun i _ hi e => by have := aa _ _ (by omega) (by omega) e; omega,
          fun i hi e => ab' j (j + 1 + i) (by omega) (by omega) e.symm,
          fun i hi e => ac' j (j + 1 + i) (by omega) (by omega) e.symm⟩
      · exact ⟨fun i _ hi e => ab' (j + 1 + i) j (by omega) (by omega) e,
          fun i hi e => by have := bb _ _ (by omega) (by omega) e; omega,
          fun i hi e => bc' j (j + 1 + i) (by omega) (by omega) e.symm⟩
      · exact ⟨fun i _ hi e => ac' (j + 1 + i) j (by omega) (by omega) e,
          fun i hi e => bc' (j + 1 + i) j (by omega) (by omega) e,
          fun i hi e => by have := cc _ _ (by omega) (by omega) e; omega⟩
    · -- go down, from the near end of square j: a (i+1) to a i is one step, or three
      obtain ⟨t', q, sub⟩ : ∃ t', (G.at_ r).IsPath (a j :: t') ∧
          ∀ x ∈ t', x ∈ t ∨ (j < N ∧ (x = b j ∨ x = c j)) := by
        rcases inside with h | ⟨jN, h | h⟩
        · exact ⟨t, h ▸ pz, fun x hx => Or.inl hx⟩
        · refine ⟨b j :: t, .step (G := G.at_ r) (h ▸ pz) (s _ _ (ab j jN)) (fun m => ?_),
            fun x hx => ?_⟩
          · rcases List.mem_cons.mp m with e | m
            · exact ab' j j (by omega) jN e
            · exact (clean _ m).1 j (by omega) rfl
          · rcases List.mem_cons.mp hx with rfl | hx
            · exact Or.inr ⟨jN, Or.inl rfl⟩
            · exact Or.inl hx
        · have q : (G.at_ r).IsPath (b j :: c j :: t) :=
            .step (G := G.at_ r) (h ▸ pz) (s _ _ (bc j jN)) (fun m => by
              rcases List.mem_cons.mp m with e | m
              · exact bc' j j jN jN e
              · exact (clean _ m).2.1 j jN rfl)
          refine ⟨b j :: c j :: t, .step (G := G.at_ r) q (s _ _ (ab j jN)) (fun m => ?_),
            fun x hx => ?_⟩
          · rcases List.mem_cons.mp m with e | m
            · exact ab' j j (by omega) jN e
            rcases List.mem_cons.mp m with e | m
            · exact ac' j j (by omega) jN e
            · exact (clean _ m).1 j (by omega) rfl
          · rcases List.mem_cons.mp hx with rfl | hx
            · exact Or.inr ⟨jN, Or.inl rfl⟩
            rcases List.mem_cons.mp hx with rfl | hx
            · exact Or.inr ⟨jN, Or.inr rfl⟩
            · exact Or.inl hx
      refine ⟨j, fun i => a (j - i), fun i => c (j - (i + 1)), fun i => b (j - (i + 1)),
        t', by omega, q,
        fun i hi => by
          have e : j - i = j - (i + 1) + 1 := by omega
          show G.adj (a (j - i)) (a (j - (i + 1)))
          rw [e]; exact s _ _ (one _ (by omega)),
        fun i hi => by
          have e : j - i = j - (i + 1) + 1 := by omega
          show G.adj (a (j - i)) (c (j - (i + 1)))
          rw [e]; exact s _ _ (ca _ (by omega)),
        fun i hi => s _ _ (bc _ (by omega)), fun i hi => s _ _ (ab _ (by omega)),
        fun i k hi hk e => by have := aa _ _ (by omega) (by omega) e; omega,
        fun i k hi hk e => by have := cc _ _ (by omega) (by omega) e; omega,
        fun i k hi hk e => by have := bb _ _ (by omega) (by omega) e; omega,
        fun i k hi hk => ac' _ _ (by omega) (by omega),
        fun i k hi hk => ab' _ _ (by omega) (by omega),
        fun i k hi hk e => bc' _ _ (by omega) (by omega) e.symm, fun x hx => ?_⟩
      rcases sub x hx with h | ⟨jN, h | h⟩
      · exact ⟨fun i _ hi => (clean x h).1 _ (by omega), fun i hi => (clean x h).2.2 _ (by omega),
          fun i hi => (clean x h).2.1 _ (by omega)⟩
      all_goals subst h
      · exact ⟨fun i _ hi e => ab' (j - i) j (by omega) jN e,
          fun i hi e => bc' j (j - (i + 1)) jN (by omega) e.symm,
          fun i hi e => by have := bb _ _ (by omega) jN e; omega⟩
      · exact ⟨fun i _ hi e => ac' (j - i) j (by omega) jN e,
          fun i hi e => by have := cc _ _ (by omega) jN e; omega,
          fun i hi e => bc' (j - (i + 1)) j (by omega) jN e⟩
  -- from `w 0`, the vertex `w h` has paths of h, h+2, …, 3h more steps
  have lengths : ∀ h q, h ≤ n → q ≤ h → ∃ l, (G.at_ r).IsPath (w h :: l) ∧
      l.length = t'.length + h + 2 * q ∧
      ∀ x ∈ l, x ∈ t' ∨ ∃ k, k < h ∧ (x = w k ∨ x = v k ∨ x = u k) := by
    intro h
    induction h with
    | zero =>
      intro q _ hq
      have : q = 0 := by omega
      subst this
      exact ⟨t', start, rfl, fun x hx => Or.inl hx⟩
    | succ h ih =>
      intro q hn hq
      have hn' : h < n := by omega
      -- how many of the squares before this one took the long way
      obtain ⟨q', long, hq', sum, spare⟩ : ∃ q' long, q' ≤ h ∧ q' + (if long = true then 1 else 0) = q ∧
          (long = false → q' = q) := by
        by_cases c : q ≤ h
        · exact ⟨q, false, c, by simp, fun _ => rfl⟩
        · exact ⟨h, true, Nat.le_refl _, by simp; omega, fun e => Bool.noConfusion e⟩
      obtain ⟨l, p, len, sub⟩ := ih q' (by omega) hq'
      have fresh : ∀ x, (x = w (h + 1) ∨ x = v h ∨ x = u h) → x ∉ w h :: l := by
        intro x hx m
        rcases List.mem_cons.mp m with m | m
        · rcases hx with rfl | rfl | rfl
          · have := ww (h + 1) h hn (by omega) m; omega
          · exact wv h h (by omega) hn' m.symm
          · exact wu h h (by omega) hn' m.symm
        rcases sub x m with m | ⟨k, hk, m⟩
        · rcases hx with rfl | rfl | rfl
          · exact (old _ m).1 (h + 1) (by omega) hn rfl
          · exact (old _ m).2.1 h hn' rfl
          · exact (old _ m).2.2 h hn' rfl
        rcases hx with rfl | rfl | rfl <;> rcases m with m | m | m
        · have := ww (h + 1) k hn (by omega) m; omega
        · exact wv (h + 1) k hn (by omega) m
        · exact wu (h + 1) k hn (by omega) m
        · exact wv k h (by omega) hn' m.symm
        · have := vv h k hn' (by omega) m; omega
        · exact vu h k hn' (by omega) m
        · exact wu k h (by omega) hn' m.symm
        · exact vu k h (by omega) hn' m.symm
        · have := uu h k hn' (by omega) m; omega
      have tail : ∀ x ∈ w h :: l, x ∈ t' ∨ ∃ k, k < h + 1 ∧ (x = w k ∨ x = v k ∨ x = u k) := by
        intro x hx
        rcases List.mem_cons.mp hx with rfl | hx
        · exact Or.inr ⟨h, by omega, Or.inl rfl⟩
        rcases sub x hx with m | ⟨k, hk, m⟩
        · exact Or.inl m
        · exact Or.inr ⟨k, by omega, m⟩
      cases long with
      | false =>
        have : q' = q := spare rfl
        refine ⟨w h :: l, .step (G := G.at_ r) p (s1 h hn') (fresh _ (Or.inl rfl)), ?_, tail⟩
        show l.length + 1 = t'.length + (h + 1) + 2 * q; omega
      | true =>
        simp only [ite_true] at sum
        have p1 : (G.at_ r).IsPath (v h :: w h :: l) :=
          .step (G := G.at_ r) p (sv h hn') (fresh _ (Or.inr (Or.inl rfl)))
        have p2 : (G.at_ r).IsPath (u h :: v h :: w h :: l) :=
          .step (G := G.at_ r) p1 (svu h hn') (fun m => by
            rcases List.mem_cons.mp m with m | m
            · exact vu h h hn' hn' m.symm
            · exact fresh _ (Or.inr (Or.inr rfl)) m)
        refine ⟨u h :: v h :: w h :: l, .step (G := G.at_ r) p2 (su h hn') (fun m => ?_),
          by show l.length + 1 + 1 + 1 = t'.length + (h + 1) + 2 * q; omega, fun x hx => ?_⟩
        · rcases List.mem_cons.mp m with m | m
          · exact wu (h + 1) h hn hn' m
          rcases List.mem_cons.mp m with m | m
          · exact wv (h + 1) h hn hn' m
          · exact fresh _ (Or.inl rfl) m
        · rcases List.mem_cons.mp hx with rfl | hx
          · exact Or.inr ⟨h, by omega, Or.inr (Or.inr rfl)⟩
          rcases List.mem_cons.mp hx with rfl | hx
          · exact Or.inr ⟨h, by omega, Or.inr (Or.inl rfl)⟩
          · exact tail x hx
  refine lemma0S (G := G.at_ r) s 160 32 (t'.length + 256) (by omega) (by omega)
    (fun i => w (96 + i)) (fun i hi => s1 (96 + i) (by omega))
    (fun i k hi hk e => by have := ww _ _ (by omega) (by omega) e; omega)
    (fun i d hi lo high par => ?_)
  obtain ⟨q, hq⟩ : ∃ q, d = t'.length + (96 + i) + 2 * q :=
    ⟨(d - (t'.length + (96 + i))) / 2, by omega⟩
  obtain ⟨l, p, len, _⟩ := lengths (96 + i) q (by omega) (by omega)
  exact ⟨l, p, by omega⟩

/-! ## Theorem G -/

/-- Lemma 2 without stays: one step squares `x`. -/
theorem squaresS {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) (r : G.V)
    {x : Nat} (pos : 1 ≤ x) (φ : Sub (lattice (80 * x) (16 * x)) G) :
    Nonempty (Sub (lattice (80 * (x * x)) (16 * (x * x))) (growS G r)) := by
  have xx : x ≤ x * x := Nat.le_mul_of_pos_left x pos
  have e1 : 3 * x * (16 * x) = 48 * (x * x) := by rw [Nat.mul_mul_mul_comm]
  have e2 : x * (16 * x) = 16 * (x * x) := Nat.mul_left_comm _ _ _
  have ⟨a, q, adj, inj, many⟩ := lemma2_paths conn r (M := 80 * x) (H := 16 * x) (n := x)
    (m := 3 * x) (K := 16 * (x * x)) (by omega) (by omega) (by omega) (by omega) (by omega)
    (by omega) φ
  have ⟨ψ⟩ := lemma0S (G := G.at_ r) s (2 * (3 * x * (16 * x))) (16 * (x * x)) a (by omega)
    (by omega) q adj inj many
  exact ⟨ψ.comp (.lattice (by omega) (Nat.le_refl _))⟩

theorem starting_latticeS {Z : Graph} (h : NoStay 4129 Z) : Nonempty (Sub (lattice 160 32) Z) := by
  cases h with
  | step hY r3 =>
    cases hY with
    | step hX r2 =>
      cases hX with
      | step hH r1 =>
        cases hH with
        | step hG r0 =>
          have far := far_grows hG.symm hG.connected (m := 2 * 1032) hG.long r0
            (by omega) (by omega)
          have H := NoStay.step hG r0
          have ⟨comb⟩ := comb_grows H.symm H.connected (M := 1032) far r1
          have X := NoStay.step H r1
          have ⟨chain⟩ := chain_grows X.symm X.connected (N := 514) comb r2 (by omega)
          have Y := NoStay.step X r2
          exact lattice_of_chain Y.symm Y.connected chain r3 (by omega)

/-- **Theorem G**: without stays, every history from one edge has
L(80x, 16x) with x = 2^(2^j) in G'_{4130+j}. -/
theorem theorem_G : ∀ j G, NoStay (4129 + j) G →
    Nonempty (Sub (lattice (80 * 2 ^ (2 ^ j)) (16 * 2 ^ (2 ^ j))) G)
  | 0, _, h => starting_latticeS h
  | j + 1, _, h => by
    cases h with
    | step h r =>
      have ⟨φ⟩ := theorem_G j _ h
      have e : 2 ^ (2 ^ (j + 1)) = 2 ^ (2 ^ j) * 2 ^ (2 ^ j) := by
        rw [Nat.pow_succ, Nat.mul_two, Nat.pow_add]
      rw [e]
      exact squaresS h.symm h.connected r (Nat.two_pow_pos _) φ

theorem theorem_G_size (j : Nat) (G : Graph) (h : NoStay (4129 + j) G) (N : Nat)
    (size : HasSize G.V N) : 640 * (2 ^ (2 ^ j) * 2 ^ (2 ^ j)) ≤ N :=
  have ⟨φ⟩ := theorem_G j G h
  size_of_lattice φ size

end Graph
end Unfolding

#print axioms Unfolding.Graph.theorem_G_size
#print axioms Unfolding.Graph.stay_node_is_leaf
