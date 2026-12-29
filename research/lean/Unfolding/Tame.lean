import Unfolding.Criterion

/-!
The tame cases of `docs/growth/ingredients.md`: no meeting, and no memory.

Without merging every history consists of trees with (3^k + 1)/2 vertices.
Without any memory, and in fact with every memory, a ball of radius R in G_{k+1}
has at most (2R+1)^k vertices: only the diameter can make G_k large.
-/

namespace Unfolding
namespace Graph

/-! ## Trees -/

/-- A tree: joined up, with only one path between two vertices. -/
structure IsTree (G : Graph) : Prop where
  symm : Symm G
  loopless : ∀ v, ¬ G.adj v v
  conn : ∀ r v : G.V, ∃ l, (G.at_ r).IsPath (v :: l)
  unique : ∀ (r v : G.V) l l', (G.at_ r).IsPath (v :: l) → (G.at_ r).IsPath (v :: l') → l = l'

/-- `v` is `x` or an ancestor of it, when `P a b` says `a` is the parent of `b`. -/
inductive Below {α : Type} (P : α → α → Prop) (v : α) : α → Prop
  | refl : Below P v v
  | child {y z} : Below P v y → P y z → Below P v z

theorem Below.trans {α : Type} {P : α → α → Prop} {a b c : α} (p : Below P a b)
    (q : Below P b c) : Below P a c := by
  induction q with
  | refl => exact p
  | child _ e ih => exact .child ih e

/-- Each vertex has at most one parent, one level above it. -/
structure Parented (H : Graph) (P : H.V → H.V → Prop) (lv : H.V → Nat) : Prop where
  adj : ∀ a b, H.adj a b ↔ P a b ∨ P b a
  level : ∀ a b, P a b → lv b = lv a + 1
  one : ∀ a a' b, P a b → P a' b → a = a'

theorem IsPath.start_mem {G : Graph} {r : G.V} {l : List (G.at_ r).V} (p : (G.at_ r).IsPath l) :
    r ∈ l := by
  induction p with
  | start s => exact List.mem_singleton.mpr (show _ = _ from s).symm
  | step _ _ _ ih => exact List.mem_cons_of_mem _ ih

/-- In a parented graph there is only one path between two vertices. -/
theorem Parented.unique {H : Graph} {P lv} (F : Parented H P lv) (r : H.V) :
    ∀ (m : List (H.at_ r).V), (H.at_ r).IsPath m → ∀ v l l', m = v :: l →
      (H.at_ r).IsPath (v :: l') → l = l' := by
  -- a path whose last step goes to a parent only ever went to parents
  have climbing : ∀ (m : List (H.at_ r).V), (H.at_ r).IsPath m → ∀ (x u : H.V) (t : List H.V),
      m = x :: u :: t → P x u → Below P x r := by
    intro m p
    induction p with
    | start _ => intro x u t e; cases (List.cons.inj e).2
    | @step u w l p a new ih =>
      intro x y t e q
      obtain ⟨rfl, e'⟩ := List.cons.inj e
      obtain ⟨rfl, rfl⟩ := List.cons.inj e'
      cases l with
      | nil =>
        have : u = r := by
          have := p.start_mem
          exact (List.mem_singleton.mp this).symm
        exact this ▸ .child .refl q
      | cons z l =>
        have back : H.adj z u := by
          cases p with
          | step _ a _ => exact a
        rcases (F.adj _ _).mp back with h | h
        · have : z = w := F.one _ _ _ h q
          exact absurd (this ▸ List.mem_cons_of_mem _ List.mem_cons_self) new
        · exact (Below.child .refl q).trans (ih u z l rfl h)
  -- a path from below `v` that misses `v` stays below `v`
  have stays : ∀ (v : H.V), Below P v r → ∀ (m : List (H.at_ r).V), (H.at_ r).IsPath m →
      ∀ x t, m = x :: t → v ∉ m → Below P v x ∧ x ≠ v := by
    intro v below m p
    induction p with
    | @start y s =>
      intro x t e out
      obtain ⟨rfl, _⟩ := List.cons.inj e
      have s' : y = r := s
      refine ⟨s' ▸ below, fun h => out (List.mem_singleton.mpr h.symm)⟩
    | @step u w l p a new ih =>
      intro x t e out
      obtain ⟨rfl, _⟩ := List.cons.inj e
      have ⟨bu, ne⟩ := ih u l rfl fun h => out (List.mem_cons_of_mem _ h)
      refine ⟨?_, fun h => out (h ▸ List.mem_cons_self)⟩
      rcases (F.adj _ _).mp a with h | h
      · exact .child bu h
      · cases bu with
        | refl => exact absurd rfl ne
        | @child y _ b e' => exact F.one _ _ _ e' h ▸ b
  have low : ∀ a x, Below P a x → a = x ∨ lv a < lv x := by
    intro a x b
    induction b with
    | refl => exact Or.inl rfl
    | child _ p ih =>
      have := F.level _ _ p
      rcases ih with rfl | h <;> exact Or.inr (by omega)
  intro m p
  induction p with
  | @start y s =>
    intro v l l' e q
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    have s' : y = r := s
    cases q with
    | start _ => rfl
    | step q _ new => exact absurd (s' ▸ q.start_mem) new
  | @step u w t p a new ih =>
    intro v l l' e q
    obtain ⟨rfl, rfl⟩ := List.cons.inj e
    cases q with
    | start s =>
      have s' : w = r := s
      exact absurd (s'.symm ▸ p.start_mem) new
    | @step u' _ t' q a' new' =>
      have same : u = u' → u :: t = u' :: t' := by
        intro h
        subst h
        rw [ih u t t' rfl q]
      apply same
      rcases (F.adj _ _).mp a with h | h <;> rcases (F.adj _ _).mp a' with h' | h'
      · exact F.one _ _ _ h h'
      · -- one comes down to `w`, the other climbs to it
        have b := climbing _ (.step q a' new') w u' t' rfl h'
        have ⟨bu, ne⟩ := stays w b _ p u t rfl new
        have := low _ _ bu
        have := F.level _ _ h
        rcases low _ _ bu with e | _
        · exact absurd e.symm ne
        · omega
      · have b := climbing _ (.step p a new) w u t rfl h
        have ⟨bu, ne⟩ := stays w b _ q u' t' rfl new'
        have := F.level _ _ h'
        rcases low _ _ bu with e | _
        · exact absurd e.symm ne
        · omega
      · -- both climb, and `r` has only one ancestor on each level
        have b := climbing _ (.step p a new) w u t rfl h
        have b' := climbing _ (.step q a' new') w u' t' rfl h'
        have bu : Below P u r := by
          cases t with
          | nil => exact (List.mem_singleton.mp p.start_mem) ▸ .refl
          | cons z t =>
            have back : H.adj z u := by
              cases p with
              | step _ a _ => exact a
            rcases (F.adj _ _).mp back with g | g
            · have : z = w := F.one _ _ _ g h
              exact absurd (this ▸ List.mem_cons_of_mem _ List.mem_cons_self) new
            · exact climbing _ p u z t rfl g
        have bu' : Below P u' r := by
          cases t' with
          | nil => exact (List.mem_singleton.mp q.start_mem) ▸ .refl
          | cons z t' =>
            have back : H.adj z u' := by
              cases q with
              | step _ a _ => exact a
            rcases (F.adj _ _).mp back with g | g
            · have : z = w := F.one _ _ _ g h'
              exact absurd (this ▸ List.mem_cons_of_mem _ List.mem_cons_self) new'
            · exact climbing _ q u' z t' rfl g
        have level : ∀ a x, Below P a x → ∀ c, Below P c x → lv a = lv c → a = c := by
          intro a x ba
          induction ba with
          | refl =>
            intro c bc e
            rcases low _ _ bc with h | h
            · exact h.symm
            · omega
          | @child y z ba p ih =>
            intro c bc e
            cases bc with
            | refl =>
              rcases low _ _ (Below.child ba p) with h | h
              · exact h
              · omega
            | child bc p' => exact ih c (F.one _ _ _ p' p ▸ bc) e
        have := F.level _ _ h
        have := F.level _ _ h'
        exact level _ _ bu _ bu' (by omega)

/-! ## No meeting: the tree of walks -/

/-- U(G, r) without merging: a node is a walk, newest vertex first, that is a path
or a lasso. A walk goes on only while it is a path. -/
def walkTree (G : Graph) (r : G.V) : Graph where
  V := { l : List G.V // l = [r] ∨ ∃ w u t, l = w :: u :: t ∧
    (G.at_ r).IsPath (u :: t) ∧ G.Next u w }
  adj a b := ((G.at_ r).IsPath a.val ∧ ∃ x, b.val = x :: a.val) ∨
    ((G.at_ r).IsPath b.val ∧ ∃ x, a.val = x :: b.val)
  start a := a.val = [r]

theorem walkTree_isTree (G : Graph) (r : G.V) : IsTree (walkTree G r) := by
  have F : Parented (walkTree G r)
      (fun a b => (G.at_ r).IsPath a.val ∧ ∃ x, b.val = x :: a.val) (fun a => a.val.length) :=
    ⟨fun _ _ => Iff.rfl, fun _ _ ⟨_, _, e⟩ => by simp [e],
      fun _ _ _ ⟨_, _, e⟩ ⟨_, _, e'⟩ => Subtype.ext (List.cons.inj (e.symm.trans e')).2⟩
  have s : Symm (walkTree G r) := fun _ _ h => Or.symm h
  refine ⟨s, fun v h => ?_, ?_, fun x v l l' p q => F.unique x _ p v l l' rfl q⟩
  · rcases h with ⟨_, _, e⟩ | ⟨_, _, e⟩ <;>
      exact absurd (congrArg List.length e) (by simp)
  · let o : (walkTree G r).V := ⟨[r], Or.inl rfl⟩
    -- every walk is joined to the walk that stays at the root
    have up : ∀ (m : List (G.at_ r).V), (G.at_ r).IsPath m → ∀ h, Walk (walkTree G r) o ⟨m, h⟩ := by
      intro m p
      induction p with
      | @start v s' =>
        intro h
        have : v = r := s'
        have e : (⟨[v], h⟩ : (walkTree G r).V) = o := Subtype.ext (by simp [o, this])
        exact e.symm ▸ .nil
      | @step u w l p a _ ih =>
        intro h
        have hu : u :: l = [r] ∨ ∃ w' u' t, u :: l = w' :: u' :: t ∧
            (G.at_ r).IsPath (u' :: t) ∧ G.Next u' w' := by
          cases p with
          | start s' => exact Or.inl (congrArg (fun x => [x]) s')
          | step p a' _ => exact Or.inr ⟨_, _, _, rfl, p, Or.inr a'⟩
        exact .cons (ih hu) (Or.inl ⟨p, w, rfl⟩)
    have all : ∀ x : (walkTree G r).V, Walk (walkTree G r) o x := by
      intro ⟨m, h⟩
      have h' := h
      rcases h' with e | ⟨w, u, t, e, p, _⟩
      · have : (⟨m, h⟩ : (walkTree G r).V) = o := Subtype.ext e
        exact this.symm ▸ .nil
      · subst e
        have hu : u :: t = [r] ∨ ∃ w' u' t', u :: t = w' :: u' :: t' ∧
            (G.at_ r).IsPath (u' :: t') ∧ G.Next u' w' := by
          cases p with
          | start s' => exact Or.inl (congrArg (fun x => [x]) s')
          | step p a' _ => exact Or.inr ⟨_, _, _, rfl, p, Or.inr a'⟩
        exact .cons (up _ p hu) (Or.inl ⟨p, w, rfl⟩)
    intro x v
    obtain ⟨_, l, p, _⟩ := (((all x).symm s).trans (all v)).hasPath
    exact ⟨l, p⟩

/-- A tree with `n` vertices has `3n - 1` walks, whatever the root. -/
theorem walkTree_size {G : Graph} (T : IsTree G) (r : G.V) {n : Nat} (size : HasSize G.V n) :
    HasSize (walkTree G r).V (3 * n - 1) := by
  classical
  obtain ⟨vs, ⟨nd, all⟩, len⟩ := size
  let path : G.V → List G.V := fun v => Classical.choose (T.conn r v)
  have ok : ∀ v, (G.at_ r).IsPath (v :: path v) := fun v => Classical.choose_spec (T.conn r v)
  have only : ∀ v t, (G.at_ r).IsPath (v :: t) → t = path v :=
    fun v t p => T.unique r v _ _ p (ok v)
  have at_root : path r = [] := (only r [] (.start (G := G.at_ r) rfl)).symm
  have away : ∀ v, v ≠ r → ∃ u t, path v = u :: t ∧ G.adj u v ∧ v ∉ u :: t := by
    intro v ne
    have p := ok v
    revert p
    generalize path v = m
    intro p
    cases p with
    | start s => exact absurd s ne
    | step _ a new => exact ⟨_, _, rfl, a, new⟩
  let A := vs.map fun v => v :: path v
  let B := vs.map fun v => v :: v :: path v
  let C := (vs.erase r).map fun v => (path v).headD v :: v :: path v
  have erased : ∀ v, v ∈ vs.erase r ↔ v ≠ r := fun v => by
    rw [nd.mem_erase_iff]; exact ⟨fun h => h.1, fun h => ⟨h, all v⟩⟩
  have shapeC : ∀ x ∈ C, ∃ v u t, x = u :: v :: u :: t ∧ path v = u :: t ∧
      G.adj u v ∧ v ∉ u :: t := by
    intro x hx
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hx
    obtain ⟨u, t, e, a, new⟩ := away v ((erased v).mp hv)
    exact ⟨v, u, t, by simp [e], e, a, new⟩
  have nodeA : ∀ x ∈ A, x = [r] ∨ ∃ w u t, x = w :: u :: t ∧
      (G.at_ r).IsPath (u :: t) ∧ G.Next u w := by
    intro x hx
    obtain ⟨v, _, rfl⟩ := List.mem_map.mp hx
    by_cases h : v = r
    · exact Or.inl (by simp [h, at_root])
    · obtain ⟨u, t, e, a, _⟩ := away v h
      have p := ok v
      rw [e] at p ⊢
      cases p with
      | step p _ _ => exact Or.inr ⟨_, _, _, rfl, p, Or.inr a⟩
  have node : ∀ x ∈ A ++ B ++ C, x = [r] ∨ ∃ w u t, x = w :: u :: t ∧
      (G.at_ r).IsPath (u :: t) ∧ G.Next u w := by
    intro x hx
    rcases List.mem_append.mp hx with hx | hx
    rcases List.mem_append.mp hx with hx | hx
    · exact nodeA x hx
    · obtain ⟨v, _, rfl⟩ := List.mem_map.mp hx
      exact Or.inr ⟨_, _, _, rfl, ok v, Or.inl rfl⟩
    · obtain ⟨v, u, t, rfl, e, a, _⟩ := shapeC x hx
      exact Or.inr ⟨_, _, _, rfl, e ▸ ok v, Or.inr (T.symm _ _ a)⟩
  have complete : ∀ x : (walkTree G r).V, x.val ∈ A ++ B ++ C := by
    intro ⟨x, hx⟩
    show x ∈ A ++ B ++ C
    have inA : ∀ v t, (G.at_ r).IsPath (v :: t) → v :: t ∈ A := fun v t p =>
      List.mem_map.mpr ⟨v, all v, congrArg (List.cons v) (only v t p).symm⟩
    have first : ∀ y, y ∈ A → y ∈ A ++ B ++ C := fun y h =>
      List.mem_append_left _ (List.mem_append_left _ h)
    rcases hx with rfl | ⟨w, u, t, rfl, p, next⟩
    · exact first _ (inA r [] (.start (G := G.at_ r) rfl))
    · rcases (next : w = u ∨ G.adj u w) with h | a
      · refine List.mem_append_left _ (List.mem_append_right _ (List.mem_map.mpr ⟨u, all u, ?_⟩))
        rw [h, only u t p]
      · by_cases seen : w ∈ u :: t
        · -- the walk steps back, to the vertex it just came from
          have ne : w ≠ u := fun h => T.loopless u (h ▸ a)
          have mem : w ∈ t := (List.mem_cons.mp seen).resolve_left ne
          obtain ⟨s, t2, e⟩ := List.append_of_mem mem
          have q : (G.at_ r).IsPath (w :: t2) :=
            IsPath.suffix (G := G.at_ r) (x := w) (t := t2) _ p
              ⟨u :: s, congrArg (List.cons u) e.symm⟩
          have new : u ∉ w :: t2 := by
            intro h
            have nd' := p.nodup
            refine (List.nodup_cons.mp nd').1 ?_
            rw [e]; exact List.mem_append_right _ h
          have q' : (G.at_ r).IsPath (u :: w :: t2) :=
            .step (G := G.at_ r) q (T.symm _ _ a) new
          have et : t = w :: t2 := (only u t p).trans (only u _ q').symm
          have ur : u ≠ r := by
            intro h
            have := only u t p
            rw [h, at_root] at this
            rw [this] at mem
            exact absurd mem (by simp)
          refine List.mem_append_right _ (List.mem_map.mpr ⟨u, (erased u).mpr ur, ?_⟩)
          rw [← only u t p, et]; rfl
        · exact first _ (inA w (u :: t) (.step (G := G.at_ r) p a seen))
  have map_nodup : ∀ (l : List G.V) (f : G.V → List G.V), l.Nodup →
      (∀ a ∈ l, ∀ b ∈ l, f a = f b → a = b) → (l.map f).Nodup := by
    intro l f h inj
    refine List.pairwise_map.mpr (List.Pairwise.imp_of_mem ?_ h)
    intro a b ha hb ne e
    exact ne (inj a ha b hb e)
  have ndA : A.Nodup := map_nodup _ _ nd fun a _ b _ e => (List.cons.inj e).1
  have ndB : B.Nodup := map_nodup _ _ nd fun a _ b _ e => (List.cons.inj e).1
  have ndC : C.Nodup := map_nodup _ _ (nd.erase r) fun a _ b _ e =>
    (List.cons.inj (List.cons.inj e).2).1
  have pathA : ∀ x ∈ A, x.Nodup := by
    intro x hx
    obtain ⟨v, _, rfl⟩ := List.mem_map.mp hx
    exact (ok v).nodup
  have twice : ∀ x, x ∈ B ∨ x ∈ C → ¬ x.Nodup := by
    intro x hx h
    rcases hx with hx | hx
    · obtain ⟨v, _, rfl⟩ := List.mem_map.mp hx
      exact (List.nodup_cons.mp h).1 List.mem_cons_self
    · obtain ⟨v, u, t, rfl, _⟩ := shapeC x hx
      exact (List.nodup_cons.mp h).1 (by simp)
  have ndAll : (A ++ B ++ C).Nodup := by
    refine List.nodup_append.mpr ⟨List.nodup_append.mpr ⟨ndA, ndB, ?_⟩, ndC, ?_⟩
    · intro a ha b hb e
      exact twice b (Or.inl hb) (e ▸ pathA a ha)
    · intro a ha b hb e
      subst e
      rcases List.mem_append.mp ha with ha | ha
      · exact twice a (Or.inr hb) (pathA a ha)
      · obtain ⟨v, _, rfl⟩ := List.mem_map.mp ha
        obtain ⟨v', u, t, e, _, edge, _⟩ := shapeC _ hb
        have h1 := List.cons.inj e
        have h2 := List.cons.inj h1.2
        rw [← h1.1, ← h2.1] at edge
        exact T.loopless _ edge
  refine ⟨(A ++ B ++ C).pmap (fun x h => (⟨x, h⟩ : (walkTree G r).V)) node, ⟨?_, ?_⟩, ?_⟩
  · refine List.Pairwise.pmap (R := (· ≠ ·)) ndAll _ ?_
    intro a _ b _ ne e
    exact ne (congrArg Subtype.val e)
  · intro x
    exact List.mem_pmap.mpr ⟨x.val, complete x, rfl⟩
  · have : r ∈ vs := all r
    have pos : 0 < vs.length := List.length_pos_of_mem this
    have lA : A.length = vs.length := List.length_map ..
    have lB : B.length = vs.length := List.length_map ..
    have lC : C.length = vs.length - 1 :=
      (List.length_map ..).trans (List.length_erase_of_mem this)
    refine (List.length_pmap ..).trans ?_
    rw [List.length_append, List.length_append, lA, lB, lC]
    omega

/-- The histories without merging. -/
inductive Unmerged : Nat → Graph → Prop
  | point : Unmerged 0 point
  | step {k G} (h : Unmerged k G) (r : G.V) : Unmerged (k + 1) (walkTree G r)

/-- **No meeting**: every G_{k+1} is a tree with (3^k + 1) / 2 vertices. -/
theorem unmerged_tree_size {k G} (h : Unmerged k G) :
    IsTree G ∧ ∃ n, HasSize G.V n ∧ 2 * n = 3 ^ k + 1 := by
  induction h with
  | point =>
    refine ⟨⟨fun _ _ h => h.elim, fun _ h => h, fun r v => ⟨[], .start (G := point.at_ r) rfl⟩,
      fun r v l l' p q => ?_⟩, 1, ⟨[()], ⟨show [()].Nodup by simp,
        fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩, rfl⟩
    have nil : ∀ m, (point.at_ r).IsPath (v :: m) → m = [] := by
      intro m p
      cases p with
      | start _ => rfl
      | step _ a _ => exact a.elim
    rw [nil l p, nil l' q]
  | @step k G _ r ih =>
    obtain ⟨T, n, size, e⟩ := ih
    refine ⟨walkTree_isTree _ r, _, walkTree_size T r size, ?_⟩
    have : 1 ≤ 3 ^ k := Nat.one_le_pow _ 3 (by omega)
    rw [Nat.pow_succ]
    omega

/-! ## No memory: large only because the diameter is -/

/-- `y` is within `R` steps of `x`. -/
inductive Near (G : Graph) (x : G.V) : Nat → G.V → Prop
  | refl : Near G x 0 x
  | wait {R y} : Near G x R y → Near G x (R + 1) y
  | step {R y z} : Near G x R y → G.adj y z → Near G x (R + 1) z

/-- A ball of radius `R` has at most `B R` vertices. -/
def Balls (G : Graph) (B : Nat → Nat) : Prop :=
  ∀ (x : G.V) R, ∃ l : List G.V, l.length ≤ B R ∧ ∀ y, Near G x R y → y ∈ l

theorem length_flatMap_le {α β : Type} (f : α → List β) (c : Nat) (l : List α)
    (h : ∀ a, (f a).length ≤ c) : (l.flatMap f).length ≤ l.length * c := by
  induction l with
  | nil => simp
  | cons a l ih =>
    have := h a
    simp only [List.flatMap_cons, List.length_append, List.length_cons, Nat.add_mul, Nat.one_mul]
    omega

/-- One unfolding adds one dimension, whatever the memory. -/
theorem growM_balls (P : Memory) {G : Graph} (s : Symm G) (r : G.V) {B : Nat → Nat}
    (b : Balls G B) : Balls (growM P G r) fun R => B R * (2 * R + 1) := by
  classical
  intro x R
  have close : ∀ R y, Near (growM P G r) x R y →
      Near G x.val.1 R y.val.1 ∧ y.val.2 ≤ x.val.2 + R ∧ x.val.2 ≤ y.val.2 + R := by
    intro R y h
    induction h with
    | refl => exact ⟨.refl, by omega, by omega⟩
    | wait _ ih => exact ⟨.wait ih.1, by omega, by omega⟩
    | @step R y z _ a ih =>
      obtain ⟨near, hi, lo⟩ := ih
      have move : ∀ u v : G.V, Near G x.val.1 R u → v = u ∨ G.adj u v →
          Near G x.val.1 (R + 1) v := by
        intro u v n h
        rcases h with rfl | h
        · exact .wait n
        · exact .step n h
      rcases a with ⟨e, _, n⟩ | ⟨e, _, n⟩
      · exact ⟨move _ _ near n, by omega, by omega⟩
      · refine ⟨move _ _ near ?_, by omega, by omega⟩
        rcases (n : y.val.1 = z.val.1 ∨ G.adj z.val.1 y.val.1) with h | h
        · exact Or.inl h.symm
        · exact Or.inr (s _ _ h)
  obtain ⟨l, small, cover⟩ := b x.val.1 R
  let column : G.V → List (growM P G r).V := fun v =>
    (List.range (2 * R + 1)).filterMap fun i =>
      if h : ((x.val.2 + i - R = 0 ∧ (G.at_ r).start v) ∨
          ∃ u m, x.val.2 + i - R = m + 1 ∧ P.lengths (G.at_ r) u m ∧ (G.at_ r).Next u v)
      then some ⟨(v, x.val.2 + i - R), h⟩ else none
  refine ⟨l.flatMap column, ?_, fun y h => ?_⟩
  · refine Nat.le_trans (length_flatMap_le column (2 * R + 1) l fun v => ?_)
      (Nat.mul_le_mul_right _ small)
    exact Nat.le_trans (List.length_filterMap_le _ _) (by simp)
  · obtain ⟨near, hi, lo⟩ := close R y h
    refine List.mem_flatMap.mpr ⟨y.val.1, cover _ near, List.mem_filterMap.mpr
      ⟨y.val.2 + R - x.val.2, List.mem_range.mpr (by omega), ?_⟩⟩
    have e : x.val.2 + (y.val.2 + R - x.val.2) - R = y.val.2 := by omega
    have p := y.property
    rw [dif_pos (by rw [e]; exact p)]
    exact congrArg some (Subtype.ext (Prod.ext rfl e))

/-- Under every memory, balls of radius `R` in G_{k+1} have at most (2R+1)^k
vertices. -/
theorem Remembered.balls {P k G} (h : Remembered P k G) : Balls G fun R => (2 * R + 1) ^ k := by
  induction h with
  | point => exact fun _ _ => ⟨[()], Nat.le_of_eq (show [()].length = 1 from rfl), fun _ _ => List.mem_singleton.mpr rfl⟩
  | @step k G h r ih =>
    have s : Symm G := h.grows.good.symm
    exact growM_balls P s r ih

/-- With no memory a walk that can end at `v` after `d` steps can also end there
after `d + 1`: it waits. So G_2 is already an infinite ray. -/
theorem forever_wait {G : Graph} {v : G.V} {d : Nat} (h : forever.lengths G v d) :
    forever.lengths G v (d + 1) := by
  obtain ⟨l, w, _, len⟩ := h
  exact ⟨v :: l, .step w (Or.inl rfl), trivial, congrArg (· + 1) len⟩

end Graph
end Unfolding
