import Unfolding.Start
import Unfolding.Growth

/-!
What explosive growth really uses (`docs/growth/ingredients.md`).

Theorem D never looks at how a walk stops. It only needs each step to contain
U(G, r). So it holds for every rule that lets self-avoiding paths through,
whatever else the rule remembers, and for every schedule of forgetting arrows.
-/

namespace Unfolding
namespace Graph

/-! ## The criterion -/

/-- What Theorem D needs of a graph. -/
structure Good (G : Graph) : Prop where
  symm : Symm G
  conn : ∀ u v : G.V, Walk G u v
  two : TwoColoured G

/-- `Grows m G`: `G` sits on top of at least `m` unfoldings. A `step` may add
anything to U(G, r), and `bigger` may add anything at any time. -/
inductive Grows : Nat → Graph → Prop
  | base {G} (g : Good G) (v : G.V) : Grows 0 G
  | step {m G H} (h : Grows m G) (r : G.V) (s : Sub (G.grow r) H) (g : Good H) : Grows (m + 1) H
  | bigger {m G H} (h : Grows m G) (s : Sub G H) (g : Good H) : Grows m H

theorem Grows.good {m G} : Grows m G → Good G
  | .base g _ => g
  | .step _ _ _ g => g
  | .bigger _ _ g => g

/-- A property that one unfolding carries from `X` to `Y` passes up a `Grows`. -/
theorem Grows.lift {m : Nat} {X Y : Graph} (old : ∀ G, Grows m G → Nonempty (Sub X G))
    (one : ∀ G, Good G → Nonempty (Sub X G) → ∀ r, Nonempty (Sub Y (G.grow r))) :
    ∀ H, Grows (m + 1) H → Nonempty (Sub Y H) := by
  intro H h
  generalize e : m + 1 = n at h
  induction h with
  | base => omega
  | step h r s _ _ =>
    obtain rfl := Nat.succ.inj e
    have ⟨φ⟩ := one _ h.good (old _ h) r
    exact ⟨s.comp φ⟩
  | bigger _ s _ ih =>
    have ⟨φ⟩ := ih e
    exact ⟨s.comp φ⟩

theorem Grows.increasing {k H} (h : Grows k H) : Nonempty (Sub (increasing k) H) := by
  induction h with
  | @base G _ v =>
    have nil : ∀ x : (Graph.increasing 0).V, x.val = [] := by
      intro x
      match e : x.val with
      | [] => rfl
      | y :: _ => exact absurd (x.property.2 y (by simp [e])) (Nat.not_lt_zero _)
    refine ⟨⟨fun _ => v, fun a b _ => Subtype.ext ((nil a).trans (nil b).symm), fun a b h => ?_⟩⟩
    rcases h with ⟨x, e⟩ | ⟨x, e⟩
    · exact absurd (b.property.2 x (by simp [e])) (Nat.not_lt_zero _)
    · exact absurd (a.property.2 x (by simp [e])) (Nat.not_lt_zero _)
  | step h r s _ ih =>
    have ⟨ψ⟩ := ih
    have ⟨φ⟩ := increasing_step h.good.symm h.good.conn h.good.two r ψ
    exact ⟨s.comp φ⟩
  | bigger _ s _ ih =>
    have ⟨φ⟩ := ih
    exact ⟨s.comp φ⟩

theorem Grows.starting_lattice : ∀ H, Grows 518 H → Nonempty (Sub (lattice 160 32) H) := by
  have trees : ∀ G, Grows 516 G → Nonempty (Sub (tree 258) G) := fun G h =>
    have ⟨φ⟩ := h.increasing
    ⟨φ.comp (treeInIncreasing 258)⟩
  have doubles : ∀ G, Grows 517 G → Nonempty (Sub (doubled 257) G) :=
    Grows.lift trees fun _ g ⟨φ⟩ r => doubled_of_tree g.symm g.conn r (D := 257) φ
  exact Grows.lift doubles fun _ g ⟨φ⟩ r =>
    lattice_of_doubled g.symm g.conn r (D := 256) (b := 96) (by omega) (by omega)
      (by omega) (by omega) (by omega) φ

/-- **Theorem E**: whatever sits on top of 518 + j unfoldings contains
L(80x, 16x) with x = 2^(2^j). -/
theorem theorem_E : ∀ j H, Grows (518 + j) H →
    Nonempty (Sub (lattice (80 * 2 ^ (2 ^ j)) (16 * 2 ^ (2 ^ j))) H)
  | 0 => Grows.starting_lattice
  | j + 1 => Grows.lift (theorem_E j) fun G g ⟨φ⟩ r => by
    have e : 2 ^ (2 ^ (j + 1)) = 2 ^ (2 ^ j) * 2 ^ (2 ^ j) := by
      rw [Nat.pow_succ, Nat.mul_two, Nat.pow_add]
    rw [e]
    generalize ex : 2 ^ (2 ^ j) = x at φ ⊢
    have pos : 1 ≤ x := ex ▸ Nat.two_pow_pos _
    have xx : x ≤ x * x := Nat.le_mul_of_pos_left x pos
    have e1 : 3 * x * (16 * x) = 48 * (x * x) := by rw [Nat.mul_mul_mul_comm]
    have e2 : x * (16 * x) = 16 * (x * x) := Nat.mul_left_comm _ _ _
    have ⟨ψ⟩ := lemma2 g.symm g.conn r (M := 80 * x) (H := 16 * x) (n := x) (m := 3 * x)
      (K := 16 * (x * x)) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega)
      (by omega) φ
    exact ⟨ψ.comp (.lattice (by omega) (Nat.le_refl _))⟩

theorem theorem_E_size (j : Nat) (H : Graph) (h : Grows (518 + j) H) (N : Nat)
    (size : HasSize H.V N) : 640 * (2 ^ (2 ^ j) * 2 ^ (2 ^ j)) ≤ N :=
  have ⟨φ⟩ := theorem_E j H h
  size_of_lattice φ size

/-! ## First case: a different memory -/

/-- U(G) when walks may go on at the lengths `W v d`. `unfold` is the case
`W = HasPath`. -/
def unfoldW (G : Graph) (W : G.V → Nat → Prop) : Graph where
  V := { p : G.V × Nat // (p.2 = 0 ∧ G.start p.1) ∨ ∃ u m, p.2 = m + 1 ∧ W u m ∧ G.Next u p.1 }
  adj a b := b.val.2 = a.val.2 + 1 ∧ W a.val.1 a.val.2 ∧ G.Next a.val.1 b.val.1
  start a := a.val.2 = 0

/-- Walks, newest first: each step stays or follows an arrow. -/
inductive IsWalk (G : Graph) : List G.V → Prop
  | start {v} : G.start v → IsWalk G [v]
  | step {u w l} : IsWalk G (u :: l) → G.Next u w → IsWalk G (w :: u :: l)

/-- A memory says which walks may go on. It must allow every self-avoiding path,
and a walk it allows was allowed one step earlier. -/
structure Memory where
  allows : (G : Graph) → List G.V → Prop
  paths : ∀ G l, G.IsPath l → allows G l
  earlier : ∀ G w u l, allows G (w :: u :: l) → allows G (u :: l)

/-- The lengths at which an allowed walk ends at `v`. -/
def Memory.lengths (P : Memory) (G : Graph) (v : G.V) (d : Nat) : Prop :=
  ∃ l, G.IsWalk (v :: l) ∧ P.allows G (v :: l) ∧ l.length = d

theorem IsPath.isWalk {G : Graph} {l} (p : G.IsPath l) : G.IsWalk l := by
  induction p with
  | start s => exact .start s
  | step _ a _ ih => exact .step ih (Or.inr a)

theorem Memory.of_path (P : Memory) {G : Graph} {v d} (h : G.HasPath v d) : P.lengths G v d := by
  obtain ⟨l, p, len⟩ := h
  exact ⟨l, p.isWalk, P.paths G _ p, len⟩

theorem Memory.node (P : Memory) {G : Graph} {v d} (h : P.lengths G v d) :
    (d = 0 ∧ G.start v) ∨ ∃ u m, d = m + 1 ∧ P.lengths G u m ∧ G.Next u v := by
  obtain ⟨l, w, a, rfl⟩ := h
  cases w with
  | start s => exact Or.inl ⟨rfl, s⟩
  | step w n => exact Or.inr ⟨_, _, rfl, ⟨_, w, P.earlier G _ _ _ a, rfl⟩, n⟩

/-- One step of a history under the memory `P`. -/
def growM (P : Memory) (G : Graph) (r : G.V) : Graph :=
  ((G.at_ r).unfoldW (P.lengths (G.at_ r))).forget

/-- U(G, r) sits inside the graph of any memory. -/
def grow_sub (P : Memory) (G : Graph) (r : G.V) : Sub (G.grow r) (growM P G r) where
  f a := ⟨a.val, a.property.imp id fun ⟨u, m, e, p, n⟩ => ⟨u, m, e, P.of_path p, n⟩⟩
  inj _ _ e := Subtype.ext (congrArg (fun x => x.val) e)
  adj _ _ h := h.imp (fun ⟨e, p, n⟩ => ⟨e, P.of_path p, n⟩) (fun ⟨e, p, n⟩ => ⟨e, P.of_path p, n⟩)

theorem growM_good (P : Memory) (G : Graph) (r : G.V) : Good (growM P G r) := by
  have s : Symm (growM P G r) := fun _ _ h => Or.symm h
  refine ⟨s, ?_, ⟨fun a => a.val.2, fun a b h => ?_⟩⟩
  · have o : (0 = 0 ∧ (G.at_ r).start r) ∨
        ∃ u m, 0 = m + 1 ∧ P.lengths (G.at_ r) u m ∧ (G.at_ r).Next u r := Or.inl ⟨rfl, rfl⟩
    have down : ∀ d (x : (growM P G r).V), x.val.2 = d → Walk (growM P G r) ⟨(r, 0), o⟩ x := by
      intro d
      induction d with
      | zero =>
        intro ⟨⟨v, e⟩, hv⟩ (he : e = 0)
        subst he
        have hv' := hv
        rcases hv' with ⟨_, (h : v = r)⟩ | ⟨_, _, h, _⟩
        · have e : (⟨(v, 0), hv⟩ : (growM P G r).V) = ⟨(r, 0), o⟩ :=
            Subtype.ext (Prod.ext h rfl)
          rw [e]; exact .nil
        · exact absurd h (by simp)
      | succ d ih =>
        intro ⟨⟨v, e⟩, hv⟩ (he : e = d + 1)
        subst he
        have hv' := hv
        rcases hv' with ⟨h, _⟩ | ⟨u, m, h, p, n⟩
        · exact absurd h (by simp)
        · have : m = d := (Nat.succ.inj h).symm
          subst this
          exact .cons (ih ⟨(u, m), P.node p⟩ rfl) (Or.inl ⟨rfl, p, n⟩)
    intro u v
    exact ((down _ u rfl).symm s).trans (down _ v rfl)
  · show (a.val.2 + b.val.2) % 2 = 1
    rcases h with ⟨e, _⟩ | ⟨e, _⟩ <;> omega

/-- The graphs G_{k+1} of the memory `P`, over every choice of roots. -/
inductive Remembered (P : Memory) : Nat → Graph → Prop
  | point : Remembered P 0 point
  | step {k G} (h : Remembered P k G) (r : G.V) : Remembered P (k + 1) (growM P G r)

theorem point_good : Good point :=
  ⟨fun _ _ h => h.elim, fun _ _ => .nil, ⟨fun _ => 0, fun _ _ h => h.elim⟩⟩

/-- Every memory is covered by Theorem E. -/
theorem Remembered.grows {P k G} : Remembered P k G → Grows k G
  | .point => .base point_good ()
  | .step h r => .step h.grows r (grow_sub P _ r) (growM_good P _ r)

/-- No vertex may be visited more than `m` times; `m = 1` is self-avoidance. -/
def visits (m : Nat) (pos : 1 ≤ m) : Memory where
  allows _ l := ∀ x, ¬ (List.replicate (m + 1) x).Sublist l
  paths G l p x h := by
    have two : (List.replicate 2 x).Sublist l :=
      ((List.replicate_sublist_replicate x).mpr (by omega)).trans h
    have := p.nodup.sublist two
    simp [List.replicate] at this
  earlier _ _ _ _ a x h := a x (h.cons _)

/-- The same, but a stay can only end a walk: the other reading of "a second
visit" (`docs/other-rules/variants.md`). -/
def visitsMoving (m : Nat) (pos : 1 ≤ m) : Memory where
  allows G l := (visits m pos).allows G l ∧ ∀ x, ¬ [x, x] <:+: l
  paths G l p := ⟨(visits m pos).paths G l p, fun x h => by
    have := p.nodup.sublist h.sublist
    simp at this⟩
  earlier G w u l a := ⟨(visits m pos).earlier G w u l a.1,
    fun x h => a.2 x (h.trans (List.suffix_cons w (u :: l)).isInfix)⟩

/-- No memory at all: walks never stop. -/
def forever : Memory := ⟨fun _ _ => True, fun _ _ _ => trivial, fun _ _ _ _ _ => trivial⟩

/-- If allowed walks have at most `L` steps, U multiplies the size by at most
`L + 2`. -/
theorem size_le_of_bounded {G : Graph} {W : G.V → Nat → Prop} {n L : Nat} (size : HasSize G.V n)
    (short : ∀ v d, W v d → d ≤ L) (l : List (G.unfoldW W).V) (d : l.Nodup) :
    l.length ≤ n * (L + 2) := by
  obtain ⟨vs, ⟨_, all⟩, len⟩ := size
  have sub : l.map (·.val) ⊆ vs.flatMap fun v => (List.range (L + 2)).map (Prod.mk v) := by
    intro p hp
    obtain ⟨⟨⟨v, e⟩, he⟩, _, rfl⟩ := List.mem_map.mp hp
    refine List.mem_flatMap.mpr ⟨v, all v, List.mem_map.mpr ⟨e, List.mem_range.mpr ?_, rfl⟩⟩
    rcases he with ⟨(h : e = 0), _⟩ | ⟨u, m, (h : e = m + 1), w, _⟩
    · omega
    · have := short u m w; omega
  have := (pairwise_map_of_inj (f := fun a : (G.unfoldW W).V => a.val)
    (fun _ _ h => Subtype.ext h) d).length_le_of_subset sub
  simpa [List.length_flatMap, List.map_const', List.sum_replicate_nat, len] using this

/-! ## Second case: forgetting the arrows only sometimes -/

/-- `Scheduled k m D`: `D` is G_{k+1}, with its arrows, along a history that
forgot the arrows in `m` of its `k` steps, with any root on those steps and the
origin on the others. -/
inductive Scheduled : Nat → Nat → Graph → Prop
  | point : Scheduled 0 0 point
  | forget {k m D} (h : Scheduled k m D) (r : D.V) :
      Scheduled (k + 1) (m + 1) (D.forget.at_ r).unfold
  | keep {k m D} (h : Scheduled k m D) (o : D.V) (origin : D.start o) :
      Scheduled (k + 1) m (D.at_ o).unfold

/-- U(G, r) is levelled by depth, from its origin. -/
theorem levelled_unfold (G : Graph) (r : G.V) (o : (G.at_ r).unfold.V) (ho : o.val.2 = 0) :
    Levelled ((G.at_ r).unfold.at_ o) fun a => a.val.2 := by
  have unique : ∀ a : (G.at_ r).unfold.V, a.val.2 = 0 → a = o := by
    intro ⟨⟨v, e⟩, hv⟩ (he : e = 0)
    obtain ⟨⟨w, f⟩, hw⟩ := o
    have hf : f = 0 := ho
    have at0 : ∀ x : G.V, (G.at_ r).Node x 0 → x = r := by
      intro x h
      rcases h with ⟨_, s⟩ | ⟨_, _, h, _⟩
      · exact s
      · exact absurd h (by simp)
    subst he hf
    exact Subtype.ext (Prod.ext ((at0 v hv).trans (at0 w hw).symm) rfl)
  have down : ∀ d (x : (G.at_ r).unfold.V), x.val.2 = d →
      ∃ l, ((G.at_ r).unfold.at_ o).IsPath (x :: l) ∧ l.length = d ∧
        ∀ y ∈ l, y.val.2 < d := by
    intro d
    induction d with
    | zero =>
      intro x hx
      exact ⟨[], .start (G := (G.at_ r).unfold.at_ o) (unique x hx), rfl, by simp⟩
    | succ d ih =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = d + 1)
      subst he
      have hv' := hv
      rcases hv' with ⟨h, _⟩ | ⟨u, m, h, p, n⟩
      · exact absurd h (by simp)
      · have : m = d := (Nat.succ.inj h).symm
        subst this
        obtain ⟨l, q, len, low⟩ := ih ⟨(u, m), p.node⟩ rfl
        have lower : ∀ y ∈ (⟨(u, m), p.node⟩ : (G.at_ r).unfold.V) :: l, y.val.2 < m + 1 := by
          intro y hy
          rcases List.mem_cons.mp hy with rfl | hy
          · exact Nat.lt_succ_self _
          · exact Nat.lt_succ_of_lt (low y hy)
        refine ⟨_ :: l, .step (G := (G.at_ r).unfold.at_ o) q ?_ ?_, congrArg (· + 1) len, lower⟩
        · exact ⟨rfl, p, n⟩
        · intro mem
          exact Nat.lt_irrefl _ (lower _ mem)
  refine ⟨?_, fun _ _ h => h.1, ?_⟩
  · intro v (h : v = o)
    rw [h]; exact ho
  · intro v
    obtain ⟨l, q, len, _⟩ := down _ v rfl
    exact ⟨l, q, len⟩

theorem Scheduled.levelled {k m D} (h : Scheduled k m D) :
    ∀ o, D.start o → ∃ δ, Levelled (D.at_ o) δ := by
  cases h with
  | point =>
    intro o _
    exact ⟨fun _ => 0, fun _ _ => rfl, fun _ _ h => h.elim, fun _ => .zero (G := Graph.point.at_ o) rfl⟩
  | forget _ r => exact fun o ho => ⟨_, levelled_unfold _ _ o ho⟩
  | keep _ o' _ => exact fun o ho => ⟨_, levelled_unfold _ _ o ho⟩

theorem Scheduled.grows {k m D} (h : Scheduled k m D) : Grows m D.forget := by
  induction h with
  | point =>
    exact .base ⟨fun _ _ h => Or.symm h, fun _ _ => .nil,
      ⟨fun _ => 0, fun _ _ h => h.elim (·.elim) (·.elim)⟩⟩ ()
  | @forget k m D h r ih =>
    refine .step ih r ⟨fun x => x, fun _ _ e => e, fun _ _ a => a⟩
      ⟨fun _ _ h => Or.symm h, grow_connected D.forget r, ⟨fun a => a.val.2, fun a b h => ?_⟩⟩
    show (a.val.2 + b.val.2) % 2 = 1
    rcases h with ⟨e, _⟩ | ⟨e, _⟩ <;> omega
  | @keep k m D h o origin ih =>
    -- a kept step keeps a copy of the old graph, each vertex at its level
    obtain ⟨δ, L⟩ := h.levelled o origin
    have s : Symm (D.at_ o).unfold.forget := fun _ _ h => Or.symm h
    refine .bigger ih ⟨fun v => ⟨(v, δ v), (L.path v).node⟩,
      fun _ _ e => (Prod.mk.inj (congrArg Subtype.val e)).1, fun u v a => ?_⟩
      ⟨s, ?_, ⟨fun a => a.val.2, fun a b h => ?_⟩⟩
    · have edge : ∀ x y, D.adj x y →
          (D.at_ o).unfold.adj ⟨(x, δ x), (L.path x).node⟩ ⟨(y, δ y), (L.path y).node⟩ :=
        fun x y a => ⟨L.adj x y a, L.path x, Or.inr a⟩
      exact a.imp (edge _ _) (edge _ _)
    · have := grow_connected (D.at_ o) o
      intro u v
      have w := this u v
      induction w with
      | nil => exact .nil
      | cons _ a ih => exact .cons ih a
    · show (a.val.2 + b.val.2) % 2 = 1
      rcases h with ⟨e, _⟩ | ⟨e, _⟩ <;> omega

/-- **Theorem F**: forget the arrows 518 + j times, on any steps, and L(80x, 16x)
with x = 2^(2^j) is there. -/
theorem theorem_F {k j D} (h : Scheduled k (518 + j) D) :
    Nonempty (Sub (lattice (80 * 2 ^ (2 ^ j)) (16 * 2 ^ (2 ^ j))) D.forget) :=
  theorem_E j _ h.grows

/-! ## Arrows kept, any roots: at most doubling -/

/-- If every arrow of `G` goes up one level, then from any root there is only one
length per vertex, so U(G, r) has at most twice as many vertices. -/
theorem kept_at_most_doubles {G : Graph} {δ : G.V → Nat} (up : ∀ u v, G.adj u v → δ v = δ u + 1)
    (r : G.V) {n : Nat} (size : HasSize G.V n) (l : List (G.at_ r).unfold.V) (d : l.Nodup) :
    l.length ≤ n * 2 := by
  have one : ∀ (v : G.V) e, (G.at_ r).HasPath v e → δ v = δ r + e := by
    have key : ∀ m, (G.at_ r).IsPath m → ∀ (x : G.V) (t : List G.V), m = x :: t →
        δ x = δ r + t.length := by
      intro m q
      induction q with
      | @start y s =>
        intro x t e
        have s' : y = r := s
        have ey : y = x := (List.cons.inj e).1
        have et : [] = t := (List.cons.inj e).2
        subst et
        rw [← ey, s']; rfl
      | @step u w l _ a _ ih =>
        intro x t e
        have ew : w = x := (List.cons.inj e).1
        have et : u :: l = t := (List.cons.inj e).2
        subst et ew
        have h1 : δ u = δ r + @List.length G.V l := ih u l rfl
        have h2 : δ w = δ u + 1 := up u w a
        show δ w = δ r + (@List.length G.V l + 1)
        omega
    intro v e ⟨t, p, len⟩
    rw [← len]
    exact key _ p v t rfl
  obtain ⟨vs, ⟨_, all⟩, len⟩ := size
  -- a node is its vertex and whether it is a stay
  let key : (G.at_ r).unfold.V → G.V × Bool := fun a => (a.val.1, a.val.2 + δ r == δ a.val.1)
  have inj : ∀ a b, key a = key b → a = b := by
    have range : ∀ a : (G.at_ r).unfold.V,
        a.val.2 + δ r = δ a.val.1 ∨ a.val.2 + δ r = δ a.val.1 + 1 := by
      intro ⟨(q : G.V × Nat), h⟩
      obtain ⟨(v : G.V), e⟩ := q
      show e + δ r = δ v ∨ e + δ r = δ v + 1
      rcases h with ⟨(h : e = 0), (s : v = r)⟩ | ⟨u, m, (h : e = m + 1), p, x⟩
      · subst h s; omega
      · have := one u m p
        have x : v = u ∨ G.adj u v := x
        rcases x with (x : v = u) | a
        · subst x; omega
        · have := up _ _ a; omega
    intro a b h
    have h1 : a.val.1 = b.val.1 := congrArg (fun p : G.V × Bool => p.1) h
    have h2 : (a.val.2 + δ r == δ a.val.1) = (b.val.2 + δ r == δ b.val.1) :=
      congrArg (fun p : G.V × Bool => p.2) h
    have ra := range a
    have rb := range b
    rw [h1] at h2 ra
    rw [Bool.eq_iff_iff, beq_iff_eq, beq_iff_eq] at h2
    have : a.val.2 = b.val.2 := by omega
    exact Subtype.ext (Prod.ext h1 this)
  have mem : ∀ (v : G.V) (b : Bool), (v, b) ∈ vs.flatMap fun (v : G.V) => [(v, true), (v, false)] :=
    fun v b => List.mem_flatMap.mpr ⟨v, all v, by cases b <;> simp⟩
  have sub : l.map key ⊆ vs.flatMap fun (v : G.V) => [(v, true), (v, false)] := by
    intro p _
    exact mem p.1 p.2
  have := (pairwise_map_of_inj (f := key) inj d).length_le_of_subset sub
  simpa [List.length_flatMap, List.map_const', List.sum_replicate_nat, len] using this

end Graph
end Unfolding
