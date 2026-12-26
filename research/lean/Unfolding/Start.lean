import Unfolding.Rooted

/-!
The starting case of Theorem D, by hand: two unfoldings of a large binary tree
give a large lattice, and every rooted history contains large binary trees.
-/

namespace Unfolding
namespace Graph

/-! ### The three graphs -/

/-- The binomial tree, as strictly decreasing lists of numbers below `n`: the
children of `l` put one larger number in front. -/
def increasing (n : Nat) : Graph where
  V := { l : List Nat // l.Pairwise (· > ·) ∧ ∀ x ∈ l, x < n }
  adj a b := (∃ x, b.val = x :: a.val) ∨ (∃ x, a.val = x :: b.val)
  start _ := False

/-- The binary tree of depth `D`: words of length at most `D`, newest letter first. -/
def tree (D : Nat) : Graph where
  V := { w : List Bool // w.length ≤ D }
  adj a b := (∃ x, b.val = x :: a.val) ∨ (∃ x, a.val = x :: b.val)
  start _ := False

/-- `b` is a child of the word of `a`. -/
def Child (a b : List Bool × Bool) : Prop := b.2 = false ∧ ∃ x, b.1 = x :: a.1

/-- The binary tree with a second copy `(w, true)` of every inner vertex, joined
to the same children. -/
def doubled (D : Nat) : Graph where
  V := { p : List Bool × Bool // p.1.length ≤ D ∧ (p.2 = true → p.1.length < D) }
  adj a b := Child a.val b.val ∨ Child b.val a.val
  start _ := False

/-! ### Entering a copy from outside -/

/-- A walk that never leaves `S`. -/
inductive WalkIn (G : Graph) (S : G.V → Prop) (u : G.V) : G.V → Prop
  | nil : WalkIn G S u u
  | cons {v w} : WalkIn G S u v → G.adj v w → S w → WalkIn G S u w

theorem WalkIn.trans {G : Graph} {S : G.V → Prop} {u v w : G.V} (p : WalkIn G S u v)
    (q : WalkIn G S v w) : WalkIn G S u w := by
  induction q with
  | nil => exact p
  | cons _ a s ih => exact .cons ih a s

theorem WalkIn.one {G : Graph} {S : G.V → Prop} {u v : G.V} (a : G.adj u v) (s : S v) :
    WalkIn G S u v := .cons .nil a s

/-- Continue a path along a walk in `S`; what is added stays in `S`. -/
theorem WalkIn.path {G : Graph} {S : G.V → Prop} {r z u : G.V} {t : List G.V}
    (p : (G.at_ r).IsPath (z :: t)) (sz : S z) (w : WalkIn G S z u) :
    S u ∧ ∃ l, (G.at_ r).IsPath (u :: l) ∧ ∀ y ∈ l, S y ∨ y ∈ t := by
  induction w with
  | nil => exact ⟨sz, t, p, fun _ h => Or.inr h⟩
  | @cons u v _ a sv ih =>
    obtain ⟨su, l, q, sub⟩ := ih
    refine ⟨sv, ?_⟩
    by_cases h : v ∈ u :: l
    · obtain ⟨x, y, e⟩ := List.append_of_mem h
      refine ⟨y, IsPath.suffix (G := G.at_ r) (x := v) (t := y) _ q ⟨x, e.symm⟩,
        fun a ha => ?_⟩
      have : a ∈ u :: l := by
        rw [e]; exact List.mem_append_right _ (List.mem_cons_of_mem _ ha)
      rcases List.mem_cons.mp this with rfl | this
      · exact Or.inl su
      · exact sub a this
    · refine ⟨u :: l, .step (G := G.at_ r) q a h, fun y hy => ?_⟩
      rcases List.mem_cons.mp hy with rfl | hy
      · exact Or.inl su
      · exact sub y hy

/-- `F` holds two disjoint copies of `C` whose roots can be reached from each
other without going through the copy that is being entered. -/
structure TwoCopies (C F : Graph) (c : C.V) where
  copy : Bool → Sub C F
  disjoint : ∀ x y, (copy false).f x ≠ (copy true).f y
  cross : ∀ (i : Bool) x, ∃ u,
    WalkIn F (fun v => ∀ y, (copy (!i)).f y ≠ v) ((copy i).f x) u ∧
    (∀ y, (copy (!i)).f y ≠ u) ∧ F.adj u ((copy (!i)).f c)

/-- If `G` contains two such copies, then from any root some path reaches the root
of one of them before touching the rest of that copy. -/
theorem enter {C F G : Graph} {c : C.V} (two : TwoCopies C F c) (φ : Sub F G)
    (conn : ∀ u v : G.V, Walk G u v) (r : G.V) :
    ∃ (ψ : Sub C G) (t : List G.V), (G.at_ r).IsPath (ψ.f c :: t) ∧ ∀ v ∈ t, ∀ x, ψ.f x ≠ v := by
  let S : G.V → Prop := fun v => ∃ i x, φ.f ((two.copy i).f x) = v
  obtain ⟨_, l, p, _⟩ := (conn r (φ.f ((two.copy false).f c))).hasPath
  obtain ⟨z, t, ⟨i, x, hz⟩, pz, away⟩ :=
    first_entry (G := G.at_ r) S _ p ⟨_, List.mem_cons_self, false, c, rfl⟩
  have apart : ∀ x y, (two.copy i).f x ≠ (two.copy (!i)).f y := by
    intro x y e
    cases i
    · exact two.disjoint x y e
    · exact two.disjoint y x e.symm
  let ψ : Sub C G := φ.comp (two.copy (!i))
  let T : G.V → Prop := fun v => ∀ y, ψ.f y ≠ v
  obtain ⟨u, walk, free, last⟩ := two.cross i x
  have carried : WalkIn G T z (φ.f u) := by
    rw [← hz]
    clear last free
    induction walk with
    | nil => exact .nil
    | cons _ a s ih => exact .cons ih (φ.adj _ _ a) fun y e => s y (φ.inj _ _ e)
  have zT : T z := fun y e => apart x y (φ.inj _ _ (hz.trans e.symm))
  have tT : ∀ v ∈ t, T v := fun v hv y e => away v hv ⟨!i, y, e⟩
  obtain ⟨uT, l', q, sub⟩ := carried.path pz zT
  have old : ∀ v ∈ φ.f u :: l', T v := by
    intro v hv
    rcases List.mem_cons.mp hv with rfl | hv
    · exact uT
    · exact (sub v hv).elim id (tT v)
  refine ⟨ψ, φ.f u :: l', .step (G := G.at_ r) q (φ.adj _ _ last) ?_, old⟩
  intro h
  exact old _ h c rfl

/-! ### Copies inside trees -/

theorem append_single {α} {x y : List α} {a b : α} (e : x ++ [a] = y ++ [b]) : x = y ∧ a = b := by
  have h := List.append_inj' e rfl
  exact ⟨h.1, (List.cons.inj h.2).1⟩

def treeCopy (D : Nat) (i : Bool) : Sub (tree D) (tree (D + 1)) where
  f w := ⟨w.val ++ [i], by have := w.property; simp; omega⟩
  inj a b e := Subtype.ext (append_single (congrArg Subtype.val e)).1
  adj a b h := by
    rcases h with ⟨x, h⟩ | ⟨x, h⟩
    · exact Or.inl ⟨x, by simp [h]⟩
    · exact Or.inr ⟨x, by simp [h]⟩

theorem not_eq (i : Bool) : i ≠ !i := by cases i <;> simp

def treeTwo (D : Nat) : TwoCopies (tree D) (tree (D + 1)) ⟨[], Nat.zero_le _⟩ where
  copy := treeCopy D
  disjoint x y e := Bool.noConfusion (append_single (congrArg Subtype.val e)).2
  cross i x := by
    let root : (tree (D + 1)).V := ⟨[], Nat.zero_le _⟩
    have free : ∀ y, (treeCopy D (!i)).f y ≠ root := by
      intro y e
      have := congrArg (fun v => v.val.length) e
      simp [treeCopy, root] at this
    have up : ∀ (w : List Bool) (h : w.length ≤ D),
        WalkIn (tree (D + 1)) (fun v => ∀ y, (treeCopy D (!i)).f y ≠ v)
          ((treeCopy D i).f ⟨w, h⟩) root := by
      intro w
      induction w with
      | nil => intro h; exact .one (Or.inr ⟨i, rfl⟩) free
      | cons a w ih =>
        intro h
        have h' : w.length ≤ D := by simp at h; omega
        refine (WalkIn.one (v := (treeCopy D i).f ⟨w, h'⟩) (Or.inr ⟨a, rfl⟩) ?_).trans (ih h')
        intro y e
        exact not_eq i (append_single (congrArg Subtype.val e)).2.symm
    exact ⟨root, up x.val x.property, free, Or.inl ⟨!i, rfl⟩⟩

def doubledCopy (D : Nat) (i : Bool) : Sub (doubled D) (doubled (D + 1)) where
  f p := ⟨(p.val.1 ++ [i], p.val.2), by
    have := p.property
    simp only [List.length_append, List.length_singleton]
    exact ⟨by omega, fun h => by have := this.2 h; omega⟩⟩
  inj a b e := by
    have e' := congrArg Subtype.val e
    simp only [Prod.mk.injEq] at e'
    exact Subtype.ext (Prod.ext (append_single e'.1).1 e'.2)
  adj a b h := by
    have key : ∀ p q : List Bool × Bool, Child p q → Child (p.1 ++ [i], p.2) (q.1 ++ [i], q.2) :=
      fun p q ⟨o, x, e⟩ => ⟨o, x, by simp [e]⟩
    exact h.elim (fun h => Or.inl (key _ _ h)) (fun h => Or.inr (key _ _ h))

def doubledTwo (D : Nat) :
    TwoCopies (doubled D) (doubled (D + 1)) ⟨([], false), Nat.zero_le _, by simp⟩ where
  copy := doubledCopy D
  disjoint x y e :=
    Bool.noConfusion (append_single (Prod.mk.inj (congrArg Subtype.val e)).1).2
  cross i x := by
    let root : (doubled (D + 1)).V := ⟨([], false), Nat.zero_le _, by simp⟩
    let S : (doubled (D + 1)).V → Prop := fun v => ∀ y, (doubledCopy D (!i)).f y ≠ v
    have free : S root := by
      intro y e
      have := congrArg (fun v => v.val.1.length) e
      simp [doubledCopy, root] at this
    have own : ∀ y, S ((doubledCopy D i).f y) := by
      intro y y' e
      exact not_eq i (append_single (Prod.mk.inj (congrArg Subtype.val e)).1).2.symm
    have up : ∀ (w : List Bool) (h : w.length ≤ D),
        WalkIn (doubled (D + 1)) S
          ((doubledCopy D i).f ⟨(w, false), h, by simp⟩) root := by
      intro w
      induction w with
      | nil => intro h; exact .one (Or.inr ⟨rfl, i, rfl⟩) free
      | cons a w ih =>
        intro h
        have h' : w.length ≤ D := by simp at h; omega
        exact (WalkIn.one (Or.inr ⟨rfl, a, rfl⟩) (own ⟨(w, false), h', by simp⟩)).trans (ih h')
    refine ⟨root, ?_, free, Or.inl ⟨rfl, !i, rfl⟩⟩
    obtain ⟨⟨w, b⟩, hw, hb⟩ := x
    cases b
    · exact up w hw
    · -- from a second copy, step down to a child first
      have lt : w.length < D := hb rfl
      have hc : (false :: w).length ≤ D := by simp; omega
      refine (WalkIn.one (v := (doubledCopy D i).f ⟨(false :: w, false), hc, by simp⟩)
        (Or.inl ⟨rfl, false, rfl⟩) (own _)).trans (up _ hc)

/-! ### Step 1: two-coloured graphs and binomial trees -/

/-- The arrows of `G` flip a colour. -/
def TwoColoured (G : Graph) : Prop := ∃ c : G.V → Nat, ∀ u v, G.adj u v → (c u + c v) % 2 = 1

theorem Rooted.twoColoured {k G} : Rooted k G → TwoColoured G
  | .point => ⟨fun _ => 0, fun _ _ h => h.elim⟩
  | .step _ _ => ⟨fun a => a.val.2, fun a b h => by
      show (a.val.2 + b.val.2) % 2 = 1
      rcases h with ⟨e, _⟩ | ⟨e, _⟩ <;> omega⟩

theorem path_parity {G : Graph} {c : G.V → Nat} (col : ∀ u v, G.adj u v → (c u + c v) % 2 = 1)
    {r v d} (h : (G.at_ r).HasPath v d) : (d + c r + c v) % 2 = 0 := by
  obtain ⟨l, p, rfl⟩ := h
  have key : ∀ m, (G.at_ r).IsPath m → ∀ v t, m = v :: t → (t.length + c r + c v) % 2 = 0 := by
    intro m q
    induction q with
    | @start x s =>
      intro v t e
      obtain ⟨rfl, rfl⟩ := List.cons.inj e
      rw [show x = r from s]
      show (0 + c r + c r) % 2 = 0
      omega
    | @step u w l _ a _ ih =>
      intro v t e
      cases e
      have := ih _ _ rfl
      have := col _ _ a
      show (l.length + 1 + c r + c w) % 2 = 0
      omega
  exact key _ p _ _ rfl

theorem least (P : Nat → Prop) : ∀ n, P n → ∃ m, P m ∧ ∀ k, P k → m ≤ k := by
  intro n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro h
    by_cases s : ∃ k, k < n ∧ P k
    · obtain ⟨k, lt, pk⟩ := s
      exact ih k lt pk
    · exact ⟨n, h, fun k pk => Nat.le_of_not_lt fun lt => s ⟨k, lt, pk⟩⟩

theorem toNat_cancel {n : Nat} {a b : Bool} (h : n + a.toNat = n + b.toNat) : a = b := by
  cases a <;> cases b <;> simp at h ⊢

/-- One step carries the binomial tree of order `k` to the one of order `k + 1`,
for any connected two-coloured `G` and any root. -/
theorem increasing_step {k : Nat} {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v)
    (two : TwoColoured G) (r : G.V) (ψ : Sub (increasing k) G) :
    Nonempty (Sub (increasing (k + 1)) (G.grow r)) := by
    obtain ⟨c, col⟩ := two
    -- the distance from the root
    have far : ∀ v, ∃ d, (G.at_ r).HasPath v d ∧ ∀ e, (G.at_ r).HasPath v e → d ≤ e := by
      intro v
      obtain ⟨d, p⟩ := (conn r v).hasPath
      exact least _ d p
    let δ : G.V → Nat := fun v => Classical.choose (far v)
    have reach : ∀ v, (G.at_ r).HasPath v (δ v) := fun v => (Classical.choose_spec (far v)).1
    have near : ∀ u v, G.adj u v → δ v ≤ δ u + 1 := by
      intro u v a
      obtain ⟨l, p, len⟩ := reach u
      have len' : @List.length G.V l = δ u := len
      have w : ∃ d, d ≤ δ u + 1 ∧ (G.at_ r).HasPath v d := by
        by_cases m : v ∈ u :: l
        · obtain ⟨s, t, e⟩ := List.append_of_mem m
          refine ⟨t.length, ?_, t,
            IsPath.suffix (G := G.at_ r) (x := v) (t := t) _ p ⟨s, e.symm⟩, rfl⟩
          have suffix : v :: t <:+ u :: l := ⟨s, e.symm⟩
          exact Nat.le_succ_of_le (Nat.le_trans (Nat.le_of_succ_le_succ suffix.length_le)
            (Nat.le_of_eq len'))
        · exact ⟨_, Nat.le_refl _, u :: l, .step (G := G.at_ r) p a m, by
            exact congrArg (· + 1) len'⟩
      obtain ⟨d, le, q⟩ := w
      exact Nat.le_trans ((Classical.choose_spec (far v)).2 d q) le
    have next : ∀ u v, G.adj u v → δ v = δ u + 1 ∨ δ u = δ v + 1 := by
      intro u v a
      have := near u v a
      have := near v u (s _ _ a)
      have := path_parity col (reach u)
      have := path_parity col (reach v)
      have := col u v a
      omega
    -- the old tree at depth δ, its new leaves one deeper
    have old : ∀ x : (Graph.increasing (k + 1)).V, x.val.head? ≠ some k →
        ∀ y ∈ x.val, y < k := by
      intro ⟨l, dec, lt⟩ hd y hy
      cases l with
      | nil => simp at hy
      | cons a l =>
        have a1 := lt a (by simp)
        have a2 : a ≠ k := fun e => hd (by simp [e])
        rcases List.mem_cons.mp hy with rfl | hy
        · omega
        · have := List.rel_of_pairwise_cons dec hy; omega
    have tail : ∀ x : (Graph.increasing (k + 1)).V, x.val.head? = some k →
        x.val.tail.Pairwise (· > ·) ∧ (∀ y ∈ x.val.tail, y < k) ∧ x.val = k :: x.val.tail := by
      intro ⟨l, dec, lt⟩ hd
      cases l with
      | nil => simp at hd
      | cons a l =>
        simp only [List.head?_cons, Option.some.injEq] at hd
        subst hd
        exact ⟨(List.pairwise_cons.mp dec).2, fun y hy => List.rel_of_pairwise_cons dec hy, rfl⟩
    -- where a list goes: a vertex of the old tree and whether it is a new leaf
    have split : ∀ x : (Graph.increasing (k + 1)).V, ∃ p : (Graph.increasing k).V × Bool,
        x.val = (if p.2 then k :: p.1.val else p.1.val) := by
      intro x
      by_cases hd : x.val.head? = some k
      · obtain ⟨a, b, e⟩ := tail x hd
        exact ⟨(⟨_, a, b⟩, true), by simpa using e⟩
      · exact ⟨(⟨x.val, x.property.1, old x hd⟩, false), by simp⟩
    let g := fun x => Classical.choose (split x)
    have eg : ∀ x, x.val = (if (g x).2 then k :: (g x).1.val else (g x).1.val) :=
      fun x => Classical.choose_spec (split x)
    let depth := fun x => δ (ψ.f (g x).1) + (g x).2.toNat
    have node : ∀ x, (G.at_ r).Node (ψ.f (g x).1) (depth x) := by
      intro x
      simp only [depth]
      cases (g x).2
      · exact (reach _).node
      · exact Or.inr ⟨_, _, rfl, reach _, Or.inl rfl⟩
    refine ⟨⟨fun x => ⟨(ψ.f (g x).1, depth x), node x⟩, ?_, ?_⟩⟩
    · intro x y e
      have e' := congrArg Subtype.val e
      have e1 : ψ.f (g x).1 = ψ.f (g y).1 := congrArg Prod.fst e'
      have e2 : depth x = depth y := congrArg Prod.snd e'
      have v := ψ.inj _ _ e1
      have b : (g x).2 = (g y).2 := by
        simp only [depth, v] at e2
        exact toNat_cancel e2
      apply Subtype.ext
      rw [eg x, eg y, v, b]
    · have key : ∀ x y : (Graph.increasing (k + 1)).V, ∀ a, y.val = a :: x.val →
          (G.grow r).adj ⟨(ψ.f (g x).1, depth x), node x⟩ ⟨(ψ.f (g y).1, depth y), node y⟩ := by
        intro x y a e
        have ex := eg x
        have ey := eg y
        have small : ∀ z : (Graph.increasing k).V, ∀ l, z.val ≠ k :: l := by
          intro z l h
          exact Nat.lt_irrefl k (z.property.2 k (by simp [h]))
        -- `x` is not a new leaf, since nothing lies below a leaf
        have xo : (g x).2 = false := by
          cases hb : (g x).2
          · rfl
          · rw [hb, if_pos rfl] at ex
            have d := y.property.1
            rw [e, ex] at d
            have := List.rel_of_pairwise_cons d (List.mem_cons_self)
            have := y.property.2 a (by simp [e])
            omega
        rw [xo, if_neg (by simp)] at ex
        have dx : depth x = δ (ψ.f (g x).1) := by simp [depth, xo]
        cases hb : (g y).2
        · rw [hb, if_neg (by simp), e, ex] at ey
          have dy : depth y = δ (ψ.f (g y).1) := by simp [depth, hb]
          have adj : G.adj (ψ.f (g x).1) (ψ.f (g y).1) :=
            ψ.adj _ _ (Or.inl ⟨a, ey.symm⟩)
          rcases next _ _ adj with h | h
          · exact Or.inl ⟨by show depth y = depth x + 1; omega,
              by have q := reach (ψ.f (g x).1); rw [← dx] at q; exact q, Or.inr adj⟩
          · exact Or.inr ⟨by show depth x = depth y + 1; omega,
              by have q := reach (ψ.f (g y).1); rw [← dy] at q; exact q,
              Or.inr (s _ _ adj)⟩
        · rw [hb, if_pos rfl, e, ex] at ey
          have v : (g y).1 = (g x).1 := Subtype.ext (List.cons.inj ey).2.symm
          have dy : depth y = depth x + 1 := by simp [depth, hb, v, xo]
          exact Or.inl ⟨dy, by have q := reach (ψ.f (g x).1); rw [← dx] at q; exact q,
            Or.inl (congrArg ψ.f v)⟩
      intro x y h
      rcases h with ⟨a, e⟩ | ⟨a, e⟩
      · exact key x y a e
      · exact Or.symm (key y x a e)

/-- **Universality**: G_{k+1} contains the binomial tree of order `k`. -/
theorem Rooted.increasing {k G} : Rooted k G → Nonempty (Sub (increasing k) G)
  | .point => ⟨⟨fun _ => (), fun a b _ => by
      have nil : ∀ x : (Graph.increasing 0).V, x.val = [] := by
        intro x
        match e : x.val with
        | [] => rfl
        | y :: _ => exact absurd (x.property.2 y (by simp [e])) (Nat.not_lt_zero _)
      exact Subtype.ext ((nil a).trans (nil b).symm), fun a b h => by
      rcases h with ⟨x, e⟩ | ⟨x, e⟩
      · exact absurd (b.property.2 x (by simp [e])) (Nat.not_lt_zero _)
      · exact absurd (a.property.2 x (by simp [e])) (Nat.not_lt_zero _)⟩⟩
  | .step h r =>
    have ⟨ψ⟩ := Rooted.increasing h
    increasing_step h.symm h.connected h.twoColoured r ψ

/-- The binary tree inside the binomial tree. -/
def code : List Bool → List Nat
  | [] => []
  | a :: w => (2 * w.length + a.toNat) :: code w

theorem code_lt : ∀ w, ∀ x ∈ code w, x < 2 * w.length
  | [], x, h => by simp [code] at h
  | a :: w, x, h => by
    rcases List.mem_cons.mp h with rfl | h
    · cases a <;> simp <;> omega
    · have := code_lt w x h
      simp only [List.length_cons]; omega

theorem code_decreasing : ∀ w, (code w).Pairwise (· > ·)
  | [] => List.Pairwise.nil
  | a :: w => List.pairwise_cons.mpr
      ⟨fun x h => by have := code_lt w x h; show _ > x; omega, code_decreasing w⟩

theorem code_inj : ∀ v w, code v = code w → v = w
  | [], [], _ => rfl
  | [], _ :: _, h => by simp [code] at h
  | _ :: _, [], h => by simp [code] at h
  | a :: v, b :: w, h => by
    obtain ⟨h1, h2⟩ := List.cons.inj h
    have := code_inj v w h2
    subst this
    have : a = b := by cases a <;> cases b <;> simp_all
    rw [this]

def treeInIncreasing (D : Nat) : Sub (tree D) (increasing (2 * D)) where
  f w := ⟨code w.val, code_decreasing _, fun x h => by
    have := code_lt _ _ h
    have := w.property
    omega⟩
  inj a b e := Subtype.ext (code_inj _ _ (congrArg Subtype.val e))
  adj a b h := by
    rcases h with ⟨x, e⟩ | ⟨x, e⟩
    · exact Or.inl ⟨2 * a.val.length + x.toNat, by show code b.val = _; rw [e]; rfl⟩
    · exact Or.inr ⟨2 * b.val.length + x.toNat, by show code a.val = _; rw [e]; rfl⟩

/-! ### Step 2: unfolding a binary tree gives a doubled tree -/

theorem doubled_of_tree {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) (r : G.V)
    {D : Nat} (φ : Sub (tree (D + 1)) G) : Nonempty (Sub (doubled D) (G.grow r)) := by
  obtain ⟨ψ, t, p, away⟩ := enter (treeTwo D) φ conn r
  -- every word of the subtree is reached at its own depth
  have down : ∀ (w : List Bool) (h : w.length ≤ D), ∃ l,
      (G.at_ r).IsPath (ψ.f ⟨w, h⟩ :: l) ∧ l.length = t.length + w.length ∧
      ∀ v ∈ l, ∀ x, ψ.f x = v → x.val.length < w.length := by
    intro w
    induction w with
    | nil => intro h; exact ⟨t, p, rfl, fun v hv x e => absurd e (away v hv x)⟩
    | cons a w ih =>
      intro h
      have h' : w.length ≤ D := by simp at h; omega
      obtain ⟨l, q, len, short⟩ := ih h'
      have adj : G.adj (ψ.f ⟨w, h'⟩) (ψ.f ⟨a :: w, h⟩) := ψ.adj _ _ (Or.inl ⟨a, rfl⟩)
      have longer : ∀ v ∈ ψ.f ⟨w, h'⟩ :: l, ∀ x, ψ.f x = v → x.val.length < (a :: w).length := by
        intro v hv x e
        rcases List.mem_cons.mp hv with rfl | hv
        · rw [ψ.inj _ _ e]; simp
        · have := short v hv x e; simp only [List.length_cons]; omega
      refine ⟨_, .step (G := G.at_ r) q adj (fun m => ?_), congrArg (· + 1) len, longer⟩
      exact Nat.lt_irrefl _ (longer _ m ⟨a :: w, h⟩ rfl)
  have path : ∀ w h, (G.at_ r).HasPath (ψ.f ⟨w, h⟩) (t.length + w.length) := by
    intro w h
    obtain ⟨l, q, len, _⟩ := down w h
    exact ⟨l, q, len⟩
  have lenD : ∀ x : (doubled D).V, x.val.1.length ≤ D := fun x => x.property.1
  let depth : (doubled D).V → Nat := fun x => t.length + x.val.1.length + 2 * x.val.2.toNat
  have node : ∀ x : (doubled D).V, (G.at_ r).Node (ψ.f ⟨x.val.1, lenD x⟩) (depth x) := by
    intro ⟨⟨w, b⟩, hw, hb⟩
    cases b
    · exact (path w hw).node
    · -- come back up from a child
      have lt : w.length < D := hb rfl
      have hc : (false :: w).length ≤ D := by simp; omega
      refine Or.inr ⟨_, t.length + (false :: w).length, ?_, path _ hc,
        Or.inr (ψ.adj _ _ (Or.inr ⟨false, rfl⟩))⟩
      show t.length + w.length + 2 = t.length + (w.length + 1) + 1
      omega
  refine ⟨⟨fun x => ⟨(_, _), node x⟩, ?_, ?_⟩⟩
  · intro x y e
    have e' := congrArg Subtype.val e
    have e1 : ψ.f ⟨x.val.1, lenD x⟩ = ψ.f ⟨y.val.1, lenD y⟩ := congrArg Prod.fst e'
    have e2 : depth x = depth y := congrArg Prod.snd e'
    have w : x.val.1 = y.val.1 := congrArg Subtype.val (ψ.inj _ _ e1)
    have b : x.val.2 = y.val.2 := by
      simp only [depth, w] at e2
      revert e2
      cases x.val.2 <;> cases y.val.2 <;> simp
    exact Subtype.ext (Prod.ext w b)
  · have key : ∀ x y : (doubled D).V, Child x.val y.val →
        (G.grow r).adj ⟨(_, _), node x⟩ ⟨(_, _), node y⟩ := by
      intro x y ⟨o, a, e⟩
      have dy : depth y = t.length + x.val.1.length + 1 := by
        simp only [depth, o, e, List.length_cons, Bool.toNat_false]; omega
      have adj : G.adj (ψ.f ⟨x.val.1, lenD x⟩) (ψ.f ⟨y.val.1, lenD y⟩) :=
        ψ.adj _ _ (Or.inl ⟨a, e⟩)
      by_cases hb : x.val.2 = false
      · have dx : depth x = t.length + x.val.1.length := by simp [depth, hb]
        exact Or.inl ⟨by show depth y = depth x + 1; omega,
          by have q := path x.val.1 (lenD x); rw [← dx] at q; exact q, Or.inr adj⟩
      · replace hb : x.val.2 = true := by simpa using hb
        have dx : depth x = t.length + x.val.1.length + 2 := by simp [depth, hb]
        have py := path y.val.1 (lenD y)
        rw [show t.length + y.val.1.length = depth y by rw [dy, e, List.length_cons]; omega] at py
        exact Or.inr ⟨by show depth x = depth y + 1; omega, py, Or.inr (s _ _ adj)⟩
    intro x y h
    rcases h with h | h
    · exact key x y h
    · exact Or.symm (key y x h)

/-! ### Step 3: unfolding a doubled tree gives a lattice -/

theorem lattice_of_doubled {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) (r : G.V)
    {D M H b : Nat} (even : M % 2 = 0) (mpos : 1 ≤ M) (hpos : 1 ≤ H) (deep : b + M ≤ D)
    (wide : H + M ≤ 2 * b + 1) (φ : Sub (doubled (D + 1)) G) :
    Nonempty (Sub (lattice M H) (G.grow r)) := by
  obtain ⟨ψ, t, p, away⟩ := enter (doubledTwo D) φ conn r
  -- the spine of the tree, and its vertex `(w, c)`
  let spine : Nat → List Bool := fun n => List.replicate n false
  have len : ∀ n, (spine n).length = n := fun n => List.length_replicate
  have orig : ∀ w : List Bool, w.length ≤ D → (w, false).1.length ≤ D ∧
      ((w, false).2 = true → (w, false).1.length < D) := fun w h => ⟨h, by simp⟩
  let o : (w : List Bool) → w.length ≤ D → G.V := fun w h => ψ.f ⟨(w, false), orig w h⟩
  -- the spine vertex at depth `n` is reached with `n + 2m` steps, for every `m ≤ n`
  have many : ∀ n (hn : n ≤ D) m, m ≤ n → ∃ l,
      (G.at_ r).IsPath (o (spine n) (by rw [len]; exact hn) :: l) ∧
      l.length = t.length + n + 2 * m ∧
      ∀ v ∈ l, ∀ x, ψ.f x = v → x.val.1.length + x.val.2.toNat ≤ n := by
    intro n
    induction n with
    | zero =>
      intro _ m hm
      have : m = 0 := by omega
      subst this
      exact ⟨t, p, rfl, fun v hv x e => absurd e (away v hv x)⟩
    | succ n ih =>
      intro hn m hm
      have hn' : n ≤ D := by omega
      have hw : (spine n).length ≤ D := by rw [len]; exact hn'
      have hc : (false :: spine n).length ≤ D := by simp [len]; omega
      have hs : (true :: spine n).length ≤ D := by simp [len]; omega
      let here : (doubled D).V := ⟨(spine n, false), orig _ hw⟩
      let next : (doubled D).V := ⟨(false :: spine n, false), orig _ hc⟩
      let side : (doubled D).V := ⟨(true :: spine n, false), orig _ hs⟩
      let back : (doubled D).V := ⟨(spine n, true), hw, fun _ => by
        show (spine n).length < D
        rw [len]; omega⟩
      show ∃ l, (G.at_ r).IsPath (ψ.f next :: l) ∧ l.length = t.length + (n + 1) + 2 * m ∧
        ∀ v ∈ l, ∀ x, ψ.f x = v → x.val.1.length + x.val.2.toNat ≤ n + 1
      have edge : ∀ x y : (doubled D).V, Child x.val y.val ∨ Child y.val x.val →
          G.adj (ψ.f x) (ψ.f y) := fun x y h => ψ.adj x y h
      -- a vertex further out than everything on the path is new
      have fresh : ∀ (l : List G.V) (y : (doubled D).V) (k : Nat),
          (∀ v ∈ l, ∀ x, ψ.f x = v → x.val.1.length + x.val.2.toNat ≤ k) →
          k < y.val.1.length + y.val.2.toNat → ψ.f y ∉ l := by
        intro l y k h lt m
        have := h _ m y rfl
        omega
      have grow : ∀ (l : List G.V) (y : (doubled D).V) (k k' : Nat),
          (∀ v ∈ l, ∀ x, ψ.f x = v → x.val.1.length + x.val.2.toNat ≤ k) → k ≤ k' →
          y.val.1.length + y.val.2.toNat ≤ k' →
          ∀ v ∈ ψ.f y :: l, ∀ x, ψ.f x = v → x.val.1.length + x.val.2.toNat ≤ k' := by
        intro l y k k' h le hy v hv x e
        rcases List.mem_cons.mp hv with rfl | hv
        · rw [ψ.inj _ _ e]; exact hy
        · exact Nat.le_trans (h v hv x e) le
      have nx : next.val.1.length + next.val.2.toNat = n + 1 := by simp [next, len]
      have hx : here.val.1.length + here.val.2.toNat = n := by simp [here, len]
      have sx : side.val.1.length + side.val.2.toNat = n + 1 := by simp [side, len]
      have bx : back.val.1.length + back.val.2.toNat = n + 1 := by simp [back, len]
      by_cases direct : m ≤ n
      · obtain ⟨l, q, ll, short⟩ := ih hn' m direct
        have longer := grow l here n n short (Nat.le_refl _) (by omega)
        refine ⟨ψ.f here :: l, .step (G := G.at_ r) q
          (edge here next (Or.inl ⟨rfl, false, rfl⟩))
          (fresh _ next n longer (by omega)), (congrArg (· + 1) ll).trans (by omega),
          fun v hv x e => Nat.le_succ_of_le (longer v hv x e)⟩
      · -- the detour: a side child, then the second copy of the parent
        obtain ⟨l, q, ll, short⟩ := ih hn' (m - 1) (by omega)
        have l1 := grow l here n n short (Nat.le_refl _) (by omega)
        have q1 := IsPath.step (G := G.at_ r) q (edge here side (Or.inl ⟨rfl, true, rfl⟩))
          (fresh _ side n l1 (by omega))
        have l2 := grow _ side n (n + 1) l1 (by omega) (by omega)
        have q2 := IsPath.step (G := G.at_ r) q1 (edge side back (Or.inr ⟨rfl, true, rfl⟩))
          (by
            intro mem
            rcases List.mem_cons.mp mem with e | mem
            · exact Bool.noConfusion (Prod.mk.inj (congrArg Subtype.val (ψ.inj _ _ e))).2
            · exact fresh _ back n l1 (by omega) mem)
        have l3 := grow _ back (n + 1) (n + 1) l2 (Nat.le_refl _) (by omega)
        refine ⟨_, .step (G := G.at_ r) q2 (edge back next (Or.inl ⟨rfl, false, rfl⟩)) ?_,
          (congrArg (· + 3) ll).trans (by omega), l3⟩
        intro mem
        rcases List.mem_cons.mp mem with e | mem
        · exact Bool.noConfusion (Prod.mk.inj (congrArg Subtype.val (ψ.inj _ _ e))).2
        rcases List.mem_cons.mp mem with e | mem
        · have := (Prod.mk.inj (congrArg Subtype.val (ψ.inj _ _ e))).1
          exact Bool.noConfusion (List.cons.inj this).1
        · exact fresh _ next n l1 (by omega) mem
  -- Lemma 0 along the spine, from depth `b` on
  have fits : ∀ i, (spine (b + min i M)).length ≤ D := fun i => by rw [len]; omega
  let q : Nat → G.V := fun i => o (spine (b + min i M)) (fits i)
  refine lemma0 (G := G.at_ r) s M H (t.length + b + M) mpos hpos q ?_ ?_ ?_
  · intro i hi
    refine ψ.adj _ _ (Or.inl ⟨rfl, false, ?_⟩)
    show spine (b + min (i + 1) M) = false :: spine (b + min i M)
    rw [Nat.min_eq_left (by omega), Nat.min_eq_left (by omega)]
    exact List.replicate_succ
  · intro i j hi hj e
    have := congrArg (fun x => x.val.1.length) (ψ.inj _ _ e)
    simp only [len] at this
    omega
  · intro i d hi lo high par
    have e : min i M = i := Nat.min_eq_left hi
    obtain ⟨m, hm⟩ : ∃ m, d = t.length + (b + i) + 2 * m :=
      ⟨(d - (t.length + (b + i))) / 2, by omega⟩
    obtain ⟨l, p, ll, _⟩ := many (b + i) (by omega) m (by omega)
    refine ⟨l, ?_, by omega⟩
    have : q i = o (spine (b + i)) (by rw [len]; omega) := by simp only [q, e]
    rw [this]
    exact p

/-! ### Theorem D -/

/-- **The starting case**: from G_519 on, every rooted history contains
L(160, 32). -/
theorem starting_lattice {G : Graph} (h : Rooted 518 G) :
    Nonempty (Sub (lattice 160 32) G) := by
  cases h with
  | @step _ G₂ h₂ r₂ =>
    cases h₂ with
    | @step _ G₁ h₁ r₁ =>
      have ⟨φ⟩ := h₁.increasing
      have tree := φ.comp (treeInIncreasing 258)
      have ⟨d⟩ := doubled_of_tree h₁.symm h₁.connected r₁ (D := 257) tree
      have h₂ := Rooted.step h₁ r₁
      exact lattice_of_doubled h₂.symm h₂.connected r₂ (D := 256) (b := 96) (by omega) (by omega)
        (by omega) (by omega) (by omega) d

/-- **Theorem D**. In every rooted history, G_{519+j} contains L(80x, 16x) with
x = 2^(2^j). -/
theorem theorem_D (j : Nat) (G : Graph) (h : Rooted (518 + j) G) :
    Nonempty (Sub (lattice (80 * 2 ^ (2 ^ j)) (16 * 2 ^ (2 ^ j))) G) :=
  theorem_D_of_start (fun _ => starting_lattice) j G h

/-- |G_{519+j}| ≥ 640 · 4^(2^j), whatever the roots. -/
theorem theorem_D_size (j : Nat) (G : Graph) (h : Rooted (518 + j) G) (N : Nat)
    (size : HasSize G.V N) : 640 * (2 ^ (2 ^ j) * 2 ^ (2 ^ j)) ≤ N := by
  have ⟨φ⟩ := theorem_D j G h
  exact size_of_lattice φ size

end Graph
end Unfolding
