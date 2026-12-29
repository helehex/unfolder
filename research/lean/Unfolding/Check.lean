import Unfolding.Total

/-!
**A checker for the lasso rule** (`docs/rule/total-unfolding.md`): given a list of labels, is it
a walk of the total unfolding? A walk through the unfolding lattice with no stopping rule may
repeat for ever; this says whether the lasso rule allows it.

`check` runs on the labels alone and builds no graph. `check_iff` proves it answers yes exactly
when some walk takes that list of labels.

The graph a walk runs along is named by the labels of its roots, the newest first. Its edges are
not stored: `oracle` computes them from the definition of U, which asks for a path of an exact
length in the graph before, found by search.
-/

namespace Unfolding
namespace Total
namespace Check
open Graph

/-! ## The checker -/

/-- A path of `n` more steps from a node at time `a` to one at time `b` needs `b` within `n`
ticks of `a`, with the same parity: each edge is one tick. -/
def near (a b n : Nat) : Bool := a ≤ b + n && b ≤ a + n && (a + b + n) % 2 == 0

/-- A graph, by labels: the neighbours of a node, and a test for one edge. The two agree
(`nbrs_iff_adj`); the test is far cheaper than the list. -/
structure Oracle where
  nbrs : List Nat → List (List Nat)
  adj : List Nat → List Nat → Bool

/-- Can the path `vis`, whose end is `u`, go on for `n` steps along new nodes to end at
`target`? The last step is a test of one edge. -/
def search (E : Oracle) (target : List Nat) : Nat → List Nat → List (List Nat) → Bool
  | 0, u, _ => u == target
  | n + 1, u, vis => near (time u) (time target) (n + 1) &&
      if n = 0 then !vis.contains target && E.adj u target
      else (E.nbrs u).any fun w => !vis.contains w && search E target n w (w :: vis)

/-- Does a path of exactly `d` steps run from `r` to `v`? -/
def reaches (E : Oracle) (r v : List Nat) (d : Nat) : Bool := search E v d r [r]

/-- U(G, r) from G, by labels. The node labelled `v ++ [s]` has depth `d = s − time r − 1`.
It is joined to `w ++ [s + 1]` if a path of length `d` reaches `v`, and to `w ++ [s − 1]` if
a path of length `d − 1` reaches `w`, where `w` is `v` or a neighbour of `v` in G. -/
def Oracle.unfold (E : Oracle) (r : List Nat) : Oracle where
  nbrs a :=
    let v := a.dropLast
    let s := time a
    if s < time r + 1 then [] else
    let d := s - (time r + 1)
    let closed := v :: E.nbrs v
    (if reaches E r v d then closed.map (· ++ [s + 1]) else []) ++
    (if d = 0 then [] else (closed.filter (reaches E r · (d - 1))).map (· ++ [s - 1]))
  adj a b :=
    let v := a.dropLast
    let s := time a
    let w := b.dropLast
    let d := s - (time r + 1)
    !b.isEmpty && decide (time r + 1 ≤ s) && (w == v || E.adj v w) &&
      ((time b == s + 1 && reaches E r v d) ||
        (d != 0 && time b == s - 1 && reaches E r w (d - 1)))

/-- The graph built by `roots`, the newest first. -/
def oracle : List (List Nat) → Oracle
  | [] => ⟨fun _ => [], fun _ _ => false⟩
  | r :: roots => (oracle roots).unfold r

/-- What the checker remembers: the roots of the graph walked, the node `x` it was walked from,
the label `here`, and the nodes of G on the path before the one under `here`. -/
inductive Memory
  | start
  | on (roots : List (List Nat)) (x here : List Nat) (past : List (List Nat))

/-- Take the label `l` next, if the rule allows it: the jump, or a step one row down, on a
path of G so far (the node left is new) and to a neighbour of it or the same node. -/
def move : Memory → List Nat → Option Memory
  | .start, l => if l = [1] then some (.on [] [] l []) else none
  | .on roots x here past, l =>
    let u := here.dropLast
    let w := l.dropLast
    if l = here ++ [time here + 1] then some (.on (x :: roots) here l [])
    else if l.length = here.length ∧ time l = time here + 1 ∧ u ∉ past ∧
        (w = u ∨ (oracle roots).adj u w = true) then some (.on roots x l (u :: past))
    else none

/-- **Is `w` a walk?** It lists the labels from `[]` on, one for each tick. -/
def check : List (List Nat) → Bool
  | [] :: ls => (ls.foldlM move .start).isSome
  | _ => false

/-! ## The neighbours are those of the graph -/

/-- The test and the list of an oracle agree. -/
def Oracle.Sound (E : Oracle) : Prop := ∀ a b, E.adj a b = true ↔ b ∈ E.nbrs a

theorem eq_snoc {b w : List Nat} {t : Nat} :
    b = w ++ [t] ↔ b ≠ [] ∧ b.dropLast = w ∧ time b = t := by
  constructor
  · rintro rfl
    exact ⟨by simp, List.dropLast_concat, time_snoc _ _⟩
  · rintro ⟨ne, rfl, rfl⟩
    have last : time b = b.getLast ne := by simp [time, List.getLast?_eq_some_getLast ne]
    rw [last, List.dropLast_concat_getLast]

theorem nbrs_iff_adj : ∀ roots, (oracle roots).Sound
  | [] => fun _ _ => by simp [oracle]
  | r :: roots => fun a b => by
    have ih := nbrs_iff_adj roots
    have closed : ∀ w, w ∈ a.dropLast :: (oracle roots).nbrs a.dropLast ↔
        (w = a.dropLast ∨ (oracle roots).adj a.dropLast w = true) := fun w => by
      rw [List.mem_cons, ih]
    show _ = true ↔ _
    simp only [oracle, Oracle.unfold]
    by_cases c : time a < time r + 1
    · have : ¬ time r + 1 ≤ time a := by omega
      simp [c, this]
    · have c' : time r + 1 ≤ time a := by omega
      rw [if_neg c, List.mem_append]
      have up : b ∈ (if reaches (oracle roots) r a.dropLast (time a - (time r + 1)) = true then
            (a.dropLast :: (oracle roots).nbrs a.dropLast).map (· ++ [time a + 1]) else []) ↔
          b ≠ [] ∧ (b.dropLast = a.dropLast ∨ (oracle roots).adj a.dropLast b.dropLast = true) ∧
            time b = time a + 1 ∧
            reaches (oracle roots) r a.dropLast (time a - (time r + 1)) = true := by
        split
        next found =>
          rw [List.mem_map]
          constructor
          · rintro ⟨w, hw, e⟩
            obtain ⟨ne, rfl, t⟩ := eq_snoc.mp e.symm
            exact ⟨ne, (closed _).mp hw, t, found⟩
          · rintro ⟨ne, hw, t, _⟩
            exact ⟨_, (closed _).mpr hw, (eq_snoc.mpr ⟨ne, rfl, t⟩).symm⟩
        next found => simp [found]
      have down : b ∈ (if time a - (time r + 1) = 0 then [] else
            ((a.dropLast :: (oracle roots).nbrs a.dropLast).filter
              (reaches (oracle roots) r · (time a - (time r + 1) - 1))).map
              (· ++ [time a - 1])) ↔
          b ≠ [] ∧ (b.dropLast = a.dropLast ∨ (oracle roots).adj a.dropLast b.dropLast = true) ∧
            time a - (time r + 1) ≠ 0 ∧ time b = time a - 1 ∧
            reaches (oracle roots) r b.dropLast (time a - (time r + 1) - 1) = true := by
        split
        next zero => simp [zero]
        next deep =>
          rw [List.mem_map]
          constructor
          · rintro ⟨w, hw, e⟩
            obtain ⟨hw, found⟩ := List.mem_filter.mp hw
            obtain ⟨ne, rfl, t⟩ := eq_snoc.mp e.symm
            exact ⟨ne, (closed _).mp hw, deep, t, found⟩
          · rintro ⟨ne, hw, _, t, found⟩
            exact ⟨_, List.mem_filter.mpr ⟨(closed _).mpr hw, found⟩,
              (eq_snoc.mpr ⟨ne, rfl, t⟩).symm⟩
      rw [up, down]
      simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff,
        decide_eq_true_eq, beq_iff_eq, bne_iff_ne]
      constructor
      · rintro ⟨⟨⟨ne, _⟩, hw⟩, ⟨t, f⟩ | ⟨⟨deep, t⟩, f⟩⟩
        · exact Or.inl ⟨ne, hw, t, f⟩
        · exact Or.inr ⟨ne, hw, deep, t, f⟩
      · rintro (⟨ne, hw, t, f⟩ | ⟨ne, hw, deep, t, f⟩)
        · exact ⟨⟨⟨ne, c'⟩, hw⟩, Or.inl ⟨t, f⟩⟩
        · exact ⟨⟨⟨ne, c'⟩, hw⟩, Or.inr ⟨⟨deep, t⟩, f⟩⟩

/-- The last step of the search may be a test of one edge. -/
theorem search_succ {E : Oracle} (hE : E.Sound) (target : List Nat) (n : Nat) (u : List Nat)
    (vis : List (List Nat)) :
    search E target (n + 1) u vis = (near (time u) (time target) (n + 1) &&
      (E.nbrs u).any fun w => !vis.contains w && search E target n w (w :: vis)) := by
  rw [search]
  split
  next zero =>
    subst zero
    congr 1
    rw [Bool.eq_iff_iff]
    simp only [search, Bool.and_eq_true, List.any_eq_true, beq_iff_eq]
    constructor
    · rintro ⟨new, a⟩
      exact ⟨target, (hE _ _).mp a, new, rfl⟩
    · rintro ⟨w, a, new, rfl⟩
      exact ⟨new, (hE _ _).mpr a⟩
  next => rfl


/-- `roots` are the labels of the roots that built `S`, newest first. -/
inductive Built : List (List Nat) → Stage → Prop
  | point : Built [] .point
  | grow {roots S} (h : Built roots S) (r : S.G.V) : Built (S.label r :: roots) (S.grow r)

theorem Built.hist {roots S} (h : Built roots S) : Hist roots.length S := by
  induction h with
  | point => exact .point
  | grow _ r ih => exact .grow ih r

theorem exists_built {k S} (h : Hist k S) : ∃ roots, Built roots S := by
  induction h with
  | point => exact ⟨[], .point⟩
  | grow _ r ih =>
    obtain ⟨roots, b⟩ := ih
    exact ⟨_, .grow b r⟩

theorem near_step {a b c n : Nat} (t : Tick a b) (h : near b c n = true) :
    near a c (n + 1) = true := by
  simp only [near, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h ⊢
  unfold Tick at t
  omega

/-- `N` lists exactly the neighbours, by label, in the graph of `S`. -/
def Lists (E : Oracle) (S : Stage) : Prop :=
  ∀ a w, w ∈ E.nbrs (S.label a) ↔ ∃ b, S.G.adj a b ∧ S.label b = w

theorem grow_length {k S} (h : Hist k S) (x : S.G.V) (y : (S.G.grow x).V) :
    ((S.grow x).label y).length = k + 1 := (Hist.grow h x).length y

/-- **The search finds a path exactly when there is one.** -/
theorem search_iff {k S E} (h : Hist k S) (hE : E.Sound) (hN : Lists E S) (r : S.G.V)
    (v : (S.G.at_ r).V) (n : Nat) :
    ∀ u l, (S.G.at_ r).IsPath (u :: l) →
      (search E (S.label v) n (S.label u) ((u :: l).map S.label) = true ↔
        ∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = l.length + n ∧ u :: l <:+ v :: m) ∧
      ((∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = l.length + n ∧ u :: l <:+ v :: m) →
        near (time (S.label u)) (time (S.label v)) n = true) := by
  have same : ∀ u l, (S.G.at_ r).IsPath (u :: l) →
      ((∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = l.length ∧ u :: l <:+ v :: m) ↔ u = v) := by
    intro u l p
    constructor
    · rintro ⟨m, _, len, suf⟩
      have e := suf.eq_of_length (by simp [len])
      exact (List.cons.inj e).1
    · rintro rfl
      exact ⟨l, p, rfl, List.suffix_refl _⟩
  induction n with
  | zero =>
    intro u l p
    have eq : (S.label u == S.label v) = true ↔ u = v := by
      rw [beq_iff_eq]
      exact ⟨h.injective _ _, congrArg _⟩
    refine ⟨?_, fun e => ?_⟩
    · exact eq.trans (same u l p).symm
    · obtain rfl := (same u l p).mp e
      simp [near]
      omega
  | succ n ih =>
    intro u l p
    -- the path goes on through a new neighbour `b` of `u`
    have split : (∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = l.length + (n + 1) ∧
          u :: l <:+ v :: m) ↔
        ∃ b, S.G.adj u b ∧ b ∉ u :: l ∧
          ∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = (u :: l).length + n ∧
            b :: u :: l <:+ v :: m := by
      constructor
      · rintro ⟨m, q, len, ⟨pre, e⟩⟩
        have pre_len : pre.length = n + 1 := by
          have := congrArg List.length e
          simp only [List.length_append, List.length_cons] at this
          omega
        have ne : pre ≠ [] := by
          intro c
          rw [c] at pre_len
          simp at pre_len
        have suf : pre.getLast ne :: u :: l <:+ v :: m := by
          refine ⟨pre.dropLast, ?_⟩
          rw [← e]
          conv => rhs; rw [← List.dropLast_concat_getLast ne]
          simp
        have step := IsPath.suffix (G := S.G.at_ r) _ q suf
        cases step with
        | step _ adj new =>
          exact ⟨_, adj, new, m, q, by simp only [List.length_cons]; omega, suf⟩
      · rintro ⟨b, _, _, m, q, len, suf⟩
        refine ⟨m, q, by simp only [List.length_cons] at len; omega, ?_⟩
        exact (List.suffix_cons b (u :: l)).trans suf
    -- so `v` is near enough
    have close : (∃ m, (S.G.at_ r).IsPath (v :: m) ∧ m.length = l.length + (n + 1) ∧
          u :: l <:+ v :: m) →
        near (time (S.label u)) (time (S.label v)) (n + 1) = true := by
      intro e
      obtain ⟨b, adj, new, rest⟩ := split.mp e
      exact near_step (h.tick adj) ((ih b (u :: l) (.step (G := S.G.at_ r) p adj new)).2 rest)
    refine ⟨?_, close⟩
    have mem : ∀ b : S.G.V,
        ((u :: l).map S.label).contains (S.label b) = true ↔ b ∈ u :: l := by
      intro b
      rw [List.contains_iff_mem]
      refine ⟨fun hm => ?_, fun hb => List.mem_map_of_mem hb⟩
      obtain ⟨c, hc, e⟩ := List.mem_map.mp hm
      exact h.injective _ _ e ▸ hc
    simp only [search_succ hE, Bool.and_eq_true, List.any_eq_true, Bool.not_eq_true']
    constructor
    · rintro ⟨_, w, hw, new, found⟩
      obtain ⟨b, adj, rfl⟩ := (hN u w).mp hw
      have new' : b ∉ u :: l := fun c => by
        rw [(mem b).mpr c] at new
        cases new
      refine split.mpr ⟨b, adj, new', ?_⟩
      exact (ih b (u :: l) (.step (G := S.G.at_ r) p adj new')).1.mp found
    · intro e
      refine ⟨close e, ?_⟩
      obtain ⟨b, adj, new, rest⟩ := split.mp e
      refine ⟨S.label b, (hN u _).mpr ⟨b, adj, rfl⟩, ?_, ?_⟩
      · exact Bool.eq_false_iff.mpr fun c => new ((mem b).mp c)
      · exact (ih b (u :: l) (.step (G := S.G.at_ r) p adj new)).1.mpr rest

theorem reaches_iff {k S E} (h : Hist k S) (hE : E.Sound) (hN : Lists E S) (r v : S.G.V)
    (d : Nat) : reaches E (S.label r) (S.label v) d = true ↔ (S.G.at_ r).HasPath v d := by
  have p : (S.G.at_ r).IsPath [r] := .start rfl
  refine (search_iff h hE hN r v d r [] p).1.trans ?_
  simp only [List.length_nil, Nat.zero_add]
  constructor
  · rintro ⟨m, q, len, _⟩
    exact ⟨m, q, len⟩
  · rintro ⟨m, q, len⟩
    refine ⟨m, q, len, ?_⟩
    -- every path from `r` ends, read backwards, at `r`
    have root : ∀ l, (S.G.at_ r).IsPath l → [r] <:+ l := by
      intro l p
      induction p with
      | start s => cases s; exact List.suffix_refl _
      | step _ _ _ ih => exact ih.trans (List.suffix_cons _ _)
    exact root _ q

/-- **`nbrs` lists exactly the neighbours**, in every graph of every history. -/
theorem nbrs_lists {roots S} (b : Built roots S) : Lists (oracle roots) S := by
  induction b with
  | point =>
    intro _ _
    exact ⟨fun h => (List.not_mem_nil h).elim, fun ⟨_, a, _⟩ => a.elim⟩
  | @grow roots S b r ih =>
    intro x w
    have h := b.hist
    have sym := h.rooted.symm
    -- the closed neighbourhood of a node of the graph before, by label
    have closed : ∀ (v : S.G.V) z, z ∈ S.label v :: (oracle roots).nbrs (S.label v) ↔
        ∃ c, (c = v ∨ S.G.adj v c) ∧ S.label c = z := by
      intro v z
      rw [List.mem_cons, ih v z]
      constructor
      · rintro (e | ⟨c, a, e⟩)
        · exact ⟨v, Or.inl rfl, e.symm⟩
        · exact ⟨c, Or.inr a, e⟩
      · rintro ⟨c, rfl | a, e⟩
        · exact Or.inl e.symm
        · exact Or.inr ⟨c, a, e⟩
    have drop : ((S.grow r).label x).dropLast = S.label x.val.1 := List.dropLast_concat
    have top : time ((S.grow r).label x) = time (S.label r) + 1 + x.val.2 := time_snoc _ _
    have depth : time (S.label r) + 1 + x.val.2 - (time (S.label r) + 1) = x.val.2 := by omega
    have shallow : ¬ time (S.label r) + 1 + x.val.2 < time (S.label r) + 1 := by omega
    simp only [oracle, Oracle.unfold, drop, top, depth, if_neg shallow, List.mem_append]
    constructor
    · rintro (hw | hw)
      · split at hw
        next found =>
          obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hw
          obtain ⟨c, n, rfl⟩ := (closed _ _).mp hz
          have p := (reaches_iff h (nbrs_iff_adj roots) ih r _ _).mp found
          refine ⟨⟨(c, x.val.2 + 1), Or.inr ⟨_, _, rfl, p, n⟩⟩, Or.inl ⟨rfl, p, n⟩, ?_⟩
          show S.label c ++ [_] = _
          congr 2
        next => cases hw
      · split at hw
        next => cases hw
        next deep =>
          obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hw
          obtain ⟨hz, found⟩ := List.mem_filter.mp hz
          obtain ⟨c, n, rfl⟩ := (closed _ _).mp hz
          have p := (reaches_iff h (nbrs_iff_adj roots) ih r _ _).mp found
          have back : x.val.1 = c ∨ S.G.adj c x.val.1 :=
            n.elim (fun e => Or.inl e.symm) (fun a => Or.inr (sym _ _ a))
          refine ⟨⟨(c, x.val.2 - 1), p.node⟩,
            Or.inr ⟨by show x.val.2 = x.val.2 - 1 + 1; omega, p, back⟩, ?_⟩
          show S.label c ++ [_] = _
          congr 2
          show time (S.label r) + 1 + (x.val.2 - 1) = time (S.label r) + 1 + x.val.2 - 1
          omega
    · rintro ⟨y, a, rfl⟩
      rcases a with ⟨d, p, n⟩ | ⟨d, p, n⟩
      · refine Or.inl ?_
        rw [if_pos ((reaches_iff h (nbrs_iff_adj roots) ih r _ _).mpr p)]
        refine List.mem_map.mpr ⟨_, (closed _ _).mpr ⟨_, n, rfl⟩, ?_⟩
        show _ = S.label y.val.1 ++ [time (S.label r) + 1 + y.val.2]
        congr 2
        omega
      · refine Or.inr ?_
        have deep : x.val.2 ≠ 0 := by omega
        have e : x.val.2 - 1 = y.val.2 := by omega
        have back : y.val.1 = x.val.1 ∨ S.G.adj x.val.1 y.val.1 :=
          n.elim (fun e => Or.inl e.symm) (fun a => Or.inr (sym _ _ a))
        rw [if_neg deep]
        refine List.mem_map.mpr ⟨_, List.mem_filter.mpr ⟨(closed _ _).mpr ⟨_, back, rfl⟩, ?_⟩, ?_⟩
        · rw [e]
          exact (reaches_iff h (nbrs_iff_adj roots) ih r _ _).mpr p
        · show _ = S.label y.val.1 ++ [time (S.label r) + 1 + y.val.2]
          congr 2
          omega

/-! ## The moves are those of the walks -/

/-- The memory `c` is that of a walk in state `s`. -/
inductive Models : State → Memory → Prop
  | start : Models .start .start
  | on {roots S} (b : Built roots S) (x : S.G.V) (y : (S.G.grow x).V) (past : List S.G.V) :
      Models (.on S x y past)
        (.on roots (S.label x) ((S.grow x).label y) (past.map S.label))

/-- The labels of a jump and of a step differ in length. -/
theorem jump_ne {k S} (h : Hist k S) (x : S.G.V) (y y' : (S.G.grow x).V) :
    (S.grow x).label y' ≠ (S.grow x).label y ++ [time ((S.grow x).label y) + 1] := by
  intro e
  have := congrArg List.length e
  simp only [List.length_append, grow_length h, List.length_singleton] at this
  omega

theorem mem_map_label {k S} (h : Hist k S) (v : S.G.V) (l : List S.G.V) :
    S.label v ∈ l.map S.label ↔ v ∈ l :=
  List.mem_map.trans ⟨fun ⟨_, hc, e⟩ => h.injective _ _ e ▸ hc, fun hv => ⟨v, hv, rfl⟩⟩

/-- **Every move of a walk is accepted.** -/
theorem move_of_step {s s' c} (r : Reach s) (m : Models s c) (a : Step s s') :
    ∃ c', move c s'.lab = some c' ∧ Models s' c' := by
  cases a with
  | first =>
    cases m
    exact ⟨_, rfl, .on .point () _ []⟩
  | @walk S x y y' past nd n d =>
    cases m with
    | @on roots _ b _ _ _ =>
      have h := b.hist
      have drop : ∀ z : (S.G.grow x).V, ((S.grow x).label z).dropLast = S.label z.val.1 :=
        fun _ => List.dropLast_concat
      have new : S.label y.val.1 ∉ past.map S.label := fun c =>
        (List.nodup_cons.mp nd).1 ((mem_map_label h _ _).mp c)
      have len : ((S.grow x).label y').length = ((S.grow x).label y).length := by
        rw [grow_length h, grow_length h]
      have tick : time ((S.grow x).label y') = time ((S.grow x).label y) + 1 := by
        show time (_ ++ [_]) = time (_ ++ [_]) + 1
        rw [time_snoc, time_snoc, d]
        omega
      have next : S.label y'.val.1 = S.label y.val.1 ∨
          (oracle roots).adj (S.label y.val.1) (S.label y'.val.1) = true :=
        n.elim (fun e => Or.inl (congrArg _ e))
          (fun a => Or.inr ((nbrs_iff_adj _ _ _).mpr ((nbrs_lists b _ _).mpr ⟨_, a, rfl⟩)))
      refine ⟨_, ?_, .on b x y' (y.val.1 :: past)⟩
      show move _ ((S.grow x).label y') = _
      simp only [move, drop, if_neg (jump_ne h x y y')]
      rw [if_pos ⟨len, tick, new, next⟩]
      rfl
  | @jump S x y past =>
    cases m with
    | @on roots _ b _ _ _ =>
      refine ⟨_, ?_, .on (.grow b x) y _ []⟩
      show move _ (((S.grow x).grow y).label ((S.grow x).top y)) = _
      have e : ((S.grow x).grow y).label ((S.grow x).top y) =
          (S.grow x).label y ++ [time ((S.grow x).label y) + 1] := jump_lab (S.grow x) y
      refine (congrArg (move _) e).trans ?_
      simp only [move, if_true, e, List.map_nil]

/-- **Every accepted label is a move of a walk.** -/
theorem step_of_move {s c l c'} (r : Reach s) (m : Models s c) (e : move c l = some c') :
    ∃ s', Step s s' ∧ s'.lab = l ∧ Models s' c' := by
  cases m with
  | start =>
    simp only [move] at e
    split at e
    next h =>
      cases e
      subst h
      exact ⟨_, .first, rfl, .on .point () _ []⟩
    next => cases e
  | @on roots S b x y past =>
    have h := b.hist
    simp only [move] at e
    split at e
    next j =>
      cases e
      subst j
      refine ⟨_, .jump (S := S) (x := x) (y := y), jump_lab _ _, ?_⟩
      have this := Models.on (.grow b x) y ((S.grow x).top y) []
      have e : ((S.grow x).grow y).label ((S.grow x).top y) =
          (S.grow x).label y ++ [time ((S.grow x).label y) + 1] := jump_lab (S.grow x) y
      rw [show (Memory.on (S.label x :: roots) ((S.grow x).label y)
          ((S.grow x).label y ++ [time ((S.grow x).label y) + 1]) []) =
        Memory.on (S.label x :: roots) ((S.grow x).label y)
          (((S.grow x).grow y).label ((S.grow x).top y)) (List.map (S.grow x).label []) from by
            rw [e, List.map_nil]]
      exact this
    next =>
      split at e
      next cond =>
        cases e
        obtain ⟨len, tick, new, next⟩ := cond
        have drop : ((S.grow x).label y).dropLast = S.label y.val.1 := List.dropLast_concat
        rw [drop] at new next ⊢
        have nd : (y.val.1 :: past).Nodup := by
          have hp : past.Nodup := by
            rcases r.walked.2 with ⟨rfl, _⟩ | ⟨u, t, rfl, p, _, _⟩
            · exact List.nodup_nil
            · exact p.nodup
          exact List.nodup_cons.mpr ⟨fun c => new (List.mem_map_of_mem c), hp⟩
        obtain ⟨p, depth⟩ := r.walked.2.path nd
        have path : (S.G.at_ x).HasPath y.val.1 y.val.2 := ⟨_, p, depth⟩
        have n : ∃ v, (v = y.val.1 ∨ S.G.adj y.val.1 v) ∧ S.label v = l.dropLast := by
          rcases next with q | q
          · exact ⟨_, Or.inl rfl, q.symm⟩
          · obtain ⟨v, a, q⟩ := (nbrs_lists b _ _).mp ((nbrs_iff_adj _ _ _).mp q)
            exact ⟨v, Or.inr a, q⟩
        obtain ⟨v, n, lv⟩ := n
        let y' : (S.G.grow x).V := ⟨(v, y.val.2 + 1), Or.inr ⟨_, _, rfl, path, n⟩⟩
        have lab : (S.grow x).label y' = l := by
          have ne : l ≠ [] := by
            intro c
            rw [c, grow_length h] at len
            simp at len
          have last : time l = l.getLast ne := by
            simp [time, List.getLast?_eq_some_getLast ne]
          have t : time ((S.grow x).label y) = time (S.label x) + 1 + y.val.2 := time_snoc _ _
          show S.label v ++ [time (S.label x) + 1 + (y.val.2 + 1)] = l
          conv => rhs; rw [← List.dropLast_concat_getLast ne]
          rw [lv, ← last, tick, t]
          rfl
        refine ⟨_, .walk (y' := y') nd n rfl, lab, ?_⟩
        have := Models.on b x y' (y.val.1 :: past)
        rwa [lab] at this
      next => cases e

/-! ## The checker is exact -/

/-- Some walk has taken the labels `w`, from `[]`, and is now in state `s`. -/
inductive Takes : List (List Nat) → State → Prop
  | start : Takes [[]] .start
  | step {w s s'} : Takes w s → Step s s' → Takes (w ++ [s'.lab]) s'

theorem Takes.reach {w s} : Takes w s → Reach s
  | .start => .start
  | .step h a => .step h.reach a

/-- A walk's labels pass the checker, and leave it with the memory of that walk. -/
theorem Takes.accepted {w s} (h : Takes w s) :
    ∃ ls c, w = [] :: ls ∧ ls.foldlM move .start = some c ∧ Models s c := by
  induction h with
  | start => exact ⟨[], _, rfl, rfl, .start⟩
  | @step w s s' h a ih =>
    obtain ⟨ls, c, rfl, run, m⟩ := ih
    obtain ⟨c', e, m'⟩ := move_of_step h.reach m a
    exact ⟨ls ++ [s'.lab], c', rfl, by simp [List.foldlM_append, run, e], m'⟩

/-- What the checker accepts from the memory of a walk, that walk can take. -/
theorem Takes.extend (ls : List (List Nat)) :
    ∀ {w s c}, Takes w s → Models s c → (ls.foldlM move c).isSome = true →
      ∃ s', Takes (w ++ ls) s' := by
  induction ls with
  | nil =>
    intro w s c h _ _
    exact ⟨s, by rwa [List.append_nil]⟩
  | cons l ls ih =>
    intro w s c h m ok
    rw [List.foldlM_cons] at ok
    cases e : move c l with
    | none => rw [e] at ok; cases ok
    | some c' =>
      obtain ⟨s', a, lab, m'⟩ := step_of_move h.reach m e
      rw [e] at ok
      have split : w ++ l :: ls = (w ++ [l]) ++ ls := by simp
      rw [split]
      exact ih (lab ▸ .step h a) m' ok

/-- **The checker is exact**: it says yes to a list of labels exactly when some walk of the
total unfolding takes them. -/
theorem check_iff (w : List (List Nat)) : check w = true ↔ ∃ s, Takes w s := by
  constructor
  · intro ok
    match w, ok with
    | [] :: ls, ok => exact Takes.extend ls .start .start ok
  · rintro ⟨s, h⟩
    obtain ⟨ls, c, rfl, run, _⟩ := h.accepted
    simp [check, run]

/-! ## Examples -/

#guard check [[], [1], [2], [2, 3], [2, 4]]
-- a stay ends the path, so only a jump can follow
#guard check [[], [1], [1, 2], [1, 3], [1, 3, 4]]
#guard !check [[], [1], [1, 2], [1, 3], [1, 4]]
-- `[1, 3]` and `[2, 3]` are both nodes of G₃, with no edge between them
#guard check [[], [1], [1, 2], [1, 2, 3], [2, 3, 4]]
#guard !check [[], [1], [1, 2], [1, 2, 3], [1, 3, 4], [2, 3, 5]]
-- the merged paths that no walk takes (`no_walk`)
#guard !check [[], [1], [1, 2], [2, 3], [1, 4], [1, 5]]

end Check
end Total
end Unfolding

#print axioms Unfolding.Total.Check.check_iff
#print axioms Unfolding.Total.Check.nbrs_lists
