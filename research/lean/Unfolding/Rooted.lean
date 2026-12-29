import Unfolding.Lattice

/-!
**Theorem D** (`docs/growth/rooted-growth.md`): every rooted history, with arrows
forgotten, grows doubly exponentially, given that its graphs contain one
starting lattice.
-/

namespace Unfolding
namespace Graph

/-- `G` with the single root `r`. -/
def at_ (G : Graph) (r : G.V) : Graph where
  V := G.V
  adj := G.adj
  start v := v = r

/-- One step of a rooted history: unfold about `r`, then forget the arrows. -/
def grow (G : Graph) (r : G.V) : Graph := (G.at_ r).unfold.forget

def Symm (G : Graph) : Prop := ∀ u v, G.adj u v → G.adj v u

/-- The graphs G_{k+1}, over every choice of roots. -/
inductive Rooted : Nat → Graph → Prop
  | point : Rooted 0 point
  | step {k G} (h : Rooted k G) (r : G.V) : Rooted (k + 1) (G.grow r)

theorem Rooted.symm {k G} : Rooted k G → Symm G
  | .point => fun _ _ h => h.elim
  | .step _ _ => fun _ _ h => Or.symm h

/-! ### Walks and paths -/

/-- Walks from `u`. -/
inductive Walk (G : Graph) (u : G.V) : G.V → Prop
  | nil : Walk G u u
  | cons {v w} : Walk G u v → G.adj v w → Walk G u w

theorem Walk.trans {G : Graph} {u v w : G.V} (p : Walk G u v) (q : Walk G v w) : Walk G u w := by
  induction q with
  | nil => exact p
  | cons _ a ih => exact .cons ih a

theorem Walk.symm {G : Graph} (s : Symm G) {u v : G.V} (p : Walk G u v) : Walk G v u := by
  induction p with
  | nil => exact .nil
  | cons _ a ih => exact (Walk.cons .nil (s _ _ a)).trans ih

theorem IsPath.suffix {G : Graph} {x : G.V} {t : List G.V} :
    ∀ l, G.IsPath l → x :: t <:+ l → G.IsPath (x :: t) := by
  intro l p
  induction p with
  | start s =>
    intro h
    rcases List.suffix_cons_iff.mp h with h | h
    · rw [h]; exact .start s
    · simp at h
  | step p a new ih =>
    intro h
    rcases List.suffix_cons_iff.mp h with h | h
    · rw [h]; exact .step p a new
    · exact ih h

/-- What a walk reaches, a path reaches. -/
theorem Walk.hasPath {G : Graph} {r v : G.V} (w : Walk G r v) : ∃ d, (G.at_ r).HasPath v d := by
  induction w with
  | nil => exact ⟨0, .zero (G := G.at_ r) rfl⟩
  | @cons u v _ a ih =>
    obtain ⟨_, l, p, _⟩ := ih
    by_cases h : v ∈ u :: l
    · obtain ⟨s, t, e⟩ := List.append_of_mem h
      have := IsPath.suffix (G := G.at_ r) (x := v) (t := t) _ p ⟨s, e.symm⟩
      exact ⟨t.length, t, this, rfl⟩
    · exact ⟨_, u :: l, .step (G := G.at_ r) p a h, rfl⟩

/-- Every vertex of U(G, r), arrows forgotten, can be reached from every other,
whatever `G` is. -/
theorem grow_connected (G : Graph) (r : G.V) : ∀ u v : (G.grow r).V, Walk (G.grow r) u v := by
  have s : Symm (G.grow r) := fun _ _ h => Or.symm h
  have o : (G.at_ r).Node r 0 := Or.inl ⟨rfl, rfl⟩
  have down : ∀ d (x : (G.grow r).V), x.val.2 = d → Walk (G.grow r) ⟨(r, 0), o⟩ x := by
    intro d
    induction d with
    | zero =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = 0)
      subst he
      have hv' := hv
      rcases hv' with ⟨_, (h : v = r)⟩ | ⟨_, _, h, _⟩
      · have e : (⟨(v, 0), hv⟩ : (G.grow r).V) = ⟨(r, 0), o⟩ := Subtype.ext (Prod.ext h rfl)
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
        refine .cons (ih ⟨(u, m), p.node⟩ rfl) ?_
        exact Or.inl ⟨rfl, p, n⟩
  intro u v
  exact ((down _ u rfl).symm s).trans (down _ v rfl)

/-- Every vertex of a rooted history can be reached from every other. -/
theorem Rooted.connected {k G} : Rooted k G → ∀ u v : G.V, Walk G u v
  | .point => fun _ _ => .nil
  | .step (G := G) _ r => grow_connected G r

/-- Carry a path of `n` steps onwards along new vertices. -/
theorem hasPath_extend {G : Graph} {t : List G.V} (g : Nat → G.V) (p : G.IsPath (g 0 :: t))
    (n : Nat) (a : ∀ i, i < n → G.adj (g i) (g (i + 1)))
    (inj : ∀ i j, i ≤ n → j ≤ n → g i = g j → i = j)
    (avoid : ∀ i, 0 < i → i ≤ n → g i ∉ t) : G.HasPath (g n) (t.length + n) := by
  suffices h : ∀ m, m ≤ n → ∃ l, G.IsPath (g m :: l) ∧ l.length = t.length + m ∧
      ∀ x ∈ g m :: l, x ∈ t ∨ ∃ i, i ≤ m ∧ g i = x by
    obtain ⟨l, q, len, _⟩ := h n (Nat.le_refl _)
    exact ⟨l, q, len⟩
  intro m
  induction m with
  | zero =>
    intro _
    refine ⟨t, p, rfl, fun x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact Or.inr ⟨0, Nat.le_refl _, rfl⟩
    · exact Or.inl hx
  | succ m ih =>
    intro hm
    obtain ⟨l, q, len, mem⟩ := ih (by omega)
    refine ⟨g m :: l, .step q (a m (by omega)) ?_, by simp [len]; omega, ?_⟩
    · intro h
      rcases mem _ h with h | ⟨i, hi, e⟩
      · exact avoid (m + 1) (by omega) hm h
      · have := inj i (m + 1) (by omega) hm e; omega
    · intro x hx
      rcases List.mem_cons.mp hx with rfl | hx
      · exact Or.inr ⟨m + 1, Nat.le_refl _, rfl⟩
      · rcases mem x hx with h | ⟨i, hi, e⟩
        · exact Or.inl h
        · exact Or.inr ⟨i, by omega, e⟩

/-- A path that ends in `S` passes a first point of `S`. -/
theorem first_entry {G : Graph} (S : G.V → Prop) :
    ∀ l, G.IsPath l → (∃ x ∈ l, S x) → ∃ z t, S z ∧ G.IsPath (z :: t) ∧ ∀ x ∈ t, ¬ S x := by
  intro l p
  induction p with
  | @start v s =>
    intro ⟨x, hx, sx⟩
    exact ⟨v, [], List.mem_singleton.mp hx ▸ sx, .start s, by simp⟩
  | @step u w l p a new ih =>
    intro ⟨x, hx, sx⟩
    by_cases h : ∃ y ∈ u :: l, S y
    · exact ih h
    · rcases List.mem_cons.mp hx with rfl | hx
      · exact ⟨x, u :: l, sx, .step p a new, fun y hy sy => h ⟨y, hy, sy⟩⟩
      · exact absurd ⟨x, hx, sx⟩ h

/-! ### Lemma 0: many lengths along a path give a lattice -/

theorem lemma0 {G : Graph} (s : Symm G) (M H a : Nat) (one : 1 ≤ M) (high : 1 ≤ H) (q : Nat → G.V)
    (adj : ∀ i, i < M → G.adj (q i) (q (i + 1)))
    (inj : ∀ i j, i ≤ M → j ≤ M → q i = q j → i = j)
    (many : ∀ i d, i ≤ M → a ≤ d → d < a + H → (d + a + i) % 2 = 0 → G.HasPath (q i) d) :
    Nonempty (Sub (lattice M H) G.unfold.forget) := by
  have near : ∀ i j, i ≤ M → j ≤ M → j = i + 1 ∨ i = j + 1 → G.adj (q i) (q j) := by
    intro i j hi hj h
    rcases h with h | h <;> subst h
    · exact adj i (by omega)
    · exact s _ _ (adj j (by omega))
  have node : ∀ i y, i ≤ M → y ≤ H → (i + y) % 2 = 0 → G.Node (q i) (a + y) := by
    intro i y hi hy par
    by_cases h : y < H
    · exact (many i (a + y) hi (by omega) (by omega) (by omega)).node
    · -- the top row: one step on from a neighbour
      have ⟨j, hj, hji⟩ : ∃ j, j ≤ M ∧ (j = i + 1 ∨ i = j + 1) := by
        by_cases c : i < M
        · exact ⟨i + 1, by omega, Or.inl rfl⟩
        · exact ⟨i - 1, by omega, Or.inr (by omega)⟩
      refine Or.inr ⟨q j, a + y - 1, by omega, many j _ hj (by omega) (by omega) (by omega), ?_⟩
      exact Or.inr (near j i hj hi (by omega))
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
      · exact Or.inr (near _ _ hx.1 hy.1 hc)
    · refine Or.inr ⟨by show a + x.val.2 = a + y.val.2 + 1; omega, ?_, ?_⟩
      · exact many _ _ hy.1 (by simp only; omega) (by simp only; omega) (by simp only; omega)
      · exact Or.inr (near _ _ hy.1 hx.1 (by omega))

/-! ### Lemma 2: from one lattice to a larger one -/

theorem _root_.Unfolding.Run.column_parity {H a b n} (p : Run H a b n) :
    ∀ i, i ≤ n → (p.f i).1 % 2 = (a.1 + i) % 2 := by
  intro i
  induction i with
  | zero => intro _; rw [p.first, Nat.add_zero]
  | succ i ih =>
    intro hi
    have := ih (by omega)
    have d := p.step i (by omega)
    unfold Diag at d
    omega

/-- A point of L(M, H) can be assumed to lie in the first quarter. -/
theorem to_corner {M H : Nat} {F : Graph} (φ : Sub (lattice M H) F) (hM : M % 2 = 0)
    (hH : H % 2 = 0) (z : (lattice M H).V) :
    ∃ (ψ : Sub (lattice M H) F) (w : (lattice M H).V), ψ.f w = φ.f z ∧
      2 * w.val.1 ≤ M ∧ 2 * w.val.2 ≤ H ∧ ∀ x, ∃ y, ψ.f x = φ.f y := by
  have cols : ∀ (φ : Sub (lattice M H) F) (z : (lattice M H).V),
      ∃ (ψ : Sub (lattice M H) F) (w : (lattice M H).V), ψ.f w = φ.f z ∧
        2 * w.val.1 ≤ M ∧ w.val.2 = z.val.2 ∧ ∀ x, ∃ y, ψ.f x = φ.f y := by
    intro φ z
    by_cases h : 2 * z.val.1 ≤ M
    · exact ⟨φ, z, rfl, h, rfl, fun x => ⟨x, rfl⟩⟩
    · have hz := z.property
      refine ⟨φ.comp (flipColumns M H hM), (flipColumns M H hM).f z, ?_, ?_, rfl,
        fun x => ⟨_, rfl⟩⟩
      · exact congrArg φ.f (Subtype.ext (Prod.ext (by show M - (M - z.val.1) = z.val.1; omega) rfl))
      · show 2 * (M - z.val.1) ≤ M
        omega
  have rows : ∀ (φ : Sub (lattice M H) F) (z : (lattice M H).V),
      ∃ (ψ : Sub (lattice M H) F) (w : (lattice M H).V), ψ.f w = φ.f z ∧
        w.val.1 = z.val.1 ∧ 2 * w.val.2 ≤ H ∧ ∀ x, ∃ y, ψ.f x = φ.f y := by
    intro φ z
    by_cases h : 2 * z.val.2 ≤ H
    · exact ⟨φ, z, rfl, rfl, h, fun x => ⟨x, rfl⟩⟩
    · have hz := z.property
      refine ⟨φ.comp (flipRows M H hH), (flipRows M H hH).f z, ?_, rfl, ?_,
        fun x => ⟨_, rfl⟩⟩
      · exact congrArg φ.f (Subtype.ext (Prod.ext rfl (by show H - (H - z.val.2) = z.val.2; omega)))
      · show 2 * (H - z.val.2) ≤ H
        omega
  obtain ⟨ψ, w, e, c, _, sub⟩ := cols φ z
  obtain ⟨χ, v, e', c', r, sub'⟩ := rows ψ w
  refine ⟨χ, v, e'.trans e, c' ▸ c, r, fun x => ?_⟩
  obtain ⟨y, hy⟩ := sub' x
  obtain ⟨y', hy'⟩ := sub y
  exact ⟨y', hy.trans hy'⟩

/-- The paths behind Lemma 2. If `G` contains L(M, H) with `M ≥ 3H + 8n + 8m`,
then from every root `r` there is a path `q` of `2mH` steps each of whose
vertices has `K` path lengths, for every `K ≤ 2nH − 4n − 4m`. No step here is
a stay, so it also serves the rule without stays (`NoStay.lean`). -/
theorem lemma2_paths {G : Graph} (conn : ∀ u v : G.V, Walk G u v) (r : G.V)
    {M H n m K : Nat} (hM : M % 2 = 0) (hH : H % 2 = 0) (two : 2 ≤ H) (mpos : 1 ≤ m)
    (wide : 3 * H + 8 * n + 8 * m ≤ M) (tall : K + 4 * n + 4 * m ≤ 2 * (n * H))
    (φ : Sub (lattice M H) G) : ∃ (a : Nat) (q : Nat → G.V),
      (∀ i, i < 2 * (m * H) → G.adj (q i) (q (i + 1))) ∧
      (∀ i j, i ≤ 2 * (m * H) → j ≤ 2 * (m * H) → q i = q j → i = j) ∧
      (∀ i d, i ≤ 2 * (m * H) → a ≤ d → d < a + K → (d + a + i) % 2 = 0 →
        (G.at_ r).HasPath (q i) d) := by
  -- enter the lattice by a path that meets it only at its end
  have ⟨z, t, ⟨z', hz⟩, pz, away⟩ : ∃ z t, (∃ x, φ.f x = z) ∧ (G.at_ r).IsPath (z :: t) ∧
      ∀ v ∈ t, ¬ ∃ x, φ.f x = v := by
    let o : (lattice M H).V := ⟨(0, 0), Nat.zero_le _, Nat.zero_le _, rfl⟩
    obtain ⟨_, l, p, _⟩ := (conn r (φ.f o)).hasPath
    exact first_entry (G := G.at_ r) (fun v => ∃ x, φ.f x = v) _ p
      ⟨φ.f o, List.mem_cons_self, o, rfl⟩
  -- turn the lattice so that the entry is in the first quarter
  obtain ⟨ψ, w, ew, cw, rw', image⟩ := to_corner φ hM hH z'
  have start : ψ.f w = z := ew.trans hz
  have even := w.property.2.2
  generalize es : w.val.1 = col at cw even
  generalize ey : w.val.2 = row at rw' even
  have ew' : w.val = (col, row) := Prod.ext es ey
  -- the target columns begin at `e + H`
  let e := col + row + 4 * n
  have eeven : e % 2 = 0 := by omega
  have mH : 2 * m ≤ m * H := by
    rw [Nat.mul_comm 2 m]; exact Nat.mul_le_mul_left m two
  have ⟨target⟩ := Run.teeth two m (e + H) (m * H) mH (Nat.le_refl _)
  have teven : (e + H + 0) % 2 = 0 := by omega
  have tfits : e + H + 4 * m ≤ M := by omega
  let q : Nat → G.V := fun i => ψ.f (target.inLattice teven tfits i)
  refine ⟨t.length + row + 4 * n + H + 4 * m, q, ?_, ?_, ?_⟩
  · intro i hi
    exact ψ.adj _ _ (target.inLattice_adj teven tfits i hi)
  · intro i j hi hj h
    exact target.inLattice_inj teven tfits i j hi hj (ψ.inj _ _ h)
  · intro i d hi lo high par
    -- the target point
    have tp := target.inLattice teven tfits i |>.property
    have tc := target.column_parity i hi
    have tl := target.left i hi
    have tr := target.right i hi
    have trow := target.rows i hi
    have tpar := target.parity teven i hi
    simp only at tc tl tr
    generalize ec : (target.f i).1 = c at tc tl tr tpar
    generalize ev : (target.f i).2 = y at trow tpar
    -- walk down, spend length in the teeth, walk to the target
    let δ := c - e
    have hδ : H ≤ δ ∧ δ ≤ H + 4 * m ∧ e + δ = c := by omega
    obtain ⟨k, hk⟩ : ∃ k, d = t.length + row + 2 * k + δ :=
      ⟨(d - (t.length + row + δ)) / 2, by omega⟩
    have klo : 2 * n ≤ k := by omega
    have khi : k ≤ n * H := by omega
    have ⟨spend⟩ := Run.teeth two n (col + row) k klo khi
    have last := Run.reach (H := H) e δ y (by omega) trow (by omega) (by omega)
    let walk := ((Run.descend (H := H) col row (by omega)).append spend).append last
    have weven : (col + row) % 2 = 0 := even
    have wfits : e + δ ≤ M := by omega
    let g : Nat → G.V := fun j => ψ.f (walk.inLattice weven wfits j)
    have g0 : g 0 = z := by
      rw [← start]
      refine congrArg ψ.f (Subtype.ext ?_)
      show walk.f (min 0 _) = w.val
      rw [Nat.zero_min, walk.first, ew']
    have gend : g (row + 2 * k + δ) = q i := by
      refine congrArg ψ.f (Subtype.ext ?_)
      show walk.f (min (row + 2 * k + δ) (row + 2 * k + δ)) = target.f (min i _)
      rw [Nat.min_self, Nat.min_eq_left hi, walk.last]
      exact Prod.ext (by simp only [ec]; omega) ev.symm
    have := hasPath_extend (G := G.at_ r) (t := t) g (by rw [g0]; exact pz) (row + 2 * k + δ)
      (fun j hj => ψ.adj _ _ (walk.inLattice_adj weven wfits j hj))
      (fun a b ha hb h => walk.inLattice_inj weven wfits a b ha hb (ψ.inj _ _ h))
      (fun j _ _ h => away _ h (by
        obtain ⟨y, hy⟩ := image (walk.inLattice weven wfits j)
        exact ⟨y, hy.symm⟩))
    rw [gend] at this
    have ed : t.length + (row + 2 * k + δ) = d := by omega
    rwa [ed] at this

/-- **Lemma 2**, general form. If `G` contains L(M, H) with `M ≥ 3H + 8n + 8m`,
then U(G, r) contains L(2mH, K) for every root `r` and every
`K ≤ 2nH − 4n − 4m`. -/
theorem lemma2 {G : Graph} (s : Symm G) (conn : ∀ u v : G.V, Walk G u v) (r : G.V)
    {M H n m K : Nat} (hM : M % 2 = 0) (hH : H % 2 = 0) (two : 2 ≤ H) (mpos : 1 ≤ m)
    (kpos : 1 ≤ K) (wide : 3 * H + 8 * n + 8 * m ≤ M) (tall : K + 4 * n + 4 * m ≤ 2 * (n * H))
    (φ : Sub (lattice M H) G) : Nonempty (Sub (lattice (2 * (m * H)) K) (G.grow r)) := by
  have ⟨a, q, adj, inj, many⟩ := lemma2_paths conn r hM hH two mpos wide tall φ
  have mH : 2 * m ≤ m * H := by
    rw [Nat.mul_comm 2 m]; exact Nat.mul_le_mul_left m two
  exact lemma0 (G := G.at_ r) s (2 * (m * H)) K a (by omega) kpos q adj inj many

/-! ### Theorem D -/

/-- One step squares `x`. -/
theorem squares {k G} (h : Rooted k G) (r : G.V) {x : Nat} (pos : 1 ≤ x)
    (φ : Sub (lattice (80 * x) (16 * x)) G) :
    Nonempty (Sub (lattice (80 * (x * x)) (16 * (x * x))) (G.grow r)) := by
  have xx : x ≤ x * x := Nat.le_mul_of_pos_left x pos
  have e1 : 3 * x * (16 * x) = 48 * (x * x) := by rw [Nat.mul_mul_mul_comm]
  have e2 : x * (16 * x) = 16 * (x * x) := Nat.mul_left_comm _ _ _
  have ⟨ψ⟩ := lemma2 h.symm h.connected r (M := 80 * x) (H := 16 * x) (n := x) (m := 3 * x)
    (K := 16 * (x * x)) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega)
    (by omega) φ
  exact ⟨ψ.comp (.lattice (by omega) (Nat.le_refl _))⟩

/-- **Theorem D**, given the starting case. If every graph G_{k₀+1} contains
L(160, 32), then `j` steps later every history contains L(80x, 16x) with
x = 2^(2^j). -/
theorem theorem_D_of_start {k₀ : Nat}
    (begin_ : ∀ G, Rooted k₀ G → Nonempty (Sub (lattice 160 32) G)) :
    ∀ j G, Rooted (k₀ + j) G →
      Nonempty (Sub (lattice (80 * 2 ^ (2 ^ j)) (16 * 2 ^ (2 ^ j))) G)
  | 0, G, h => begin_ G h
  | j + 1, _, .step (G := G) h r => by
    have ⟨φ⟩ := theorem_D_of_start begin_ j G h
    have e : 2 ^ (2 ^ (j + 1)) = 2 ^ (2 ^ j) * 2 ^ (2 ^ j) := by
      rw [Nat.pow_succ, Nat.mul_two, Nat.pow_add]
    rw [e]
    exact squares h r (Nat.two_pow_pos _) φ

/-- A graph that contains L(80x, 16x) has at least 640x² vertices. -/
theorem size_of_lattice {G : Graph} {x N : Nat} (φ : Sub (lattice (80 * x) (16 * x)) G)
    (size : HasSize G.V N) : 640 * (x * x) ≤ N := by
  obtain ⟨l, ⟨_, all⟩, len⟩ := size
  let p : Fin (40 * x) × Fin (16 * x) → (lattice (80 * x) (16 * x)).V := fun a =>
    ⟨(2 * a.1.val + a.2.val % 2, a.2.val), by
      have := a.1.isLt
      have := a.2.isLt
      simp only
      omega⟩
  let dom : List (Fin (40 * x) × Fin (16 * x)) :=
    (List.finRange (40 * x)).flatMap fun a => (List.finRange (16 * x)).map (Prod.mk a)
  have dnodup : dom.Nodup := by
    refine List.pairwise_flatMap.mpr ⟨fun a _ => ?_, ?_⟩
    · exact pairwise_map_of_inj (fun _ _ h => (Prod.mk.inj h).2) (List.nodup_finRange _)
    · refine (List.nodup_finRange _).imp ?_
      intro a b ne u hu v hv e
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp hu
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp hv
      exact ne (Prod.mk.inj e).1
  have inj : ∀ a b, φ.f (p a) = φ.f (p b) → a = b := by
    intro a b h
    have h' := congrArg Subtype.val (φ.inj _ _ h)
    simp only [p, Prod.mk.injEq] at h'
    obtain ⟨c, d⟩ := h'
    exact Prod.ext (Fin.ext (by omega)) (Fin.ext d)
  have := length_le_of_nodup (pairwise_map_of_inj (f := fun a => φ.f (p a)) inj dnodup)
    (l' := l) all
  have count : dom.length = 640 * (x * x) := by
    simp only [dom, List.length_flatMap, List.length_map, List.length_finRange, List.map_const',
      List.sum_replicate_nat]
    rw [Nat.mul_mul_mul_comm]
  rw [List.length_map, count, len] at this
  exact this

end Graph
end Unfolding
