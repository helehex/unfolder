import Unfolding.Basic

/-!
**Unfolding forgets its seed** (`docs/rule/structure.md`).

A rooted graph is a `Graph` with one start, the root. `step false` unfolds about
the root, forgets the arrows and takes the origin (r, 0) as the next root;
`step true` takes the stay leaf (r, 1). `run w` does this for each letter of `w`.

`forgets_seed`: the ball of radius (number of `true`s in `w`) about the root of
`run w X` is the same for every seed X.
-/

namespace Unfolding
namespace Graph

/-- One step of a history, with the next root at depth 1 (`leaf`) or 0. -/
def step (leaf : Bool) (X : Graph) : Graph where
  V := X.unfold.V
  adj := X.unfold.forget.adj
  start p := X.start p.val.1 ∧ p.val.2 = (if leaf then 1 else 0)

/-- Apply the letters of a word, first letter first. -/
def run : List Bool → Graph → Graph
  | [], X => X
  | a :: w, X => run w (X.step a)

theorem run_append (u w : List Bool) (X : Graph) : run (u ++ w) X = run w (run u X) := by
  induction u generalizing X with
  | nil => rfl
  | cons a u ih => exact ih _

/-- Exactly one start, and no loops among the arrows. -/
structure Rootlike (X : Graph) : Prop where
  root : ∃ r, X.start r
  unique : ∀ a b, X.start a → X.start b → a = b
  loopless : ∀ v, ¬ X.adj v v

theorem root_path {X : Graph} {r : X.V} (s : X.start r) : X.HasPath r 0 := HasPath.zero s

/-- A step of a rooted graph is a rooted graph. -/
theorem Rootlike.step {X : Graph} (h : Rootlike X) (a : Bool) : Rootlike (X.step a) where
  root := by
    obtain ⟨r, s⟩ := h.root
    cases a
    · exact ⟨⟨(r, 0), Or.inl ⟨rfl, s⟩⟩, s, rfl⟩
    · exact ⟨⟨(r, 1), Or.inr ⟨r, 0, rfl, root_path s, Or.inl rfl⟩⟩, s, rfl⟩
  unique p q hp hq :=
    Subtype.ext (Prod.ext (h.unique _ _ hp.1 hq.1) (hp.2.trans hq.2.symm))
  loopless p l := by
    rcases l with l | l <;> exact absurd l.1 (by omega)

/-! ### Balls -/

/-- `v` is at most `n` arrows from a start. -/
inductive Within (G : Graph) : Nat → G.V → Prop
  | start {n v} : G.start v → Within G n v
  | step {n u v} : Within G n u → G.adj u v → Within G (n + 1) v

/-- The ball of radius `n`: the induced graph on the vertices `Within` n. -/
@[reducible] def ball (G : Graph) (n : Nat) : Graph where
  V := { v : G.V // G.Within n v }
  adj a b := G.adj a.val b.val
  start a := G.start a.val

theorem Hom.within {G H : Graph} (φ : Hom G H) {n v} (w : G.Within n v) : H.Within n (φ.f v) := by
  induction w with
  | start s => exact .start (φ.start _ s)
  | step _ a ih => exact .step ih (φ.adj _ _ a)

def Hom.ball {G H : Graph} (φ : Hom G H) (n : Nat) : Hom (G.ball n) (H.ball n) where
  f a := ⟨φ.f a.val, φ.within a.property⟩
  inj _ _ e := Subtype.ext (φ.inj _ _ (congrArg Subtype.val e))
  adj _ _ h := φ.adj _ _ h
  start _ h := φ.start _ h

def Iso.ball {G H : Graph} (e : Iso G H) (n : Nat) : Iso (G.ball n) (H.ball n) where
  to := e.to.ball n
  inv := e.inv.ball n
  inv_to _ := Subtype.ext (e.inv_to _)
  to_inv _ := Subtype.ext (e.to_inv _)

def Iso.symm {G H : Graph} (e : Iso G H) : Iso H G := ⟨e.inv, e.to, e.to_inv, e.inv_to⟩

def Iso.step {G H : Graph} (e : Iso G H) (a : Bool) : Iso (G.step a) (H.step a) where
  to := ⟨e.to.unfold.f, e.to.unfold.inj, e.to.unfold.forget.adj,
    fun _ h => ⟨e.to.start _ h.1, h.2⟩⟩
  inv := ⟨e.inv.unfold.f, e.inv.unfold.inj, e.inv.unfold.forget.adj,
    fun _ h => ⟨e.inv.start _ h.1, h.2⟩⟩
  inv_to _ := Subtype.ext (Prod.ext (e.inv_to _) rfl)
  to_inv _ := Subtype.ext (Prod.ext (e.to_inv _) rfl)

/-- The inclusion of a ball. -/
@[reducible] def inclusion (X : Graph) (n : Nat) : Hom (X.ball n) X where
  f a := a.val
  inj _ _ e := Subtype.ext e
  adj _ _ h := h
  start _ h := h

theorem Within.mono {X : Graph} {m k : Nat} {x : X.V} (w : X.Within m x) (le : m ≤ k) :
    X.Within k x := by
  induction w generalizing k with
  | start s => exact .start s
  | step _ a ih =>
    cases k with
    | zero => omega
    | succ k => exact .step (ih (by omega)) a

/-- A path of length `d` stays within radius `d`, so the ball of radius `n` has
all the paths of length at most `n`. -/
theorem path_in_ball {X : Graph} {n : Nat} {l} (p : X.IsPath l) :
    ∀ v t, l = v :: t → t.length ≤ n →
      X.Within t.length v ∧ ∀ x ∈ l, X.Within n x := by
  induction p with
  | start s =>
    intro v t e _
    cases e
    refine ⟨.start s, fun x hx => ?_⟩
    rw [List.mem_singleton.mp hx]; exact .start s
  | @step u w l p a new ih =>
    intro v t e len
    cases e
    simp only [List.length_cons] at len
    have before := ih u l rfl (by omega)
    have hw : X.Within (l.length + 1) w := .step before.1 a
    refine ⟨by simpa using hw, fun x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact hw.mono (by omega)
    · exact before.2 x hx

/-- A path of X whose vertices lie in the ball is a path of the ball. -/
theorem lift_path {X : Graph} {n : Nat} {l} (p : X.IsPath l) (all : ∀ x ∈ l, X.Within n x) :
    ∃ l' : List (X.ball n).V, (X.ball n).IsPath l' ∧ l'.map (inclusion X n).f = l := by
  induction p with
  | @start v s =>
    exact ⟨[⟨v, all v (List.mem_singleton.mpr rfl)⟩], .start s, rfl⟩
  | @step u w l p a new ih =>
    obtain ⟨l', p', e⟩ := ih fun x hx => all x (List.mem_cons_of_mem _ hx)
    cases l' with
    | nil => simp at e
    | cons u' t =>
      simp only [List.map_cons, List.cons.injEq] at e
      obtain ⟨e₁, e₂⟩ := e
      refine ⟨⟨w, all w (List.mem_cons_self ..)⟩ :: u' :: t, .step p' ?_ ?_, by simp [e₁, e₂]⟩
      · show X.adj u'.val w
        rw [e₁]; exact a
      · intro mem
        have := List.mem_map_of_mem (f := (inclusion X n).f) mem
        simp only [List.map_cons, e₁, e₂] at this
        exact new this

theorem HasPath.in_ball {X : Graph} {n d : Nat} {v} (p : X.HasPath v d) (le : d ≤ n) :
    X.Within d v ∧ ∀ h : X.Within n v, (X.ball n).HasPath (⟨v, h⟩ : (X.ball n).V) d := by
  obtain ⟨l, p, len⟩ := p
  have key := path_in_ball (n := n) p v l rfl (by omega)
  refine ⟨len ▸ key.1, fun h => ?_⟩
  obtain ⟨l', p', e⟩ := lift_path p key.2
  cases l' with
  | nil => simp at e
  | cons v' t =>
    simp only [List.map_cons, List.cons.injEq] at e
    have ev : v' = (⟨v, h⟩ : (X.ball n).V) := Subtype.ext e.1
    refine ⟨t, ev ▸ p', ?_⟩
    have := congrArg List.length e.2
    simp only [List.length_map] at this
    omega

/-! ### Locality: a ball of the unfolding only needs a ball of the graph -/

/-- The nodes within radius `n` of the next root have depth at most `n`, or are
the leaf root itself. -/
theorem depth_le_false {X : Graph} {n} {p : (X.step false).V}
    (w : (X.step false).Within n p) : p.val.2 ≤ n := by
  induction w with
  | start s => have := s.2; simp at this; omega
  | step _ a ih =>
    rcases a with a | a
    · have := a.1; omega
    · have := a.1; omega

theorem depth_le_true {X : Graph} (h : Rootlike X) {n} {p : (X.step true).V}
    (w : (X.step true).Within n p) : p.val.2 + 1 ≤ n ∨ (X.start p.val.1 ∧ p.val.2 = 1) := by
  induction w with
  | start s => exact Or.inr ⟨s.1, s.2⟩
  | @step n u v _ a ih =>
    rcases ih with ih | ⟨su, du⟩
    · left
      rcases a with a | a
      · have := a.1; omega
      · have := a.1; omega
    · -- from the leaf the only way is back to the origin
      left
      rcases a with ⟨dv, path, _⟩ | ⟨dv, path, next⟩
      · -- a path of length 1 cannot end at the root
        rw [du] at path
        obtain ⟨l, pl, len⟩ := path
        cases pl with
        | start _ => simp at len
        | @step x _ l p a new =>
          have l0 : l = [] := by
            cases l with
            | nil => rfl
            | cons => simp at len
          subst l0
          cases p with
          | start sx => exact absurd (List.mem_singleton.mpr (h.unique _ _ su sx)) new
      · have : v.val.2 = 0 := by omega
        omega

/-- `R` is the radius needed below, `S` the radius obtained above. -/
theorem local_step {X : Graph} (h : Rootlike X) (a : Bool) (R : Nat) :
    Nonempty (Iso ((X.step a).ball (if a then R + 1 else R))
      (((X.ball R).step a).ball (if a then R + 1 else R))) := by
  generalize hS : (if a then R + 1 else R) = S
  let inc : Hom ((X.ball R).step a) (X.step a) :=
    ⟨(inclusion X R).unfold.f, (inclusion X R).unfold.inj,
      (inclusion X R).unfold.forget.adj, fun _ s => ⟨s.1, s.2⟩⟩
  -- every node of the ball above has a path short enough to lie in the ball below
  have depth : ∀ p : (X.step a).V, (X.step a).Within S p →
      p.val.2 ≤ R ∨ (X.start p.val.1 ∧ p.val.2 = 1) := by
    intro p w
    cases a with
    | false =>
      simp at hS; subst hS
      exact Or.inl (depth_le_false w)
    | true =>
      simp at hS; subst hS
      rcases depth_le_true h w with d | d
      · exact Or.inl (by omega)
      · exact Or.inr d
  -- so it is a node there
  have node : ∀ p : (X.step a).V, (X.step a).Within S p →
      ∃ hv : X.Within R p.val.1, (X.ball R).Node ⟨p.val.1, hv⟩ p.val.2 := by
    intro p w
    have leafCase : X.start p.val.1 → p.val.2 = 1 →
        ∃ hv : X.Within R p.val.1, (X.ball R).Node ⟨p.val.1, hv⟩ p.val.2 := by
      intro s d
      refine ⟨.start s, Or.inr ⟨⟨p.val.1, .start s⟩, 0, d, ?_, Or.inl rfl⟩⟩
      exact HasPath.zero (G := X.ball R) s
    rcases depth p w with dR | ⟨s, d⟩
    · rcases p.property with ⟨d0, s⟩ | ⟨u, m, e, path, next⟩
      · exact ⟨.start s, Or.inl ⟨d0, s⟩⟩
      · have up := HasPath.in_ball (n := R) path (by omega)
        have hu : X.Within R u := up.1.mono (by omega)
        have hv : X.Within R p.val.1 := by
          rcases next with e' | adj
          · rw [e']; exact hu
          · exact (Within.step up.1 adj).mono (by omega)
        refine ⟨hv, Or.inr ⟨⟨u, hu⟩, m, e, up.2 hu, ?_⟩⟩
        rcases next with e' | adj
        · exact Or.inl (Subtype.ext e')
        · exact Or.inr adj
    · exact leafCase s d
  let down : ∀ p : (X.step a).V, (X.step a).Within S p → ((X.ball R).step a).V :=
    fun p w => ⟨(⟨p.val.1, (node p w).1⟩, p.val.2), (node p w).2⟩
  have inc_down : ∀ p w, inc.f (down p w) = p := fun _ _ => rfl
  -- arrows between such nodes are arrows below
  have arrow : ∀ p q (wp : (X.step a).Within S p) (wq : (X.step a).Within S q),
      X.unfold.adj p q → (X.ball R).unfold.adj (down p wp) (down q wq) := by
    intro p q wp wq ⟨e, path, next⟩
    have le : p.val.2 ≤ R := by
      rcases depth q wq with d | ⟨_, d⟩ <;> omega
    refine ⟨e, (HasPath.in_ball path le).2 (node p wp).1, ?_⟩
    rcases next with e' | adj
    · exact Or.inl (Subtype.ext e')
    · exact Or.inr adj
  have adj_down : ∀ p q (wp : (X.step a).Within S p) (wq : (X.step a).Within S q),
      (X.step a).adj p q → ((X.ball R).step a).adj (down p wp) (down q wq) := by
    intro p q wp wq pq
    rcases pq with pq | qp
    · exact Or.inl (arrow p q wp wq pq)
    · exact Or.inr (arrow q p wq wp qp)
  have within_down : ∀ n p (w : (X.step a).Within n p) (le : n ≤ S),
      ((X.ball R).step a).Within n (down p (w.mono le)) := by
    intro n p w
    induction w with
    | start s => intro _; exact .start ⟨s.1, s.2⟩
    | step wu uv ih =>
      intro le
      exact .step (ih (by omega)) (adj_down _ _ (wu.mono (by omega)) ((Within.step wu uv).mono le) uv)
  exact ⟨{
    to := {
      f := fun p => ⟨down p.val p.property, within_down S p.val p.property (Nat.le_refl _)⟩
      inj := fun p q e => Subtype.ext (by
        have := congrArg (fun z => inc.f z.val) e
        simpa only [inc_down] using this)
      adj := fun p q pq => adj_down _ _ p.property q.property pq
      start := fun _ s => ⟨s.1, s.2⟩ }
    inv := inc.ball S
    inv_to := fun _ => Subtype.ext rfl
    to_inv := fun q => Subtype.ext (inc.inj _ _
      (inc_down (inc.f q.val) ((inc.ball S).f q).property)) }⟩

/-! ### The theorem -/

theorem Rootlike.ball {X : Graph} (h : Rootlike X) (n : Nat) : Rootlike (X.ball n) where
  root := by
    obtain ⟨r, s⟩ := h.root
    exact ⟨⟨r, .start s⟩, s⟩
  unique _ _ sa sb := Subtype.ext (h.unique _ _ sa sb)
  loopless v l := h.loopless v.val l

/-- The ball of radius 0 is the root alone, whatever the graph. -/
theorem ball_zero {X Y : Graph} (x : Rootlike X) (y : Rootlike Y) :
    Nonempty (Iso (X.ball 0) (Y.ball 0)) := by
  have only : ∀ {Z : Graph} (v : (Z.ball 0).V), Z.start v.val := by
    intro Z ⟨v, w⟩
    cases w with
    | start s => exact s
  obtain ⟨r, sr⟩ := x.root
  obtain ⟨s, ss⟩ := y.root
  have map : ∀ {X Y : Graph}, Rootlike X → Rootlike Y → ∀ s : Y.V, Y.start s →
      ∃ φ : Hom (X.ball 0) (Y.ball 0), ∀ v, (φ.f v).val = s := by
    intro X Y x _ s ss
    refine ⟨⟨fun _ => ⟨s, .start ss⟩, fun a b _ => ?_, fun a b l => ?_, fun _ _ => ss⟩,
      fun _ => rfl⟩
    · exact Subtype.ext (x.unique _ _ (only a) (only b))
    · have e := x.unique _ _ (only a) (only b)
      have l' : X.adj a.val b.val := l
      rw [← e] at l'
      exact absurd l' (x.loopless _)
  obtain ⟨φ, _⟩ := map x y s ss
  obtain ⟨ψ, _⟩ := map y x r sr
  exact ⟨{
    to := φ
    inv := ψ
    inv_to := fun v => Subtype.ext (x.unique _ _ (only _) (only v))
    to_inv := fun v => Subtype.ext (y.unique _ _ (only _) (only v)) }⟩

/-- One letter: a `true` widens the radius of agreement by one. -/
theorem agree_step {X Y : Graph} (x : Rootlike X) (y : Rootlike Y) (a : Bool) {R : Nat}
    (e : Nonempty (Iso (X.ball R) (Y.ball R))) :
    Nonempty (Iso ((X.step a).ball (if a then R + 1 else R))
      ((Y.step a).ball (if a then R + 1 else R))) := by
  obtain ⟨e⟩ := e
  obtain ⟨l⟩ := local_step x a R
  obtain ⟨r⟩ := local_step y a R
  exact ⟨r.symm.comp (((e.step a).ball _).comp l)⟩

theorem agree_run (w : List Bool) : ∀ {X Y : Graph}, Rootlike X → Rootlike Y → ∀ {R : Nat},
    Nonempty (Iso (X.ball R) (Y.ball R)) →
    Nonempty (Iso ((run w X).ball (R + w.count true)) ((run w Y).ball (R + w.count true))) := by
  induction w with
  | nil => intro X Y _ _ R e; simpa [run] using e
  | cons a w ih =>
    intro X Y x y R e
    have next := ih (x.step a) (y.step a) (agree_step x y a e)
    have : (if a then R + 1 else R) + w.count true = R + (a :: w).count true := by
      cases a <;> simp <;> omega
    rw [this] at next
    exact next

/-- **Unfolding forgets its seed.** After a word with R letters `true`, the ball
of radius R about the root does not depend on the graph the history began with. -/
theorem forgets_seed (w : List Bool) {X Y : Graph} (x : Rootlike X) (y : Rootlike Y) :
    Nonempty (Iso ((run w X).ball (w.count true)) ((run w Y).ball (w.count true))) := by
  simpa using agree_run w x y (ball_zero x y)

theorem Rootlike.run (w : List Bool) : ∀ {X : Graph}, Rootlike X → Rootlike (run w X) := by
  induction w with
  | nil => intro _ h; exact h
  | cons a w ih => intro _ h; exact ih (h.step a)

/-- In particular the ball depends only on the recent past: any earlier letters
may be put in front. -/
theorem forgets_past (u w : List Bool) {X : Graph} (x : Rootlike X) :
    Nonempty (Iso ((run (u ++ w) X).ball (w.count true)) ((run w X).ball (w.count true))) := by
  rw [run_append]
  exact forgets_seed w (x.run u) x

theorem rootlike_point : Rootlike point where
  root := ⟨(), trivial⟩
  unique _ _ _ _ := rfl
  loopless _ h := h

end Graph
end Unfolding
