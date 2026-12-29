import Unfolding.Memories

/-!
**Repeated directed edge: every length from d to A - d, and no other**
(`docs/other-rules/repeat-rules.md`, section 3).

G is finite and connected with two-way edges, r is the root, d is the distance
from r to u, and A counts the directed edges, stays included. `arcLengths_iff`
says that `arcTrails` lets a walk from r reach u in L steps exactly when
d ≤ L and L + d ≤ A.
-/

namespace Unfolding
namespace Graph

/-- A finite graph seen as data: its vertices and its directed edges with the
stays, each listed once. Pairs are (to, from), as in `arcs`. -/
structure Listed (G : Graph) where
  vertices : List G.V
  vertex_nodup : vertices.Nodup
  vertex_all : ∀ v, v ∈ vertices
  edges : List (G.V × G.V)
  edge_nodup : edges.Nodup
  edge_iff : ∀ p, p ∈ edges ↔ G.Next p.2 p.1

theorem next_of_mem_arcs {H : Graph} {l} (w : H.IsWalk l) : ∀ p ∈ arcs l, H.Next p.2 p.1 := by
  induction w with
  | start => simp [arcs]
  | step _ n ih =>
    intro p hp
    rcases List.mem_cons.mp hp with rfl | hp
    · exact n
    · exact ih p hp

theorem adj_of_mem_arcs {H : Graph} {l} (w : H.IsPath l) : ∀ p ∈ arcs l, H.adj p.2 p.1 := by
  induction w with
  | start => simp [arcs]
  | step _ a _ ih =>
    intro p hp
    rcases List.mem_cons.mp hp with rfl | hp
    · exact a
    · exact ih p hp

theorem length_arcs {α : Type} (a : α) : ∀ t : List α, (arcs (a :: t)).length = t.length
  | [] => rfl
  | b :: t => congrArg (· + 1) (length_arcs b t)

/-- A walk crosses into a set once more than out of it, if it ends inside and
began outside, and so on. -/
theorem crossings {H : Graph} {r : H.V} (from_r : ∀ v, H.start v → v = r) (S : H.V → Bool)
    {l : List H.V} (w : H.IsWalk l) : ∀ h t, l = h :: t →
    (arcs l).countP (fun p => S p.1 && !S p.2) + (if S r then 1 else 0)
      = (arcs l).countP (fun p => !S p.1 && S p.2) + (if S h then 1 else 0) := by
  induction w with
  | @start v s =>
    intro h t e
    have hv : h = r := (List.cons.inj e).1.symm.trans (from_r _ s)
    subst hv
    simp [arcs]
  | @step u v l _ _ ih =>
    intro h t e
    have hv : v = h := (List.cons.inj e).1
    subst hv
    have i := ih u l rfl
    simp only [arcs, List.countP_cons]
    cases hv : S v <;> cases hu : S u <;> simp [hv, hu] at i ⊢ <;> omega

variable {G : Graph}

theorem countP_le_of_subset {α : Type} [BEq α] [LawfulBEq α] {a b : List α} (P : α → Bool)
    (d : a.Nodup) (s : a ⊆ b) : a.countP P ≤ b.countP P := by
  rw [List.countP_eq_length_filter, List.countP_eq_length_filter]
  refine (List.Nodup.sublist List.filter_sublist d).length_le_of_subset fun x hx => ?_
  have := List.mem_filter.mp hx
  exact List.mem_filter.mpr ⟨s this.1, this.2⟩

/-- **No longer**: a trail from r to u leaves a path back from u to r among the
directed edges it did not use. So it has at most A - d steps. -/
theorem trail_short [BEq G.V] [LawfulBEq G.V] (D : Listed G) (symm : Symm G) {r u : G.V}
    {t : List G.V} {d : Nat}
    (walk : (G.at_ r).IsWalk (u :: t)) (trail : (arcs (u :: t)).Nodup)
    (far : ∀ l, (G.at_ u).IsPath (r :: l) → d ≤ l.length) :
    t.length + d ≤ D.edges.length := by
  classical
  -- the graph of unused directed edges, walked from u
  let H : Graph := ⟨G.V, fun x y => G.Next x y ∧ (y, x) ∉ arcs (u :: t), fun v => v = u⟩
  have used_edges : arcs (u :: t) ⊆ D.edges := fun p hp =>
    (D.edge_iff p).mpr (next_of_mem_arcs walk p hp)
  -- every vertex reached among them has a path
  have extend : ∀ v w, (∃ l, H.IsPath (v :: l)) → H.adj v w → ∃ l, H.IsPath (w :: l) := by
    intro v w ⟨l, p⟩ a
    by_cases m : w ∈ v :: l
    · have suffix : ∀ (m' : List H.V), H.IsPath m' → w ∈ m' → ∃ l, H.IsPath (w :: l) := by
        intro m' q
        induction q with
        | @start y s =>
          intro h
          have : w = y := List.mem_singleton.mp h
          subst this
          exact ⟨[], .start s⟩
        | @step x y l q a' new ih =>
          intro h
          by_cases e : w = y
          · subst e; exact ⟨_, .step q a' new⟩
          · exact ih ((List.mem_cons.mp h).resolve_left e)
      exact suffix _ p m
    · exact ⟨_, .step p a m⟩
  have reach : ∃ l, H.IsPath (r :: l) := by
    apply Classical.byContradiction
    intro no
    let S : G.V → Bool := fun v => decide (∃ l, H.IsPath (v :: l))
    have Sr : S r = false := decide_eq_false no
    have Su : S u = true := decide_eq_true ⟨[], .start (G := H) rfl⟩
    have c : (arcs (α := G.V) (u :: t)).countP (fun p => S p.1 && !S p.2) + (if S r then 1 else 0)
        = (arcs (α := G.V) (u :: t)).countP (fun p => !S p.1 && S p.2) + (if S u then 1 else 0) :=
      crossings (H := G.at_ r) (r := r) (fun _ s => s) S walk u t rfl
    simp only [Sr, Su] at c
    -- every directed edge out of S is used
    have out : D.edges.countP (fun p => !S p.1 && S p.2)
        ≤ (arcs (u :: t)).countP (fun p => !S p.1 && S p.2) := by
      rw [List.countP_eq_length_filter, List.countP_eq_length_filter]
      refine (List.Nodup.sublist List.filter_sublist D.edge_nodup).length_le_of_subset
        fun p hp => ?_
      have ⟨mem, cut⟩ := List.mem_filter.mp hp
      refine List.mem_filter.mpr ⟨?_, cut⟩
      apply Classical.byContradiction
      intro unused
      simp only [Bool.and_eq_true, Bool.not_eq_true'] at cut
      have inside : ∃ l, H.IsPath (p.2 :: l) := of_decide_eq_true cut.2
      have next : G.Next p.2 p.1 := (D.edge_iff p).mp mem
      have := extend p.2 p.1 inside ⟨next, unused⟩
      exact of_decide_eq_false cut.1 this
    have into : (arcs (u :: t)).countP (fun p => S p.1 && !S p.2)
        ≤ D.edges.countP (fun p => S p.1 && !S p.2) :=
      countP_le_of_subset _ trail used_edges
    -- as many directed edges go into S as out of it
    have swap : D.edges.countP (fun p => S p.1 && !S p.2)
        ≤ D.edges.countP (fun p => !S p.1 && S p.2) := by
      have flip : D.edges.countP (fun p => S p.1 && !S p.2)
          = (D.edges.map Prod.swap).countP (fun p => !S p.1 && S p.2) := by
        rw [List.countP_map]
        congr 1; funext p
        simp [Bool.and_comm]
      rw [flip]
      refine countP_le_of_subset _ ?_ ?_
      · exact pairwise_map_of_inj (f := Prod.swap) (fun a b h => by
          have := congrArg Prod.swap h; simpa using this) D.edge_nodup
      · intro p hp
        obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
        refine (D.edge_iff _).mpr ?_
        rcases (D.edge_iff q).mp hq with e | a
        · exact Or.inl e.symm
        · exact Or.inr (symm _ _ a)
    simp at c
    omega
  obtain ⟨l, p⟩ := reach
  -- that path has distinct unused edges, at least d of them
  have len : d ≤ l.length := by
    have key : ∀ m, H.IsPath m → (G.at_ u).IsPath m := by
      intro m q
      induction q with
      | start s => exact .start (G := G.at_ u) s
      | @step x y l _ a new ih =>
        rcases a.1 with e | a'
        · exact absurd (e ▸ List.mem_cons_self) new
        · exact .step (G := G.at_ u) ih a' new
    exact far l (key _ p)
  have disjoint : (arcs (u :: t) ++ arcs (r :: l)).Nodup := by
    refine List.nodup_append.mpr ⟨trail, arcTrails.paths H _ p, fun a ha b hb e => ?_⟩
    subst e
    exact (adj_of_mem_arcs p a hb).2 ha
  have inside : arcs (u :: t) ++ arcs (r :: l) ⊆ D.edges := by
    intro a ha
    rcases List.mem_append.mp ha with ha | ha
    · exact used_edges ha
    · exact (D.edge_iff a).mpr (adj_of_mem_arcs p a ha).1
  have := disjoint.length_le_of_subset inside
  rw [List.length_append, length_arcs, length_arcs] at this
  omega

/-! ## Every length in between -/

theorem arcs_add_loop {α : Type} (v : α) (pre post : List α) :
    (arcs (pre ++ v :: v :: post)).Perm ((v, v) :: arcs (pre ++ v :: post)) := by
  have e : arcs (pre ++ v :: v :: post)
      = arcs (pre ++ [v]) ++ (v, v) :: arcs (v :: post) := by
    rw [arcs_split v (v :: post) pre]; rfl
  rw [e, arcs_split v post pre]
  exact List.perm_middle

theorem arcs_add_edge {α : Type} (v w : α) (pre post : List α) :
    (arcs (pre ++ v :: w :: v :: post)).Perm ((v, w) :: (w, v) :: arcs (pre ++ v :: post)) := by
  have e : arcs (pre ++ v :: w :: v :: post)
      = arcs (pre ++ [v]) ++ (v, w) :: (w, v) :: arcs (v :: post) := by
    rw [arcs_split v (w :: v :: post) pre]; rfl
  rw [e, arcs_split v post pre]
  exact List.perm_middle.trans (List.Perm.cons _ List.perm_middle)

theorem exists_split {α : Type} {v u : α} {t : List α} (m : v ∈ u :: t) :
    ∃ pre post, u :: t = pre ++ v :: post := List.append_of_mem m

/-- Where a walk can end is kept by a splice. -/
theorem head_splice {α : Type} {u v : α} {t pre post : List α} (e : u :: t = pre ++ v :: post)
    (ins : List α) : ∃ t', pre ++ v :: (ins ++ post) = u :: t' := by
  cases pre with
  | nil =>
    have : u = v := (List.cons.inj e).1
    exact ⟨ins ++ post, by rw [this]; rfl⟩
  | cons a pre =>
    have : u = a := (List.cons.inj e).1
    exact ⟨pre ++ v :: (ins ++ post), by rw [this]; rfl⟩

/-- A trail from r to u that holds the arcs `P` of a path, and otherwise only
edges walked both ways: no stays yet. -/
structure Padded (G : Graph) (r u : G.V) (P : List (G.V × G.V)) (t : List G.V) : Prop where
  walk : (G.at_ r).IsWalk (u :: t)
  trail : (arcs (u :: t)).Nodup
  holds : P ⊆ arcs (u :: t)
  both : ∀ a ∈ arcs (u :: t), a ∉ P → a.swap ∈ arcs (u :: t) ∧ a.swap ∉ P
  moves : ∀ a ∈ arcs (u :: t), a.1 ≠ a.2
  seen : ∀ x, x = r ∨ (∃ a ∈ P, a.1 = x ∨ a.2 = x) → x ∈ u :: t

/-- Loops at distinct visited vertices lengthen a trail by one each. -/
theorem add_loops {r u : G.V} :
    ∀ (ws : List G.V), ws.Nodup → ∀ t : List G.V, (G.at_ r).IsWalk (u :: t) → (arcs (u :: t)).Nodup →
      (∀ w ∈ ws, w ∈ u :: t) → (∀ w ∈ ws, (w, w) ∉ arcs (u :: t)) →
      ∃ t' : List G.V, (G.at_ r).IsWalk (u :: t') ∧ (arcs (u :: t')).Nodup ∧ t'.length = t.length + ws.length
  | [], _, t, walk, trail, _, _ => ⟨t, walk, trail, rfl⟩
  | w :: ws, nd, t, walk, trail, seen, free => by
    have nd' := List.nodup_cons.mp nd
    obtain ⟨pre, post, e⟩ := exists_split (seen w List.mem_cons_self)
    obtain ⟨t', e'⟩ := head_splice e [w]
    have e' : pre ++ w :: w :: post = u :: t' := e'
    have grown : (G.at_ r).IsWalk (pre ++ w :: w :: post) ∧ (arcs (pre ++ w :: w :: post)).Nodup :=
      trail_add_loop (G := G.at_ r) (v := w) (pre := pre) (post := post)
        (e ▸ walk) (e ▸ trail) (e ▸ free w List.mem_cons_self)
    have perm := arcs_add_loop w pre post
    rw [e', ← e] at perm
    rw [e'] at grown
    have len : t'.length = t.length + 1 := by
      have := perm.length_eq
      rw [List.length_cons, length_arcs, length_arcs] at this
      exact this
    have keep : ∀ x ∈ u :: t, x ∈ u :: t' := by
      intro x hx
      rw [e] at hx
      rw [← e']
      rcases List.mem_append.mp hx with h | h
      · exact List.mem_append_left _ h
      · exact List.mem_append_right _ (List.mem_cons_of_mem _ h)
    obtain ⟨t'', w'', tr'', len''⟩ := add_loops ws nd'.2 t' grown.1 grown.2
      (fun x hx => keep x (seen x (List.mem_cons_of_mem _ hx)))
      (fun x hx m => by
        rcases List.mem_cons.mp (perm.mem_iff.mp m) with h | h
        · exact nd'.1 ((Prod.mk.inj h).1 ▸ hx)
        · exact free x (List.mem_cons_of_mem _ hx) h)
    exact ⟨t'', w'', tr'', by rw [len'', len, List.length_cons]; omega⟩

/-- One more edge, there and back, unless every edge is already used. -/
theorem Padded.grow (symm : Symm G)
    (conn : ∀ x y : G.V, Walk G x y) {r u : G.V} {P t} (p : Padded G r u P t) :
    (∃ t' : List G.V, Padded G r u P t' ∧ t'.length = t.length + 2) ∨
      (∀ x, x ∈ u :: t) ∧ ∀ x y, G.adj x y → x ≠ y → (y, x) ∈ arcs (u :: t) ∨ (x, y) ∈ arcs (u :: t) := by
  by_cases free : ∃ v w, v ∈ u :: t ∧ G.adj v w ∧ v ≠ w ∧ (w, v) ∉ arcs (u :: t)
      ∧ (v, w) ∉ arcs (u :: t)
  · left
    obtain ⟨v, w, mv, a, ne, out, home⟩ := free
    obtain ⟨pre, post, e⟩ := exists_split mv
    obtain ⟨t', e'⟩ := head_splice e [w, v]
    have e' : pre ++ v :: w :: v :: post = u :: t' := e'
    have grown : (G.at_ r).IsWalk (pre ++ v :: w :: v :: post)
        ∧ (arcs (pre ++ v :: w :: v :: post)).Nodup :=
      trail_add_edge (G := G.at_ r) (v := v) (w := w) (pre := pre) (post := post)
        a (symm _ _ a) ne (e ▸ p.walk) (e ▸ p.trail) (e ▸ out) (e ▸ home)
    have perm := arcs_add_edge v w pre post
    rw [e', ← e] at perm
    rw [e'] at grown
    have old : ∀ a ∈ arcs (u :: t), a ∈ arcs (u :: t') := fun a h =>
      perm.mem_iff.mpr (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ h))
    have notP : ∀ a, a ∉ arcs (u :: t) → a ∉ P := fun a h m => h (p.holds m)
    refine ⟨t', ⟨grown.1, grown.2, fun a h => old a (p.holds h), ?_, ?_, ?_⟩, ?_⟩
    · intro b hb hP
      rcases List.mem_cons.mp (perm.mem_iff.mp hb) with h | h
      · subst h
        exact ⟨perm.mem_iff.mpr (List.mem_cons_of_mem _ List.mem_cons_self), notP _ out⟩
      rcases List.mem_cons.mp h with h | h
      · subst h
        exact ⟨perm.mem_iff.mpr List.mem_cons_self, notP _ home⟩
      · exact ⟨old _ (p.both b h hP).1, (p.both b h hP).2⟩
    · intro b hb
      rcases List.mem_cons.mp (perm.mem_iff.mp hb) with h | h
      · subst h; exact ne
      rcases List.mem_cons.mp h with h | h
      · subst h; exact Ne.symm ne
      · exact p.moves b h
    · intro x hx
      have := p.seen x hx
      rw [e] at this
      rw [← e']
      rcases List.mem_append.mp this with h | h
      · exact List.mem_append_left _ h
      · exact List.mem_append_right _ (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ h))
    · have := perm.length_eq
      rw [List.length_cons, List.length_cons, length_arcs, length_arcs] at this
      exact this
  · right
    have no : ∀ v w, v ∈ u :: t → G.adj v w → v ≠ w →
        (w, v) ∈ arcs (u :: t) ∨ (v, w) ∈ arcs (u :: t) := by
      intro v w mv a ne
      apply Classical.byContradiction
      intro h
      exact free ⟨v, w, mv, a, ne, fun x => h (Or.inl x), fun x => h (Or.inr x)⟩
    have all : ∀ x, x ∈ u :: t := by
      have start : r ∈ u :: t := p.seen r (Or.inl rfl)
      intro x
      have w := conn r x
      induction w with
      | nil => exact start
      | @cons v w _ a ih =>
        by_cases e : v = w
        · exact e ▸ ih
        rcases no v w ih a e with h | h
        · exact (mem_of_mem_arcs h).1
        · exact (mem_of_mem_arcs h).2
    exact ⟨all, fun x y a ne => no x y (all x) a ne⟩

/-- **Every length**: from a path of d edges from r to u, a trail from r to u of
every length L with d ≤ L and L + d ≤ A. -/
theorem trail_every [BEq G.V] [LawfulBEq G.V] (D : Listed G) (symm : Symm G)
    (conn : ∀ x y : G.V, Walk G x y) {r u : G.V} {path : List G.V}
    (short : (G.at_ r).IsPath (u :: path)) {L : Nat} (low : path.length ≤ L)
    (high : L + path.length ≤ D.edges.length) :
    ∃ t : List G.V, (G.at_ r).IsWalk (u :: t) ∧ (arcs (u :: t)).Nodup ∧ t.length = L := by
  -- the path itself
  have nd : (u :: path).Nodup := short.nodup
  have ends : r ∈ u :: path := by
    have : ∀ m, (G.at_ r).IsPath m → r ∈ m := by
      intro m q
      induction q with
      | @start v s => exact (show v = r from s) ▸ List.mem_cons_self
      | step _ _ _ ih => exact List.mem_cons_of_mem _ ih
    exact this _ short
  have oneway : ∀ (m : List G.V), m.Nodup → ∀ a ∈ arcs m, a.swap ∉ arcs m ∧ a.1 ≠ a.2 := by
    intro m
    induction m with
    | nil => intro _ a h; simp [arcs] at h
    | cons x m ih =>
      cases m with
      | nil => intro _ a h; simp [arcs] at h
      | cons y m =>
        intro n a h
        have n' := List.nodup_cons.mp n
        have out : ∀ b ∈ arcs (y :: m), b.1 ≠ x ∧ b.2 ≠ x := fun b hb =>
          ⟨fun e => n'.1 (e ▸ (mem_of_mem_arcs hb).1), fun e => n'.1 (e ▸ (mem_of_mem_arcs hb).2)⟩
        have xy : x ≠ y := fun e => n'.1 (e ▸ List.mem_cons_self)
        rcases List.mem_cons.mp h with rfl | h
        · refine ⟨fun c => ?_, xy⟩
          rcases List.mem_cons.mp c with c | c
          · exact xy (Prod.mk.inj c).2
          · exact (out _ c).2 rfl
        · refine ⟨fun c => ?_, (ih n'.2 a h).2⟩
          rcases List.mem_cons.mp c with c | c
          · exact (out a h).2 (Prod.mk.inj c).1
          · exact (ih n'.2 a h).1 c
  have base : Padded G r u (arcs (u :: path)) path :=
    ⟨short.isWalk, arcTrails.paths (G.at_ r) _ short, fun _ h => h,
      fun _ h n => absurd h n, fun a h => (oneway _ nd a h).2,
      fun x h => by
        rcases h with rfl | ⟨a, ha, h⟩
        · exact ends
        · rcases h with rfl | rfl
          · exact (mem_of_mem_arcs ha).1
          · exact (mem_of_mem_arcs ha).2⟩
  -- the directed edges are the stays and the rest
  have loops : (D.edges.filter fun a => a.1 == a.2).length = D.vertices.length := by
    have perm : (D.edges.filter fun a => a.1 == a.2).Perm (D.vertices.map fun v => (v, v)) := by
      refine (List.perm_ext_iff_of_nodup (List.Nodup.sublist List.filter_sublist D.edge_nodup)
        (pairwise_map_of_inj (f := fun v => (v, v)) (fun _ _ h => (Prod.mk.inj h).1)
          D.vertex_nodup)).mpr fun a => ?_
      constructor
      · intro h
        have h' := List.mem_filter.mp h
        have e : a.1 = a.2 := eq_of_beq h'.2
        exact List.mem_map.mpr ⟨a.1, D.vertex_all _, Prod.ext rfl e⟩
      · intro h
        obtain ⟨v, _, rfl⟩ := List.mem_map.mp h
        exact List.mem_filter.mpr ⟨(D.edge_iff _).mpr (Or.inl rfl), by simp⟩
    simpa using perm.length_eq
  have halves : ∀ (P : G.V × G.V → Bool) (l : List (G.V × G.V)),
      l.length = (l.filter P).length + (l.filter fun a => !P a).length := by
    intro P l
    induction l with
    | nil => rfl
    | cons x l ih =>
      simp only [List.filter_cons]
      cases P x <;> simp [ih] <;> omega
  have split : D.edges.length
      = D.vertices.length + (D.edges.filter fun a => !(a.1 == a.2)).length := by
    have := halves (fun a => a.1 == a.2) D.edges
    rw [loops] at this
    exact this
  have go : ∀ (k : Nat) (t : List G.V), D.edges.length - t.length = k → Padded G r u (arcs (u :: path)) t →
      t.length ≤ L → ∃ t' : List G.V, (G.at_ r).IsWalk (u :: t') ∧ (arcs (u :: t')).Nodup ∧ t'.length = L := by
    intro k
    induction k using Nat.strongRecOn with
    | ind k ih =>
      intro t hk p le
      have noloop : ∀ w, (w, w) ∉ arcs (u :: t) := fun w h => p.moves _ h rfl
      by_cases now : t.length = L
      · exact ⟨t, p.walk, p.trail, now⟩
      by_cases one : L = t.length + 1
      · obtain ⟨t', w', tr', len⟩ := add_loops [u] (by simp) t p.walk p.trail
          (fun w hw => by rw [List.mem_singleton.mp hw]; exact List.mem_cons_self)
          (fun w _ => noloop w)
        exact ⟨t', w', tr', by rw [len, one]; rfl⟩
      rcases p.grow symm conn with ⟨t', p', len⟩ | ⟨all, used⟩
      · have bound : t'.length ≤ D.edges.length := by
          have : arcs (u :: t') ⊆ D.edges := fun a ha =>
            (D.edge_iff a).mpr (next_of_mem_arcs p'.walk a ha)
          have := p'.trail.length_le_of_subset this
          rwa [length_arcs] at this
        exact ih (D.edges.length - t'.length) (by omega) t' rfl p' (by omega)
      · -- every edge is used: only stays are left
        have full : (D.edges.filter fun a => !(a.1 == a.2)).length
            ≤ t.length + path.length := by
          have inside : (D.edges.filter fun a => !(a.1 == a.2))
              ⊆ arcs (u :: t) ++ (arcs (u :: path)).map Prod.swap := by
            intro a ha
            have ha' := List.mem_filter.mp ha
            have ne : a.1 ≠ a.2 := fun e => by simp [e] at ha'
            rcases (D.edge_iff a).mp ha'.1 with e | adj
            · exact absurd e ne
            rcases used a.2 a.1 adj (Ne.symm ne) with h | h
            · exact List.mem_append_left _ h
            · by_cases inP : a.swap ∈ arcs (u :: path)
              · exact List.mem_append_right _ (List.mem_map.mpr ⟨a.swap, inP, by simp⟩)
              · have := (p.both _ h inP).1
                exact List.mem_append_left _ (by simpa using this)
          have := (List.Nodup.sublist List.filter_sublist D.edge_nodup).length_le_of_subset inside
          rwa [List.length_append, List.length_map, length_arcs, length_arcs] at this
        have few : L - t.length ≤ D.vertices.length := by omega
        obtain ⟨t', w', tr', len⟩ := add_loops (D.vertices.take (L - t.length))
          (List.Nodup.sublist (List.take_sublist _ _) D.vertex_nodup) t p.walk p.trail
          (fun w _ => all w) (fun w _ => noloop w)
        refine ⟨t', w', tr', ?_⟩
        rw [len, List.length_take]
        omega
  exact go _ path rfl base low

/-- **The theorem.** Under the repeated directed edge rule, a walk from r that may go
on ends at u after L steps exactly when d ≤ L ≤ A - d. -/
theorem arcLengths_iff [BEq G.V] [LawfulBEq G.V] (D : Listed G) (symm : Symm G)
    (conn : ∀ x y : G.V, Walk G x y) {r u : G.V} {path : List G.V}
    (short : (G.at_ r).IsPath (u :: path))
    (far : ∀ l, (G.at_ u).IsPath (r :: l) → path.length ≤ l.length) (L : Nat) :
    arcTrails.lengths (G.at_ r) u L ↔ path.length ≤ L ∧ L + path.length ≤ D.edges.length := by
  constructor
  · intro ⟨t, walk, trail, len⟩
    have upper := trail_short D symm walk trail far
    have lower : path.length ≤ t.length := by
      -- a walk holds a path no longer than itself, and paths run both ways
      have back : ∀ m, (G.at_ r).IsWalk m → ∀ x y, m = x :: y →
          ∃ l, (G.at_ x).IsPath (r :: l) ∧ l.length ≤ y.length := by
        intro m w
        induction w with
        | @start v s =>
          intro x y e
          have hx : v = x := (List.cons.inj e).1
          have hv : v = r := s
          refine ⟨[], ?_, Nat.zero_le _⟩
          rw [← hx, hv]
          exact .start (G := G.at_ r) rfl
        | @step a b m _ n ih =>
          intro x y e
          have hb : b = x := (List.cons.inj e).1
          have hy : a :: m = y := (List.cons.inj e).2
          subst hb hy
          obtain ⟨l, q, le⟩ := ih a m rfl
          rcases n with e' | adj
          · exact ⟨l, e' ▸ q, Nat.le_succ_of_le le⟩
          -- prepend the new end b to the path that starts at a
          have ext : ∀ z, (G.at_ a).IsPath z → ∀ h s, z = h :: s →
              ∃ l', (G.at_ b).IsPath (h :: l') ∧ l'.length ≤ s.length + 1 := by
            intro z q
            induction q with
            | @start v s' =>
              intro h s e
              have hh : v = h := (List.cons.inj e).1
              have va : v = a := s'
              subst hh
              by_cases same : v = b
              · exact ⟨[], .start (G := G.at_ b) same, Nat.zero_le _⟩
              · refine ⟨[b], .step (G := G.at_ b) (.start rfl) ?_ (fun m => same (List.mem_singleton.mp m)), Nat.le_add_left _ _⟩
                exact va ▸ symm _ _ adj
            | @step c d s' _ a' new ih' =>
              intro h s e
              have hd : d = h := (List.cons.inj e).1
              have hs : c :: s' = s := (List.cons.inj e).2
              subst hd hs
              by_cases same : d = b
              · exact ⟨[], .start (G := G.at_ b) same, Nat.zero_le _⟩
              obtain ⟨l', q', le'⟩ := ih' c s' rfl
              by_cases mem : d ∈ c :: l'
              · have suffix : ∀ z, (G.at_ b).IsPath z → d ∈ z →
                    ∃ k, (G.at_ b).IsPath (d :: k) ∧ k.length + 1 ≤ z.length := by
                  intro z q
                  induction q with
                  | @start v s'' =>
                    intro h
                    have hv : d = v := List.mem_singleton.mp h
                    exact ⟨[], hv ▸ .start s'', by simp⟩
                  | @step x y k q a'' new'' ih'' =>
                    intro h
                    by_cases e : d = y
                    · exact ⟨x :: k, e ▸ .step q a'' new'', by simp⟩
                    · obtain ⟨k', qk, lk⟩ := ih'' ((List.mem_cons.mp h).resolve_left e)
                      exact ⟨k', qk, Nat.le_succ_of_le lk⟩
                obtain ⟨k, qk, lk⟩ := suffix _ q' mem
                have shorter : k.length ≤ l'.length := Nat.le_of_succ_le_succ lk
                exact ⟨k, qk, Nat.le_trans shorter (Nat.le_trans le' (Nat.le_succ _))⟩
              · exact ⟨c :: l', .step (G := G.at_ b) q' a' mem, Nat.succ_le_succ le'⟩
          obtain ⟨l', q', le'⟩ := ext _ q r l rfl
          exact ⟨l', q', Nat.le_trans le' (Nat.succ_le_succ le)⟩
      obtain ⟨l, q, le⟩ := back _ walk u t rfl
      exact Nat.le_trans (far l q) le
    exact len ▸ ⟨lower, upper⟩
  · intro ⟨low, high⟩
    obtain ⟨t, walk, trail, len⟩ := trail_every D symm conn short low high
    exact ⟨t, walk, trail, len⟩

end Graph
end Unfolding

namespace Unfolding.Graph
#print axioms arcLengths_iff
end Unfolding.Graph
