import Unfolding.Basic

/-!
The lattice L(M, H), its paths, and Lemmas 0 to 2 of `docs/growth/rooted-growth.md`.
-/

namespace Unfolding

/-- Two lattice points are joined when both coordinates differ by one. -/
def Diag (p q : Nat × Nat) : Prop :=
  (q.1 = p.1 + 1 ∨ p.1 = q.1 + 1) ∧ (q.2 = p.2 + 1 ∨ p.2 = q.2 + 1)

/-- L(M, H): the points `(i, y)` with `i ≤ M`, `y ≤ H` and `i + y` even. -/
def lattice (M H : Nat) : Graph where
  V := { p : Nat × Nat // p.1 ≤ M ∧ p.2 ≤ H ∧ (p.1 + p.2) % 2 = 0 }
  adj a b := Diag a.val b.val
  start _ := False

/-- `F` is a subgraph of `G`, forgetting the starting vertices. -/
structure Sub (F G : Graph) where
  f : F.V → G.V
  inj : ∀ a b, f a = f b → a = b
  adj : ∀ a b, F.adj a b → G.adj (f a) (f b)

def Sub.comp {A B C : Graph} (ψ : Sub B C) (φ : Sub A B) : Sub A C where
  f x := ψ.f (φ.f x)
  inj _ _ h := φ.inj _ _ (ψ.inj _ _ h)
  adj _ _ h := ψ.adj _ _ (φ.adj _ _ h)

/-- A smaller lattice sits in the corner of a larger one. -/
def Sub.lattice {M H M' H' : Nat} (m : M ≤ M') (h : H ≤ H') : Sub (lattice M H) (lattice M' H') where
  f a := ⟨a.val, Nat.le_trans a.property.1 m, Nat.le_trans a.property.2.1 h, a.property.2.2⟩
  inj _ _ e := Subtype.ext (congrArg (fun x => x.val) e)
  adj _ _ a := a

/-- Reflect the columns. -/
def flipColumns (M H : Nat) (even : M % 2 = 0) : Sub (lattice M H) (lattice M H) where
  f a := ⟨(M - a.val.1, a.val.2), by have := a.property; simp only; omega⟩
  inj a b e := by
    have e' := congrArg Subtype.val e
    simp only [Prod.mk.injEq] at e'
    have := a.property
    have := b.property
    exact Subtype.ext (Prod.ext (by omega) e'.2)
  adj a b h := by
    have := a.property
    have := b.property
    change Diag a.val b.val at h
    show Diag (M - a.val.1, a.val.2) (M - b.val.1, b.val.2)
    unfold Diag at h ⊢
    simp only
    omega

/-- Reflect the rows. -/
def flipRows (M H : Nat) (even : H % 2 = 0) : Sub (lattice M H) (lattice M H) where
  f a := ⟨(a.val.1, H - a.val.2), by have := a.property; simp only; omega⟩
  inj a b e := by
    have e' := congrArg Subtype.val e
    simp only [Prod.mk.injEq] at e'
    have := a.property
    have := b.property
    exact Subtype.ext (Prod.ext e'.1 (by omega))
  adj a b h := by
    have := a.property
    have := b.property
    change Diag a.val b.val at h
    show Diag (a.val.1, H - a.val.2) (b.val.1, H - b.val.2)
    unfold Diag at h ⊢
    simp only
    omega

/-! ## Paths in the lattice -/

/-- A self-avoiding path of `n` steps from `a` to `b` in rows `0 … H`. It stays
between the columns of its ends and reaches the column of `b` only at `b`, so
two such paths can be joined. -/
structure Run (H : Nat) (a b : Nat × Nat) (n : Nat) where
  f : Nat → Nat × Nat
  first : f 0 = a
  last : f n = b
  step : ∀ i, i < n → Diag (f i) (f (i + 1))
  inj : ∀ i j, i ≤ n → j ≤ n → f i = f j → i = j
  rows : ∀ i, i ≤ n → (f i).2 ≤ H
  left : ∀ i, i ≤ n → a.1 ≤ (f i).1
  right : ∀ i, i ≤ n → (f i).1 ≤ b.1
  meets : ∀ i, i ≤ n → (f i).1 = b.1 → i = n

namespace Run

variable {H : Nat} {a b c : Nat × Nat} {n m : Nat}

def append (p : Run H a b n) (q : Run H b c m) : Run H a c (n + m) := by
  have pq : p.f n = q.f 0 := by rw [p.last, q.first]
  have ab : a.1 ≤ b.1 := by
    have := p.left n (Nat.le_refl _); rwa [p.last] at this
  have bc : b.1 ≤ c.1 := by
    have := q.right 0 (Nat.zero_le _); rwa [q.first] at this
  -- a point of the second part that is not its first is to the right of the first part
  have apart : ∀ i j, i ≤ n → 0 < j → j ≤ m → p.f i ≠ q.f j := by
    intro i j hi hj hjm e
    have h1 := p.right i hi
    have h2 := q.left j hjm
    have h3 : (p.f i).1 = b.1 := by rw [e] at h1 ⊢; omega
    have : i = n := p.meets i hi h3
    subst this
    rw [pq] at e
    have := q.inj 0 j (Nat.zero_le _) hjm e
    omega
  refine
    { f := fun i => if i ≤ n then p.f i else q.f (i - n)
      first := by simp [p.first]
      last := ?_
      step := ?_
      inj := ?_
      rows := ?_
      left := ?_
      right := ?_
      meets := ?_ }
  · split
    · have : m = 0 := by omega
      subst this
      rw [Nat.add_zero, pq]; exact q.last
    · rw [Nat.add_sub_cancel_left]; exact q.last
  · intro i hi
    by_cases h : i < n
    · have h1 : i ≤ n := by omega
      have h2 : i + 1 ≤ n := by omega
      simp only [h1, h2, ite_true]
      exact p.step i h
    · have h2 : ¬ i + 1 ≤ n := by omega
      have e : (if i ≤ n then p.f i else q.f (i - n)) = q.f (i - n) := by
        split
        · have : i = n := by omega
          subst this; rw [Nat.sub_self]; exact pq
        · rfl
      simp only [h2, ite_false, e]
      rw [show i + 1 - n = i - n + 1 by omega]
      exact q.step _ (by omega)
  · intro i j hi hj e
    by_cases h : i ≤ n <;> by_cases k : j ≤ n <;> simp only [h, k, ite_true, ite_false] at e
    · exact p.inj _ _ h k e
    · exact absurd e (apart i (j - n) h (by omega) (by omega))
    · exact absurd e.symm (apart j (i - n) k (by omega) (by omega))
    · have := q.inj (i - n) (j - n) (by omega) (by omega) e; omega
  · intro i hi
    split
    · exact p.rows i (by omega)
    · exact q.rows _ (by omega)
  · intro i hi
    split
    · exact p.left i (by omega)
    · exact Nat.le_trans ab (q.left _ (by omega))
  · intro i hi
    split
    · exact Nat.le_trans (p.right i (by omega)) bc
    · exact q.right _ (by omega)
  · intro i hi
    split
    · rename_i h
      intro e
      have h1 := p.right i h
      have : i = n := p.meets i h (by omega)
      subst this
      rw [pq] at e
      have := q.meets 0 (Nat.zero_le _) e
      omega
    · intro e
      have := q.meets (i - n) (by omega) e
      omega

/-- A path that moves one column to the right at every step. -/
def eastward (c n : Nat) (row : Nat → Nat) (rows : ∀ i, i ≤ n → row i ≤ H)
    (step : ∀ i, i < n → row (i + 1) = row i + 1 ∨ row i = row (i + 1) + 1) :
    Run H (c, row 0) (c + n, row n) n where
  f i := (c + i, row i)
  first := rfl
  last := rfl
  step i hi := ⟨Or.inl (by simp only; omega), step i hi⟩
  inj i j _ _ e := by have := (Prod.mk.inj e).1; omega
  rows := rows
  left _ _ := Nat.le_add_right _ _
  right i hi := by simp only; omega
  meets i hi e := by simp only at e; omega

def cast {a' b' : Nat × Nat} {n' : Nat} (p : Run H a b n) (ea : a = a') (eb : b = b')
    (en : n = n') : Run H a' b' n' := ea ▸ eb ▸ en ▸ p

/-- Straight down to row 0. -/
def descend (c y : Nat) (h : y ≤ H) : Run H (c, y) (c + y, 0) y :=
  (eastward c y (fun i => y - i) (fun i _ => by omega) (fun i hi => by omega)).cast
    (by simp) (by simp) rfl

/-- From row 0 to any row `y`, `d` columns further on. -/
def reach (e d y : Nat) (one : 1 ≤ H) (hy : y ≤ H) (le : y ≤ d) (par : (d - y) % 2 = 0) :
    Run H (e, 0) (e + d, y) d := by
  let row : Nat → Nat := fun i =>
    if i ≤ y then i else if (i - y) % 2 = 0 then y else if y < H then y + 1 else y - 1
  have r0 : row 0 = 0 := by simp [row]
  have rd : row d = y := by
    simp only [row]
    by_cases h : d ≤ y
    · rw [if_pos h]; omega
    · rw [if_neg h, if_pos par]
  refine (eastward (H := H) e d row ?_ ?_).cast (by rw [r0]) (by rw [rd]) rfl
  · intro i _
    simp only [row]
    split
    · omega
    · split
      · omega
      · split <;> omega
  · intro i _
    simp only [row]
    by_cases h : i ≤ y
    · by_cases h' : i + 1 ≤ y
      · rw [if_pos h, if_pos h']; omega
      · have : i = y := by omega
        subst this
        have p : ¬ (i + 1 - i) % 2 = 0 := by omega
        simp only [h, h', p, ite_true, ite_false]
        split <;> omega
    · have h' : ¬ i + 1 ≤ y := by omega
      simp only [h, h', ite_false]
      by_cases p : (i - y) % 2 = 0
      · have q : ¬ (i + 1 - y) % 2 = 0 := by omega
        simp only [p, q, ite_true, ite_false]
        split <;> omega
      · have q : (i + 1 - y) % 2 = 0 := by omega
        simp only [p, q, ite_true, ite_false]
        split <;> omega

/-- One tooth: down two columns to row `t`, across at row `t + 1`, back up. -/
def tooth (c t : Nat) (pos : 1 ≤ t) (lt : t < H) : Run H (c, 0) (c + 4, 0) (2 * t + 2) := by
  let g : Nat → Nat × Nat := fun i =>
    if i ≤ t then (c + i % 2, i)
    else if i = t + 1 then (c + 1 + t % 2, t + 1)
    else if i ≤ 2 * t + 1 then (c + 2 + (2 * t + 2 - i) % 2, 2 * t + 2 - i)
    else (c + 4, 0)
  -- the four stretches of the tooth
  have spec : ∀ i, i ≤ 2 * t + 2 →
      (i ≤ t ∧ (g i).1 = c + i % 2 ∧ (g i).2 = i) ∨
      (i = t + 1 ∧ (g i).1 = c + 1 + t % 2 ∧ (g i).2 = t + 1) ∨
      (t + 2 ≤ i ∧ i ≤ 2 * t + 1 ∧ (g i).1 = c + 2 + (2 * t + 2 - i) % 2 ∧
        (g i).2 = 2 * t + 2 - i) ∨
      (i = 2 * t + 2 ∧ (g i).1 = c + 4 ∧ (g i).2 = 0) := by
    intro i hi
    simp only [g]
    by_cases h1 : i ≤ t
    · exact Or.inl ⟨h1, by simp [h1]⟩
    by_cases h2 : i = t + 1
    · exact Or.inr (Or.inl ⟨h2, by subst h2; simp [h1]⟩)
    by_cases h3 : i ≤ 2 * t + 1
    · exact Or.inr (Or.inr (Or.inl ⟨by omega, h3, by simp [h1, h2, h3]⟩))
    · exact Or.inr (Or.inr (Or.inr ⟨by omega, by simp [h1, h2, h3]⟩))
  refine
    { f := g
      first := by simp [g]
      last := ?_
      step := ?_
      inj := ?_
      rows := ?_
      left := ?_
      right := ?_
      meets := ?_ }
  · simp only [g]
    have h1 : ¬ 2 * t + 2 ≤ t := by omega
    have h2 : ¬ 2 * t + 2 = t + 1 := by omega
    have h3 : ¬ 2 * t + 2 ≤ 2 * t + 1 := by omega
    simp only [h1, h2, h3, ite_false]
  · intro i hi
    have p := spec i (by omega)
    have q := spec (i + 1) (by omega)
    unfold Diag
    rcases p with p | p | p | p <;> rcases q with q | q | q | q <;> omega
  · intro i j hi hj e
    have p := spec i hi
    have q := spec j hj
    have e1 := congrArg Prod.fst e
    have e2 := congrArg Prod.snd e
    rcases p with p | p | p | p <;> rcases q with q | q | q | q <;> omega
  · intro i hi
    have p := spec i hi
    omega
  · intro i hi
    have p := spec i hi
    show c ≤ (g i).1
    omega
  · intro i hi
    have p := spec i hi
    show (g i).1 ≤ c + 4
    omega
  · intro i hi e
    have p := spec i hi
    change (g i).1 = c + 4 at e
    omega

/-- **Lemma 1**: `n` teeth give every even length from `4n` to `2nH`. -/
theorem teeth (two : 2 ≤ H) :
    ∀ n c k, 2 * n ≤ k → k ≤ n * H → Nonempty (Run H (c, 0) (c + 4 * n, 0) (2 * k))
  | 0, c, k, _, hi => by
    have : k = 0 := by omega
    subst this
    exact ⟨(eastward c 0 (fun _ => 0) (fun _ _ => Nat.zero_le _) (fun i hi => by omega)).cast
      rfl rfl rfl⟩
  | n + 1, c, k, lo, hi => by
    rw [Nat.add_mul, Nat.one_mul] at hi
    have small : 2 * n ≤ n * H := by
      rw [Nat.mul_comm 2 n]; exact Nat.mul_le_mul_left n two
    -- the first tooth takes `2j` steps
    let j := min H (k - 2 * n)
    have hj : 2 ≤ j ∧ j ≤ H ∧ 2 * n ≤ k - j ∧ k - j ≤ n * H := by
      simp only [j]; omega
    have ⟨rest⟩ := teeth two n (c + 4) (k - j) hj.2.2.1 hj.2.2.2
    exact ⟨((tooth (H := H) c (j - 1) (by omega) (by omega)).append rest).cast
      rfl (by simp; omega) (by omega)⟩

/-- A path that starts in the lattice stays in it. -/
theorem parity (p : Run H a b n) (even : (a.1 + a.2) % 2 = 0) :
    ∀ i, i ≤ n → ((p.f i).1 + (p.f i).2) % 2 = 0 := by
  intro i
  induction i with
  | zero => intro _; rw [p.first]; exact even
  | succ i ih =>
    intro hi
    have := ih (by omega)
    have d := p.step i (by omega)
    unfold Diag at d
    omega

/-- The path as points of L(M, H). -/
def inLattice {M : Nat} (p : Run H a b n) (even : (a.1 + a.2) % 2 = 0) (fits : b.1 ≤ M)
    (i : Nat) : (lattice M H).V :=
  ⟨p.f (min i n), Nat.le_trans (p.right _ (Nat.min_le_right _ _)) fits,
    p.rows _ (Nat.min_le_right _ _), p.parity even _ (Nat.min_le_right _ _)⟩

theorem inLattice_adj {M : Nat} (p : Run H a b n) (even) (fits : b.1 ≤ M) (i) (hi : i < n) :
    (lattice M H).adj (p.inLattice even fits i) (p.inLattice even fits (i + 1)) := by
  show Diag (p.f (min i n)) (p.f (min (i + 1) n))
  rw [Nat.min_eq_left (by omega), Nat.min_eq_left (by omega)]
  exact p.step i hi

theorem inLattice_inj {M : Nat} (p : Run H a b n) (even) (fits : b.1 ≤ M) (i j)
    (hi : i ≤ n) (hj : j ≤ n) (e : p.inLattice even fits i = p.inLattice even fits j) : i = j := by
  have e' : p.f (min i n) = p.f (min j n) := congrArg Subtype.val e
  rw [Nat.min_eq_left hi, Nat.min_eq_left hj] at e'
  exact p.inj i j hi hj e'

end Run

end Unfolding
