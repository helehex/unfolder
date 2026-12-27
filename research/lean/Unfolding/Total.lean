import Unfolding.Causal

/-!
The **total unfolding** of a single vertex (`docs/total-unfolding.md`).

A walk starts at `[]` in G₁ and takes one step at a time, for ever. It runs along its graph
without repeating a node. Instead of repeating it jumps from the node `u` where it stands to
the root of U(G, u). A node is named by its label, a list of times.

A *history* is any choice of roots (`Hist`), and its graphs are those of `Rooted.lean`, so
each step is `Graph.unfold` about one root with the arrows forgotten.
-/

namespace Unfolding
namespace Total
open Graph

/-- The time of a label: its last entry, and 0 for the root `[]`. -/
def time (l : List Nat) : Nat := l.getLast?.getD 0

@[simp] theorem time_nil : time [] = 0 := rfl

@[simp] theorem time_snoc (l : List Nat) (t : Nat) : time (l ++ [t]) = t := by simp [time]

/-- A graph of a history, with its root and the labels of its nodes. -/
structure Stage where
  G : Graph
  root : G.V
  label : G.V → List Nat

/-- G₁. -/
def Stage.point : Stage := ⟨Graph.point, (), fun _ => []⟩

/-- The node `(r, 0)` of U(G, r). -/
def Stage.top (S : Stage) (r : S.G.V) : (S.G.grow r).V := ⟨(r, 0), Or.inl ⟨rfl, rfl⟩⟩

/-- U(G, r): the node `(v, d)` is labelled `[label v, t + d]`, `t` one more than the time
of `r`. -/
def Stage.grow (S : Stage) (r : S.G.V) : Stage :=
  ⟨S.G.grow r, S.top r, fun x => S.label x.val.1 ++ [time (S.label r) + 1 + x.val.2]⟩

/-- The graphs G_{k+1} of every history. -/
inductive Hist : Nat → Stage → Prop
  | point : Hist 0 .point
  | grow {k S} (h : Hist k S) (r : S.G.V) : Hist (k + 1) (S.grow r)

/-- These are the graphs of `Rooted.lean`. -/
theorem Hist.rooted {k S} : Hist k S → Rooted k S.G
  | .point => .point
  | .grow h r => .step h.rooted r

theorem Rooted.hist {k G} : Rooted k G → ∃ S, Hist k S ∧ S.G = G
  | .point => ⟨_, .point, rfl⟩
  | .step h r => by
    obtain ⟨S, hS, rfl⟩ := Rooted.hist h
    exact ⟨_, .grow hS r, rfl⟩

/-! ## The walks -/

/-- Where a walk is: its graph, its node, and the nodes it has left behind in this graph. -/
structure State where
  S : Stage
  v : S.G.V
  past : List S.G.V

def State.lab (s : State) : List Nat := s.S.label s.v

def State.start : State := ⟨.point, (), []⟩

/-- One step: along the graph to a new node, or the jump. -/
inductive Step : State → State → Prop
  | walk {S : Stage} {v w past} :
      S.G.adj v w → w ∉ v :: past → Step ⟨S, v, past⟩ ⟨S, w, v :: past⟩
  | jump {S : Stage} {v past} : Step ⟨S, v, past⟩ ⟨S.grow v, S.top v, []⟩

/-- Some walk is in state `s`. -/
inductive Reach : State → Prop
  | start : Reach .start
  | step {s s'} : Reach s → Step s s' → Reach s'

/-- The same for walks that only step one tick later. -/
inductive Forward : State → Prop
  | start : Forward .start
  | step {s s'} : Forward s → Step s s' → time s'.lab = time s.lab + 1 → Forward s'

theorem Forward.reach {s} : Forward s → Reach s
  | .start => .start
  | .step h a _ => .step h.reach a

/-- No walk has to stop: the jump is always open. -/
theorem Step.exists (s : State) : ∃ s', Step s s' := ⟨_, .jump (S := s.S) (v := s.v) (past := s.past)⟩

/-- A jump adds one entry, one more than the time of the node left. -/
theorem jump_lab (S : Stage) (v : S.G.V) :
    (S.grow v).label (S.top v) = S.label v ++ [time (S.label v) + 1] := rfl

/-- Every walk runs along a graph of some history, on a path without repeats from its root. -/
theorem Reach.path {s} (h : Reach s) :
    (∃ k, Hist k s.S) ∧ (s.S.G.at_ s.S.root).IsPath (s.v :: s.past) := by
  induction h with
  | start => exact ⟨⟨0, .point⟩, .start rfl⟩
  | step _ a ih =>
    obtain ⟨⟨k, hk⟩, p⟩ := ih
    cases a with
    | walk a new => exact ⟨⟨k, hk⟩, .step p a new⟩
    | jump => exact ⟨⟨_, .grow hk _⟩, .start (G := Graph.at_ _ _) rfl⟩

/-- From the root of U(G, r), straight down: a walk that reaches the node `x` having passed
only shallower nodes. -/
theorem straight_down {S : Stage} {r : S.G.V} (htop : Forward ⟨S.grow r, S.top r, []⟩)
    (x : (S.G.grow r).V) :
    ∃ past : List (S.G.grow r).V,
      Forward ⟨S.grow r, x, past⟩ ∧ ∀ y ∈ past, y.val.2 < x.val.2 := by
  have down : ∀ d (x : (S.G.grow r).V), x.val.2 = d →
      ∃ past : List (S.G.grow r).V,
        Forward ⟨S.grow r, x, past⟩ ∧ ∀ y ∈ past, y.val.2 < d := by
    intro d
    induction d with
    | zero =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = 0)
      subst he
      have hv' := hv
      rcases hv' with ⟨_, (s : v = r)⟩ | ⟨_, _, c, _⟩
      · have : (⟨(v, 0), hv⟩ : (S.G.grow r).V) = S.top r := Subtype.ext (Prod.ext s rfl)
        rw [this]; exact ⟨[], htop, by simp⟩
      · omega
    | succ d ih =>
      intro ⟨⟨v, e⟩, hv⟩ (he : e = d + 1)
      subst he
      have hv' := hv
      rcases hv' with ⟨c, _⟩ | ⟨u, m, c, p, n⟩
      · omega
      · obtain rfl : m = d := by omega
        let parent : (S.G.grow r).V := ⟨(u, m), p.node⟩
        obtain ⟨past, hp, below⟩ := ih parent rfl
        refine ⟨parent :: past, hp.step (.walk (S := S.grow r) (Or.inl ⟨rfl, p, n⟩) ?_) ?_, ?_⟩
        · intro mem
          rcases List.mem_cons.mp mem with q | q
          · have : m + 1 = m := congrArg (fun z => z.val.2) q
            omega
          · have : m + 1 < m := below _ q
            omega
        · show time (_ ++ [time (S.label r) + 1 + (m + 1)])
            = time (_ ++ [time (S.label r) + 1 + m]) + 1
          simp only [time_snoc]; omega
        · intro y mem
          rcases List.mem_cons.mp mem with rfl | q
          · exact Nat.lt_succ_self m
          · exact Nat.lt_succ_of_lt (below y q)
  exact down x.val.2 x rfl

/-- **Every node of every graph of every history is visited**, even by walks that only step
one tick later: go straight down from the root. -/
theorem Hist.forward {k S} (h : Hist k S) : ∀ v, ∃ past, Forward ⟨S, v, past⟩ := by
  induction h with
  | point => intro _; exact ⟨[], .start⟩
  | @grow k S _ r ih =>
    obtain ⟨past, hr⟩ := ih r
    have htop : Forward ⟨S.grow r, S.top r, []⟩ := hr.step .jump (time_snoc _ _)
    exact fun x => (straight_down htop x).elim fun past f => ⟨past, f.1⟩

/-- A walk can stand at the root of any graph of a history. -/
theorem Hist.reach_root {k S} : Hist k S → Reach ⟨S, S.root, []⟩
  | .point => .start
  | .grow h r => by
    obtain ⟨_, f⟩ := h.forward r
    exact f.reach.step .jump

/-- **The walks are exactly the self-avoiding paths from the roots of the graphs of all
histories.** So each history's graph U(G, r) is what the walks with those jumps run on. -/
theorem reach_iff (s : State) :
    Reach s ↔ (∃ k, Hist k s.S) ∧ (s.S.G.at_ s.S.root).IsPath (s.v :: s.past) := by
  refine ⟨Reach.path, fun ⟨⟨k, hk⟩, p⟩ => ?_⟩
  obtain ⟨S, v, past⟩ := s
  suffices h : ∀ l, (S.G.at_ S.root).IsPath l → ∀ v past, l = v :: past → Reach ⟨S, v, past⟩ from
    h _ p v past rfl
  intro l p
  induction p with
  | start s =>
    intro v past e
    cases e
    cases s
    exact hk.reach_root
  | step _ a new ih =>
    intro v past e
    cases e
    exact (ih _ _ rfl).step (.walk a new)

/-- Every state of a walk lies on an infinite walk. -/
theorem Reach.infinite {s} (h : Reach s) :
    ∃ (w : Nat → State) (n : Nat), w 0 = .start ∧ (∀ i, Step (w i) (w (i + 1))) ∧ w n = s := by
  induction h with
  | start =>
    let next (s : State) : State := ⟨s.S.grow s.v, s.S.top s.v, []⟩
    let w : Nat → State := fun n => Nat.rec .start (fun _ s => next s) n
    exact ⟨w, 0, rfl, fun _ => .jump, rfl⟩
  | @step s s' _ a ih =>
    obtain ⟨w, n, w0, steps, wn⟩ := ih
    let next (s : State) : State := ⟨s.S.grow s.v, s.S.top s.v, []⟩
    let tail : Nat → State := fun j => Nat.rec s' (fun _ s => next s) j
    let w' : Nat → State := fun i => if i ≤ n then w i else tail (i - (n + 1))
    have first : w' (n + 1) = s' := by
      show (if n + 1 ≤ n then _ else _) = _
      rw [if_neg (by omega), Nat.sub_self]
      rfl
    refine ⟨w', n + 1, by simp [w', w0], fun i => ?_, first⟩
    rcases Nat.lt_trichotomy i n with h | h | h
    · have h₁ : i ≤ n := by omega
      have h₂ : i + 1 ≤ n := by omega
      simpa [w', h₁, h₂] using steps i
    · have e : w' i = s := by
        show (if i ≤ n then _ else _) = _
        rw [if_pos (by omega), h, wn]
      rw [e, h, first]
      exact a
    · have h₁ : ¬ i ≤ n := by omega
      have h₂ : ¬ i + 1 ≤ n := by omega
      have e : i + 1 - (n + 1) = (i - (n + 1)) + 1 := by omega
      simp only [w', if_neg h₁, if_neg h₂, e]
      exact .jump

/-! ## Labels -/

/-- A label of G_{k+1} has k entries. -/
theorem Hist.length {k S} (h : Hist k S) : ∀ v, (S.label v).length = k := by
  induction h with
  | point => intro _; rfl
  | grow _ r ih => intro x; simp [Stage.grow, ih x.val.1]

/-- **In one graph the label names the node.** So the labelled graph is U(G, r) itself. -/
theorem Hist.injective {k S} (h : Hist k S) : ∀ x y, S.label x = S.label y → x = y := by
  induction h with
  | point => intro _ _ _; rfl
  | grow _ r ih =>
    intro x y e
    have e' := List.append_inj' e rfl
    have h₁ := ih _ _ e'.1
    have h₂ := e'.2
    simp only [List.cons.injEq, and_true] at h₂
    exact Subtype.ext (Prod.ext h₁ (by omega))

/-- Entry `i` of a label. A label that is short repeats its last entry. -/
def entry (l : List Nat) (i : Nat) : Nat := l.getD i (time l)

theorem entry_snoc (l : List Nat) (t i : Nat) :
    entry (l ++ [t]) i = if i < l.length then entry l i else t := by
  unfold entry
  rw [time_snoc]
  by_cases h : i < l.length
  · simp [h, List.getD_eq_getElem?_getD, List.getElem?_append_left h]
  · rw [if_neg h, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega)]
    cases i - l.length <;> simp

theorem entry_of_length_le {l : List Nat} {i} (h : l.length ≤ i) : entry l i = time l := by
  simp [entry, List.getD_eq_getElem?_getD, List.getElem?_eq_none h]

/-- One entry differs by one tick. -/
def Tick (a b : Nat) : Prop := b = a + 1 ∨ a = b + 1

/-- A signature: no change before some level, one tick at every entry from there on. -/
def Signature (a b : List Nat) : Prop :=
  ∃ j, (∀ i, i < j → entry a i = entry b i) ∧ ∀ i, j ≤ i → Tick (entry a i) (entry b i)

theorem entry_grow (S : Stage) (r : S.G.V) (x : (S.G.grow r).V) (i : Nat) :
    entry ((S.grow r).label x) i = if i < (S.label x.val.1).length then entry (S.label x.val.1) i
      else time (S.label r) + 1 + x.val.2 :=
  entry_snoc _ _ _

/-- **Every edge of every graph of a history carries a signature.** -/
theorem Hist.signature {k S} (h : Hist k S) : ∀ x y, S.G.adj x y →
    Signature (S.label x) (S.label y) := by
  induction h with
  | point => intro _ _ a; exact a.elim
  | @grow k S h r ih =>
    intro x y a
    have len := h.length
    -- the two nodes are one tick apart in depth, over equal or adjacent nodes
    have key : Tick x.val.2 y.val.2 ∧ (x.val.1 = y.val.1 ∨ S.G.adj x.val.1 y.val.1) := by
      rcases a with ⟨e, _, n⟩ | ⟨e, _, n⟩
      · exact ⟨Or.inl e, n.elim (fun q => Or.inl q.symm) Or.inr⟩
      · exact ⟨Or.inr e, n.elim Or.inl (fun q => Or.inr (h.rooted.symm _ _ q))⟩
    obtain ⟨t, base⟩ := key
    have last : ∀ i, k ≤ i →
        Tick (entry ((S.grow r).label x) i) (entry ((S.grow r).label y) i) := by
      intro i hi
      have hx := len x.val.1
      have hy := len y.val.1
      rw [entry_grow S r x, entry_grow S r y, if_neg (by omega), if_neg (by omega)]
      unfold Tick at t ⊢
      omega
    have low : ∀ (z : (S.G.grow r).V) i, i < k →
        entry ((S.grow r).label z) i = entry (S.label z.val.1) i := by
      intro z i hi
      have hz := len z.val.1
      rw [entry_grow S r z, if_pos (by omega)]
    rcases base with same | adj
    · refine ⟨k, fun i hi => ?_, last⟩
      rw [low x i hi, low y i hi, same]
    · obtain ⟨j, before, after⟩ := ih _ _ adj
      refine ⟨min j k, fun i hi => ?_, fun i hi => ?_⟩
      · rw [low x i (by omega), low y i (by omega)]
        exact before i (by omega)
      · by_cases c : i < k
        · rw [low x i c, low y i c]
          exact after i (by omega)
        · exact last i (by omega)

/-- A jump is a stay, one graph further on: `0…0+`. -/
theorem jump_signature {k S} (h : Hist k S) (v : S.G.V) :
    (∀ i, i < k → entry (S.label v) i = entry ((S.grow v).label (S.top v)) i) ∧
      ∀ i, k ≤ i → entry ((S.grow v).label (S.top v)) i = entry (S.label v) i + 1 := by
  rw [jump_lab]
  have len := h.length v
  refine ⟨fun i hi => ?_, fun i hi => ?_⟩
  · rw [entry_snoc, if_pos (by omega)]
  · rw [entry_snoc, if_neg (by omega), entry_of_length_le (by omega)]

/-- Every step of every walk carries a signature. -/
theorem Step.signature {s s'} (h : Reach s) (a : Step s s') : Signature s.lab s'.lab := by
  obtain ⟨⟨k, hk⟩, _⟩ := h.path
  cases a with
  | walk a _ => exact hk.signature _ _ a
  | jump =>
    have h := jump_signature hk
    exact ⟨k, (h _).1, fun i hi => Or.inl ((h _).2 i hi)⟩

/-- The two ends of an edge are one tick apart. -/
theorem Hist.tick {k S} (h : Hist k S) {x y} (a : S.G.adj x y) :
    Tick (time (S.label x)) (time (S.label y)) := by
  obtain ⟨j, _, after⟩ := h.signature x y a
  have := after (max j k)  (Nat.le_max_left _ _)
  rwa [entry_of_length_le (by rw [h.length]; omega),
    entry_of_length_le (by rw [h.length]; omega)] at this

/-! ## Ticks and times -/

/-- Some walk is in state `s` after `n` steps. -/
inductive After : Nat → State → Prop
  | start : After 0 .start
  | step {n s s'} : After n s → Step s s' → After (n + 1) s'

theorem After.reach {n s} : After n s → Reach s
  | .start => .start
  | .step h a => .step h.reach a

/-- **The time of a label is at most the number of steps taken, with the same parity.** -/
theorem After.time {n s} (h : After n s) : time s.lab ≤ n ∧ (n - time s.lab) % 2 = 0 := by
  induction h with
  | start => simp [State.lab, State.start, Stage.point]
  | @step n s s' h a ih =>
    obtain ⟨⟨k, hk⟩, _⟩ := h.reach.path
    cases a with
    | walk a _ =>
      have := hk.tick a
      simp only [State.lab, Tick] at ih this ⊢
      omega
    | jump =>
      simp only [State.lab, Stage.grow, time_snoc, Stage.top] at ih ⊢
      omega

/-- A walk that only steps later has taken as many steps as its time says. -/
theorem Forward.after {s} (h : Forward s) : After (Total.time s.lab) s := by
  induction h with
  | start => exact .start
  | step _ a e ih => rw [e]; exact .step ih a

/-! ## The walks merged by label -/

/-- `l` is a node of the merge: some walk of the total unfolding is at label `l`. -/
def Label (l : List Nat) : Prop := ∃ s, Reach s ∧ s.lab = l

/-- `a → b` is an arrow of the merge: some walk steps from `a` to `b`, one tick
later. -/
def Arrow (a b : List Nat) : Prop :=
  ∃ s s', Reach s ∧ Step s s' ∧ s.lab = a ∧ s'.lab = b ∧ time b = time a + 1

/-- **The labels of length k are the nodes of the graphs G_{k+1} of all histories.** -/
theorem label_iff (l : List Nat) : Label l ↔ ∃ k S, Hist k S ∧ ∃ v, S.label v = l := by
  constructor
  · rintro ⟨s, h, e⟩
    obtain ⟨⟨k, hk⟩, _⟩ := h.path
    exact ⟨k, s.S, hk, s.v, e⟩
  · rintro ⟨k, S, h, v, e⟩
    obtain ⟨past, f⟩ := h.forward v
    exact ⟨_, f.reach, e⟩

/-- The edges of all the graphs of all histories, pointed forward in time, and the jumps. -/
def Edge (a b : List Nat) : Prop :=
  (∃ k S, Hist k S ∧ ∃ x y, S.G.adj x y ∧ S.label x = a ∧ S.label y = b ∧
    time b = time a + 1) ∨
  (∃ k S, Hist k S ∧ ∃ v, S.label v = a ∧ b = a ++ [time a + 1])

/-- Every such edge is walked by a walk that has only stepped forward in time. -/
theorem Edge.forward {a b} (h : Edge a b) :
    ∃ s s', Forward s ∧ Step s s' ∧ s.lab = a ∧ s'.lab = b ∧ time b = time a + 1 := by
  rcases h with ⟨k, S, h, x, y, adj, ea, eb, t⟩ | ⟨k, S, h, v, ea, eb⟩
  · -- walk to `x` straight down, then take the edge
    cases h with
    | point => exact adj.elim
    | @grow k S h r =>
      -- the edge points from the shallower node `x` to the deeper node `y`
      have d : y.val.2 = x.val.2 + 1 ∧ (S.G.at_ r).HasPath x.val.1 x.val.2 ∧
          (S.G.at_ r).Next x.val.1 y.val.1 := by
        rcases adj with q | ⟨q, _, _⟩
        · exact q
        · rw [← ea, ← eb] at t
          simp only [Stage.grow, time_snoc] at t
          omega
      have htop : Forward ⟨S.grow r, S.top r, []⟩ := by
        obtain ⟨_, f⟩ := h.forward r
        exact f.step .jump (time_snoc _ _)
      obtain ⟨past, rx, below⟩ := straight_down htop x
      have new : y ∉ x :: past := by
        intro mem
        rcases List.mem_cons.mp mem with w | w
        · have := congrArg (fun z => z.val.2) w
          omega
        · have := below _ w
          omega
      exact ⟨_, _, rx, .walk (S := S.grow r) (Or.inl d) new, ea, eb, t⟩
  · obtain ⟨past, f⟩ := h.forward v
    refine ⟨_, _, f, .jump, ea, ?_, by rw [eb, time_snoc]⟩
    rw [eb, ← ea]; rfl

/-- **The arrows are those edges**, and nothing else. -/
theorem arrow_iff (a b : List Nat) : Arrow a b ↔ Edge a b := by
  constructor
  · rintro ⟨s, s', h, st, ea, eb, t⟩
    obtain ⟨⟨k, hk⟩, _⟩ := h.path
    cases st with
    | walk adj _ => exact Or.inl ⟨k, _, hk, _, _, adj, ea, eb, t⟩
    | jump =>
      refine Or.inr ⟨k, _, hk, _, ea, ?_⟩
      rw [← eb, ← ea]; rfl
  · intro h
    obtain ⟨s, s', f, rest⟩ := h.forward
    exact ⟨s, s', f.reach, rest⟩

/-- **Walks that only step forward in time already give every label** and (`Edge.forward`,
`arrow_iff`) every arrow. -/
theorem label_forward (l : List Nat) (h : Label l) : ∃ s, Forward s ∧ s.lab = l := by
  obtain ⟨k, S, hk, v, e⟩ := (label_iff l).mp h
  obtain ⟨past, f⟩ := hk.forward v
  exact ⟨_, f, e⟩

/-! ## How many labels end at time t -/

/-- Every entry is later than the one before: the causal inequality (`Causal.lean`). -/
theorem Hist.traced {k S} (h : Hist k S) :
    ∃ T : Traced S.G, ∀ v, T.time v = time (S.label v) := by
  induction h with
  | point => exact ⟨.point, fun _ => rfl⟩
  | grow _ r ih =>
    obtain ⟨T, e⟩ := ih
    refine ⟨T.step r, fun x => ?_⟩
    show T.time r + 1 + x.val.2 = time (_ ++ [_])
    rw [time_snoc, e]

/-- All sets of times in `1..n`, as increasing lists. -/
def subsets : Nat → List (List Nat)
  | 0 => [[]]
  | n + 1 => subsets n ++ (subsets n).map (· ++ [n + 1])

theorem length_subsets (n) : (subsets n).length = 2 ^ n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [subsets, ih, Nat.pow_succ]; omega

theorem subsets_mono {n m} (h : n ≤ m) {l} (hl : l ∈ subsets n) : l ∈ subsets m := by
  induction h with
  | refl => exact hl
  | step _ ih => exact List.mem_append_left _ ih

theorem snoc_mem_subsets {l t n} (hl : l ∈ subsets (t - 1)) (h₁ : 1 ≤ t) (h₂ : t ≤ n) :
    l ++ [t] ∈ subsets n := by
  refine subsets_mono h₂ ?_
  obtain ⟨m, rfl⟩ : ∃ m, t = m + 1 := ⟨t - 1, by omega⟩
  exact List.mem_append_right _ (List.mem_map_of_mem hl)

/-- A label is a set of times before its own, plus its own. -/
theorem Hist.increasing {k S} (h : Hist k S) :
    ∀ v, 0 < k → ∃ l, l ∈ subsets (time (S.label v) - 1) ∧ S.label v = l ++ [time (S.label v)] ∧
      1 ≤ time (S.label v) := by
  induction h with
  | point => intro _ c; omega
  | @grow k S h r ih =>
    intro x _
    obtain ⟨T, e⟩ := h.traced
    have later := T.later r x
    have lab : (S.grow r).label x = S.label x.val.1 ++ [time (S.label r) + 1 + x.val.2] := rfl
    have : time (S.label x.val.1) < time (S.label r) + 1 + x.val.2 := by
      have l : T.time x.val.1 < T.time r + 1 + x.val.2 := later
      have ex := e x.val.1
      have er := e r
      omega
    rw [lab, time_snoc]
    refine ⟨S.label x.val.1, ?_, rfl, by omega⟩
    by_cases c : 0 < k
    · obtain ⟨l, mem, eq, pos⟩ := ih x.val.1 c
      rw [eq]
      exact snoc_mem_subsets mem pos (by omega)
    · have hx := h.length x.val.1
      have : S.label x.val.1 = [] := List.eq_nil_of_length_eq_zero (by omega)
      rw [this]
      exact subsets_mono (Nat.zero_le _) (List.mem_singleton.mpr rfl)

/-- **At most 2^(t−1) labels end at time t**, over all histories together. -/
theorem labels_at_time {t} (ht : 1 ≤ t) (L : List (List Nat)) (distinct : L.Nodup)
    (nodes : ∀ l ∈ L, Label l ∧ time l = t) : L.length ≤ 2 ^ (t - 1) := by
  have sub : L ⊆ (subsets (t - 1)).map (· ++ [t]) := by
    intro l hl
    obtain ⟨n, e⟩ := nodes l hl
    obtain ⟨k, S, hk, v, rfl⟩ := (label_iff l).mp n
    by_cases c : 0 < k
    · obtain ⟨s, mem, eq, _⟩ := hk.increasing v c
      rw [e] at mem eq
      exact List.mem_map.mpr ⟨s, mem, eq.symm⟩
    · have : S.label v = [] := List.eq_nil_of_length_eq_zero (by rw [hk.length]; omega)
      rw [this, time_nil] at e
      omega
  simpa [length_subsets] using distinct.length_le_of_subset sub

/-! ## The merge has paths that no walk takes, and walks step back in time -/

/-- G₂. -/
def two : Stage := Stage.point.grow ()

theorem two_hist : Hist 1 two := .grow .point ()

/-- The root of G₂, labelled `[1]`. -/
def a : two.G.V := Stage.point.top ()

/-- Its other node, `[2]`. -/
def b : two.G.V := ⟨((), 1), Or.inr ⟨(), 0, rfl, .zero (G := Graph.at_ _ _) rfl, Or.inl rfl⟩⟩

/-- A node of U(G, r) reached by one step from the end of a path. -/
def node {G : Graph} {r : G.V} (u w : G.V) (m : Nat) (p : (G.at_ r).HasPath u m)
    (n : (G.at_ r).Next u w) : (G.grow r).V :=
  ⟨(w, m + 1), Or.inr ⟨u, m, rfl, p, n⟩⟩

theorem down {G : Graph} {r : G.V} (x y : (G.grow r).V) (e : y.val.2 = x.val.2 + 1)
    (p : (G.at_ r).HasPath x.val.1 x.val.2) (n : (G.at_ r).Next x.val.1 y.val.1) :
    (G.grow r).adj x y := Or.inl ⟨e, p, n⟩

theorem ab : two.G.adj a b :=
  down (G := Graph.point) (r := ()) a b rfl (.zero (G := Graph.at_ _ _) rfl) (Or.inl rfl)

/-- A path of G₂ from `a` has at most one step. -/
theorem two_paths {r v : two.G.V} {d} (p : (two.G.at_ r).HasPath v d) : d ≤ 1 := by
  obtain ⟨l, p, rfl⟩ := p
  have nd := p.nodup
  have all : ∀ x : two.G.V, x = a ∨ x = b := by
    intro ⟨⟨u, d⟩, h⟩
    have hd : d ≤ 1 := by
      rcases h with ⟨c, _⟩ | ⟨u', m, c, q, _⟩
      · omega
      · obtain ⟨l, q, len⟩ := q
        have : m = 0 := by
          cases q with
          | start => simpa using len.symm
          | step _ adj _ => exact adj.elim
        omega
    rcases Nat.le_one_iff_eq_zero_or_eq_one.mp hd with rfl | rfl
    · exact Or.inl (Subtype.ext rfl)
    · exact Or.inr (Subtype.ext rfl)
  have : (v :: l).length ≤ 2 :=
    nd.length_le_of_subset (l₂ := [a, b]) fun x _ => by
      rcases all x with h | h
      · rw [h]; exact List.mem_cons_self
      · rw [h]; exact List.mem_cons_of_mem _ (List.mem_singleton.mpr rfl)
  exact Nat.le_of_succ_le_succ this

/-- No graph of any history holds both `[1, 2]` and `[1, 5]`. -/
theorem no_graph {S} (h : Hist 2 S) (x y : S.G.V) (hx : S.label x = [1, 2])
    (hy : S.label y = [1, 5]) : False := by
  cases h with
  | @grow _ S' h r =>
    cases h with
    | @grow _ S₀ h₀ r₀ =>
      cases h₀
      have depth : ∀ z : ((Stage.point.grow r₀).grow r).G.V, z.val.2 ≤ 2 := by
        intro ⟨⟨u, d⟩, hz⟩
        rcases hz with ⟨c, _⟩ | ⟨_, m, c, p, _⟩
        · show d ≤ 2
          omega
        · have := two_paths (r := r) p
          show d ≤ 2
          omega
      have rt : time ((Stage.point.grow r₀).label r) ≤ 2 := by
        have hd : r.val.2 ≤ 1 := by
          have h := r.property
          rcases h with ⟨c, _⟩ | ⟨_, m, c, q, _⟩
          · omega
          · obtain ⟨l, q, len⟩ := q
            have : m = 0 := by
              cases q with
              | start => simpa using len.symm
              | step _ adj _ => exact adj.elim
            omega
        show time ([] ++ [0 + 1 + r.val.2]) ≤ 2
        rw [time_snoc]; omega
      have ex : time ((Stage.point.grow r₀).label r) + 1 + x.val.2 = 2 := by
        simpa [Stage.grow, time] using congrArg time hx
      have ey : time ((Stage.point.grow r₀).label r) + 1 + y.val.2 = 5 := by
        simpa [Stage.grow, time] using congrArg time hy
      have := depth y
      omega

/-- **The merge has paths that no walk takes**: `[1,2] → [2,3] → [1,4] → [1,5]` is a path of
arrows, -/
theorem merged_path :
    Arrow [1, 2] [2, 3] ∧ Arrow [2, 3] [1, 4] ∧ Arrow [1, 4] [1, 5] := by
  have pa : ∀ r : two.G.V, (two.G.at_ r).HasPath r 0 := fun r => .zero (G := Graph.at_ _ _) rfl
  -- G₃ about `a`: from `[1,2]` to `[2,3]`
  have h₁ : Arrow [1, 2] [2, 3] := by
    refine (arrow_iff _ _).mpr (Or.inl ⟨2, two.grow a, .grow two_hist a,
      two.top a, node a b 0 (pa a) (Or.inr ab), ?_, rfl, rfl, rfl⟩)
    exact down _ _ rfl (pa a) (Or.inr ab)
  -- G₃ about `b`: from `[2,3]` to `[1,4]` to `[1,5]`
  have ba : two.G.adj b a := two_hist.rooted.symm _ _ ab
  have path : (two.G.at_ b).HasPath a 1 :=
    ⟨[b], .step (.start (G := Graph.at_ _ _) rfl) ba (by
      intro c
      have h := List.mem_singleton.mp c
      have : (0 : Nat) = 1 := congrArg (fun z => z.val.2) h
      omega), rfl⟩
  have h₂ : Arrow [2, 3] [1, 4] := by
    refine (arrow_iff _ _).mpr (Or.inl ⟨2, two.grow b, .grow two_hist b,
      two.top b, node b a 0 (pa b) (Or.inr ba), ?_, rfl, rfl, rfl⟩)
    exact down _ _ rfl (pa b) (Or.inr ba)
  have h₃ : Arrow [1, 4] [1, 5] := by
    refine (arrow_iff _ _).mpr (Or.inl ⟨2, two.grow b, .grow two_hist b,
      node b a 0 (pa b) (Or.inr ba), node a a 1 path (Or.inl rfl), ?_, rfl, rfl, rfl⟩)
    exact down _ _ rfl path (Or.inl rfl)
  exact ⟨h₁, h₂, h₃⟩

/-- A step that does not lengthen the label is a step along the same graph. -/
theorem Step.stays {s s' : State} (a : Step s s') (len : s'.lab.length = s.lab.length) :
    ∃ S v w past, ∃ _ : S.G.adj v w, s = ⟨S, v, past⟩ ∧ s' = ⟨S, w, v :: past⟩ := by
  cases a with
  | walk a _ => exact ⟨_, _, _, _, a, rfl, rfl⟩
  | jump => simp [State.lab, jump_lab] at len

/-- but no walk takes it. -/
theorem no_walk {s₀ s₁ s₂ s₃ : State} (r : Reach s₀) (e₁ : Step s₀ s₁) (e₂ : Step s₁ s₂)
    (e₃ : Step s₂ s₃) (l₀ : s₀.lab = [1, 2]) (l₁ : s₁.lab = [2, 3]) (l₂ : s₂.lab = [1, 4])
    (l₃ : s₃.lab = [1, 5]) : False := by
  obtain ⟨S, v₀, v₁, p, _, rfl, rfl⟩ := e₁.stays (by rw [l₀, l₁]; rfl)
  obtain ⟨_, _, v₂, _, _, h, rfl⟩ := e₂.stays (by rw [l₁, l₂]; rfl)
  cases h
  obtain ⟨_, _, v₃, _, _, h, rfl⟩ := e₃.stays (by rw [l₂, l₃]; rfl)
  cases h
  obtain ⟨⟨k, hk⟩, _⟩ := r.path
  have len : (S.label v₀).length = k := hk.length v₀
  rw [show S.label v₀ = [1, 2] from l₀] at len
  cases len
  exact no_graph hk v₀ v₃ l₀ l₃

/-- G₃ about the root of G₂. -/
def three : Stage := two.grow a

/-- **A walk can step back in time.** In G₄ a path goes to depth 2 and then up again:
`[1,2,3] → [2,3,4] → [1,2,5] → [1,3,4]`. -/
theorem walk_steps_back : ∃ s s', Reach s ∧ Step s s' ∧
    s.lab = [1, 2, 5] ∧ s'.lab = [1, 3, 4] := by
  have pa : (two.G.at_ a).HasPath a 0 := .zero (G := Graph.at_ _ _) rfl
  -- the nodes of G₃ used here
  let r : three.G.V := two.top a
  let a₁ : three.G.V := node a a 0 pa (Or.inl rfl)
  let b₁ : three.G.V := node a b 0 pa (Or.inr ab)
  have ra : three.G.adj r a₁ := down (r := a) (two.top a) a₁ rfl pa (Or.inl rfl)
  have rb : three.G.adj r b₁ := down (r := a) (two.top a) b₁ rfl pa (Or.inr ab)
  have sym : ∀ {x y}, three.G.adj x y → three.G.adj y x := fun h =>
    (Hist.grow two_hist a).rooted.symm _ _ h
  have p0 : (three.G.at_ r).HasPath r 0 := .zero (G := Graph.at_ _ _) rfl
  have len1 : ∀ {x}, three.G.adj r x → x ≠ r → (three.G.at_ r).HasPath x 1 := fun h ne =>
    ⟨[r], .step (.start (G := Graph.at_ _ _) rfl) h (fun c => ne (List.mem_singleton.mp c)), rfl⟩
  have na : a₁ ≠ r := fun c => by
    have : (1 : Nat) = 0 := congrArg (fun z => z.val.2) c
    omega
  have nb : b₁ ≠ r := fun c => by
    have : (1 : Nat) = 0 := congrArg (fun z => z.val.2) c
    omega
  -- the nodes of G₄
  let x₀ : (three.grow r).G.V := three.top r
  let x₁ : (three.grow r).G.V := node r b₁ 0 p0 (Or.inr rb)
  let x₂ : (three.grow r).G.V := node b₁ r 1 (len1 rb nb) (Or.inr (sym rb))
  let x₃ : (three.grow r).G.V := node r a₁ 0 p0 (Or.inr ra)
  have e₁ : (three.grow r).G.adj x₀ x₁ := down (G := three.G) (r := r) _ _ rfl p0 (Or.inr rb)
  have e₂ : (three.grow r).G.adj x₁ x₂ :=
    down (G := three.G) (r := r) _ _ rfl (len1 rb nb) (Or.inr (sym rb))
  have e₃ : (three.grow r).G.adj x₂ x₃ :=
    Or.inr ⟨rfl, len1 ra na, Or.inr (sym ra)⟩
  have h4 : Hist 3 (three.grow r) := .grow (.grow two_hist a) r
  have ne : ∀ {x y : (three.grow r).G.V}, x.val.2 ≠ y.val.2 → x ≠ y := fun h c =>
    h (congrArg (fun z => z.val.2) c)
  have s₀ : Reach ⟨three.grow r, x₀, []⟩ := h4.reach_root
  have s₁ : Reach ⟨three.grow r, x₁, [x₀]⟩ := s₀.step (.walk e₁ (fun c =>
    ne (x := x₁) (y := x₀) (show (1 : Nat) ≠ 0 by omega) (List.mem_singleton.mp c)))
  have s₂ : Reach ⟨three.grow r, x₂, [x₁, x₀]⟩ := s₁.step (.walk e₂ (by
    simp only [List.mem_cons, List.not_mem_nil, or_false, not_or]
    exact ⟨ne (show (2 : Nat) ≠ 1 by omega), ne (show (2 : Nat) ≠ 0 by omega)⟩))
  refine ⟨_, _, s₂, .walk (S := three.grow r) (w := x₃) e₃ ?_, rfl, rfl⟩
  simp only [List.mem_cons, List.not_mem_nil, or_false, not_or]
  refine ⟨ne (show (1 : Nat) ≠ 2 by omega), fun c => ?_, ne (show (1 : Nat) ≠ 0 by omega)⟩
  have h : a₁ = b₁ := congrArg (fun z => z.val.1) c
  have : a = b := congrArg (fun z => z.val.1) h
  have : (0 : Nat) = 1 := congrArg (fun z => z.val.2) this
  omega

end Total
end Unfolding

#print axioms Unfolding.Total.reach_iff
#print axioms Unfolding.Total.arrow_iff
#print axioms Unfolding.Total.Edge.forward
#print axioms Unfolding.Total.labels_at_time
#print axioms Unfolding.Total.no_walk
#print axioms Unfolding.Total.walk_steps_back
