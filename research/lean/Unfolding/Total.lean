import Unfolding.Causal

/-!
The **total unfolding** of a single vertex (`docs/rule/total-unfolding.md`).

A walk starts at `[]` in G₁ and takes one move at a time, for ever. It runs along a graph G
from a node x, as a path of G, and records itself in H = U(G, x): it stands at the node
(end of the path, its length), so each step goes one row down H. It may repeat once. From
where it stands, and after a repeat only so, it jumps: G becomes H, x the node it stands on.
A node is named by its label, a list of times.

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

/-- Where a walk is: nowhere yet, at `[]`, or on the graph `S.G` from `x`, at the node `y`
of U(S.G, x). `past` are the nodes of its path before the one under `y`, the last first. -/
inductive State
  | start
  | on (S : Stage) (x : S.G.V) (y : (S.G.grow x).V) (past : List S.G.V)

def State.lab : State → List Nat
  | .start => []
  | .on S x y _ => (S.grow x).label y

/-- One move: the jump onto G₁, a step one row down, or a jump. -/
inductive Step : State → State → Prop
  | first : Step .start (.on .point () (Stage.point.top ()) [])
  | walk {S : Stage} {x : S.G.V} {y y' : (S.G.grow x).V} {past} :
      (y.val.1 :: past).Nodup → S.G.Next y.val.1 y'.val.1 → y'.val.2 = y.val.2 + 1 →
      Step (.on S x y past) (.on S x y' (y.val.1 :: past))
  | jump {S : Stage} {x : S.G.V} {y : (S.G.grow x).V} {past} :
      Step (.on S x y past) (.on (S.grow x) y ((S.grow x).top y) [])

/-- Some walk is in state `s`. -/
inductive Reach : State → Prop
  | start : Reach .start
  | step {s s'} : Reach s → Step s s' → Reach s'

/-- No walk has to stop: a jump is always open. -/
theorem Step.exists : ∀ s : State, ∃ s', Step s s'
  | .start => ⟨_, .first⟩
  | .on .. => ⟨_, .jump⟩

/-- A jump adds one entry, one more than the time of the node left. -/
theorem jump_lab (S : Stage) (v : S.G.V) :
    (S.grow v).label (S.top v) = S.label v ++ [time (S.label v) + 1] := rfl

/-- **Every move takes one tick**, so no walk goes back up. -/
theorem Step.tick {s s'} (a : Step s s') : time s'.lab = time s.lab + 1 := by
  cases a with
  | first => rfl
  | walk _ _ d =>
    simp only [State.lab, Stage.grow, time_snoc, d]
    omega
  | jump => exact (congrArg time (jump_lab _ _)).trans (time_snoc _ _)

/-! ### Which states the walks are in -/

/-- A walk on G from x: a path of G from x, then at most one repeat. -/
def Walked {G : Graph} (x : G.V) (y : (G.grow x).V) (past : List G.V) : Prop :=
  (past = [] ∧ y.val = (x, 0)) ∨
  ∃ u l, past = u :: l ∧ (G.at_ x).IsPath (u :: l) ∧ y.val.2 = l.length + 1 ∧ G.Next u y.val.1

/-- Up to its first repeat, a walk is a path of G of the length of its row. -/
theorem Walked.path {G : Graph} {x y past} (h : Walked (G := G) x y past)
    (nd : (y.val.1 :: past).Nodup) :
    (G.at_ x).IsPath (y.val.1 :: past) ∧ past.length = y.val.2 := by
  rcases h with ⟨rfl, e⟩ | ⟨u, l, rfl, p, len, n⟩
  · rw [e]; exact ⟨.start rfl, rfl⟩
  · have new : y.val.1 ∉ u :: l := (List.nodup_cons.mp nd).1
    have adj : G.adj u y.val.1 := n.resolve_left fun c => new (c ▸ List.mem_cons_self)
    exact ⟨.step p adj new, len.symm⟩

/-- A path of G ends at a node of U(G, x). -/
theorem node_of_path {G : Graph} {x u : G.V} {l} (p : (G.at_ x).IsPath (u :: l)) :
    (G.at_ x).Node u l.length := by
  cases p with
  | start s => exact Or.inl ⟨rfl, s⟩
  | step q adj _ => exact Or.inr ⟨_, _, rfl, ⟨_, q, rfl⟩, Or.inr adj⟩

/-- **From the root, straight down a path**: a walk that has jumped to the root of U(G, x)
can take any path of G from x. -/
theorem straight_down {S : Stage} {x : S.G.V} (root : Reach (.on S x (S.top x) [])) {l}
    (p : (S.G.at_ x).IsPath l) :
    ∀ u l' (y : (S.G.grow x).V), l = u :: l' → y.val = (u, l'.length) → Reach (.on S x y l') := by
  induction p with
  | @start v s =>
    intro u l' y e ey
    cases e
    cases s
    have : y = S.top _ := Subtype.ext ey
    rw [this]; exact root
  | @step v w l p adj new ih =>
    intro u l' y e ey
    cases e
    let parent : (S.G.grow x).V := ⟨(v, l.length), node_of_path p⟩
    refine (ih v l parent rfl rfl).step (.walk p.nodup ?_ ?_)
    · rw [ey]; exact Or.inr adj
    · rw [ey]; rfl

/-- So a walk can stand on every node of U(G, x). -/
theorem reach_node {S : Stage} {x : S.G.V} (root : Reach (.on S x (S.top x) []))
    (y : (S.G.grow x).V) : ∃ past, Reach (.on S x y past) := by
  rcases y.property with ⟨d, (s : y.val.1 = x)⟩ | ⟨u, m, d, ⟨l, p, len⟩, n⟩
  · have : y = S.top x := Subtype.ext (Prod.ext s d)
    exact ⟨[], this ▸ root⟩
  · let parent : (S.G.grow x).V := ⟨(u, l.length), node_of_path p⟩
    have h := straight_down root p u l parent rfl rfl
    exact ⟨_, h.step (.walk p.nodup n (by rw [d, ← len]))⟩

/-- **A walk can stand on any node of any graph of a history and jump from there.** -/
theorem Hist.jump_at {k S} (h : Hist k S) :
    ∀ v, ∃ s, Reach s ∧ s.lab = S.label v ∧ Step s (.on S v (S.top v) []) := by
  induction h with
  | point => intro _; exact ⟨_, .start, rfl, .first⟩
  | @grow k S _ r ih =>
    intro v
    obtain ⟨s, hs, _, a⟩ := ih r
    obtain ⟨past, hv⟩ := reach_node (hs.step a) v
    exact ⟨_, hv, rfl, .jump⟩

theorem Hist.reach_root {k S} (h : Hist k S) (r : S.G.V) : Reach (.on S r (S.top r) []) :=
  let ⟨_, hs, _, a⟩ := h.jump_at r
  hs.step a

/-- A walk on the move runs along a graph of some history, and is a walk of it. -/
theorem Reach.walked {S x y past} (h : Reach (.on S x y past)) :
    (∃ k, Hist k S) ∧ Walked x y past := by
  suffices all : ∀ s, Reach s → ∀ S x y past, s = .on S x y past →
      (∃ k, Hist k S) ∧ Walked x y past from all _ h _ _ _ _ rfl
  intro s h
  induction h with
  | start => intro _ _ _ _ e; cases e
  | step _ a ih =>
    intro S x y past e
    cases a with
    | first => cases e; exact ⟨⟨0, .point⟩, Or.inl ⟨rfl, rfl⟩⟩
    | walk nd n d =>
      cases e
      obtain ⟨hk, w⟩ := ih _ _ _ _ rfl
      obtain ⟨p, len⟩ := w.path nd
      exact ⟨hk, Or.inr ⟨_, _, rfl, p, by omega, n⟩⟩
    | jump =>
      cases e
      obtain ⟨⟨k, hk⟩, _⟩ := ih _ _ _ _ rfl
      exact ⟨⟨_, .grow hk _⟩, Or.inl ⟨rfl, rfl⟩⟩

/-- **The walks are exactly the paths and lassos from the roots of the graphs of all
histories.** So each history's graph U(G, x) records the walks on G from x. -/
theorem reach_iff (S : Stage) (x : S.G.V) (y : (S.G.grow x).V) (past : List S.G.V) :
    Reach (.on S x y past) ↔ (∃ k, Hist k S) ∧ Walked x y past := by
  refine ⟨Reach.walked, fun ⟨⟨k, hk⟩, w⟩ => ?_⟩
  rcases w with ⟨rfl, e⟩ | ⟨u, l, rfl, p, len, n⟩
  · have : y = S.top x := Subtype.ext e
    exact this ▸ hk.reach_root x
  · let parent : (S.G.grow x).V := ⟨(u, l.length), node_of_path p⟩
    have h := straight_down (hk.reach_root x) p u l parent rfl rfl
    exact h.step (.walk p.nodup n len)

/-- Every state of a walk lies on an infinite walk. -/
theorem Reach.infinite {s} (h : Reach s) :
    ∃ (w : Nat → State) (n : Nat), w 0 = .start ∧ (∀ i, Step (w i) (w (i + 1))) ∧ w n = s := by
  let next : State → State
    | .start => .on .point () (Stage.point.top ()) []
    | .on S x y _ => .on (S.grow x) y ((S.grow x).top y) []
  have go : ∀ s, Step s (next s)
    | .start => .first
    | .on .. => .jump
  induction h with
  | start =>
    let w : Nat → State := fun n => Nat.rec .start (fun _ s => next s) n
    exact ⟨w, 0, rfl, fun _ => go _, rfl⟩
  | @step s s' _ a ih =>
    obtain ⟨w, n, w0, steps, wn⟩ := ih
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
      exact go _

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

/-- The two ends of an edge are one tick apart. -/
theorem Hist.tick {k S} (h : Hist k S) {x y} (a : S.G.adj x y) :
    Tick (time (S.label x)) (time (S.label y)) := by
  obtain ⟨j, _, after⟩ := h.signature x y a
  have := after (max j k)  (Nat.le_max_left _ _)
  rwa [entry_of_length_le (by rw [h.length]; omega),
    entry_of_length_le (by rw [h.length]; omega)] at this

/-- A node of U(G, r) reached by one step from the end of a path. -/
theorem down {G : Graph} {r : G.V} (x y : (G.grow r).V) (e : y.val.2 = x.val.2 + 1)
    (p : (G.at_ r).HasPath x.val.1 x.val.2) (n : (G.at_ r).Next x.val.1 y.val.1) :
    (G.grow r).adj x y := Or.inl ⟨e, p, n⟩

/-- A step of a walk is an edge of the graph U(G, x) that records it. -/
theorem Reach.edge {S x y y' past} (h : Reach (.on S x y past)) (nd : (y.val.1 :: past).Nodup)
    (n : S.G.Next y.val.1 y'.val.1) (d : y'.val.2 = y.val.2 + 1) : (S.G.grow x).adj y y' := by
  obtain ⟨p, len⟩ := h.walked.2.path nd
  exact down _ _ d ⟨_, p, len⟩ n

/-- Every move of every walk carries a signature. -/
theorem Step.signature {s s'} (h : Reach s) (a : Step s s') : Signature s.lab s'.lab := by
  have jump : ∀ {k S} (_ : Hist k S) (v : S.G.V),
      Signature (S.label v) ((S.grow v).label (S.top v)) := fun {k _} hk v =>
    have j := jump_signature hk v
    ⟨k, j.1, fun i hi => Or.inl (j.2 i hi)⟩
  cases a with
  | first => exact jump .point ()
  | walk nd n d =>
    obtain ⟨k, hk⟩ := h.walked.1
    exact (Hist.grow hk _).signature _ _ (h.edge nd n d)
  | jump =>
    obtain ⟨k, hk⟩ := h.walked.1
    exact jump (.grow hk _) _

/-! ## Ticks and times -/

/-- Some walk is in state `s` after `n` moves. -/
inductive After : Nat → State → Prop
  | start : After 0 .start
  | step {n s s'} : After n s → Step s s' → After (n + 1) s'

theorem After.reach {n s} : After n s → Reach s
  | .start => .start
  | .step h a => .step h.reach a

/-- **The time of a label is the number of moves taken.** -/
theorem After.time {n s} (h : After n s) : time s.lab = n := by
  induction h with
  | start => rfl
  | step _ a ih => rw [a.tick, ih]

/-! ## The walks merged by label -/

/-- `l` is a node of the merge: some walk of the total unfolding is at label `l`. -/
def Label (l : List Nat) : Prop := ∃ s, Reach s ∧ s.lab = l

/-- `a → b` is an arrow of the merge: some walk moves from `a` to `b`. -/
def Arrow (a b : List Nat) : Prop :=
  ∃ s s', Reach s ∧ Step s s' ∧ s.lab = a ∧ s'.lab = b

/-- **The labels of length k are the nodes of the graphs G_{k+1} of all histories.** -/
theorem label_iff (l : List Nat) : Label l ↔ ∃ k S, Hist k S ∧ ∃ v, S.label v = l := by
  constructor
  · rintro ⟨s, h, e⟩
    cases s with
    | start => exact ⟨0, _, .point, (), e⟩
    | on S x y past =>
      obtain ⟨k, hk⟩ := h.walked.1
      exact ⟨_, _, .grow hk x, y, e⟩
  · rintro ⟨k, S, h, v, e⟩
    obtain ⟨s, hs, l, _⟩ := h.jump_at v
    exact ⟨s, hs, l.trans e⟩

/-- The edges of all the graphs of all histories, pointed forward in time, and the jumps. -/
def Edge (a b : List Nat) : Prop :=
  (∃ k S, Hist k S ∧ ∃ x y, S.G.adj x y ∧ S.label x = a ∧ S.label y = b ∧
    time b = time a + 1) ∨
  (∃ k S, Hist k S ∧ ∃ v, S.label v = a ∧ b = a ++ [time a + 1])

/-- **The arrows are those edges**, and nothing else. -/
theorem arrow_iff (a b : List Nat) : Arrow a b ↔ Edge a b := by
  constructor
  · rintro ⟨s, s', h, st, rfl, rfl⟩
    have t := st.tick
    cases st with
    | first => exact Or.inr ⟨0, _, .point, (), rfl, rfl⟩
    | walk nd n d =>
      obtain ⟨k, hk⟩ := h.walked.1
      exact Or.inl ⟨_, _, .grow hk _, _, _, h.edge nd n d, rfl, rfl, t⟩
    | jump =>
      obtain ⟨k, hk⟩ := h.walked.1
      exact Or.inr ⟨_, _, .grow hk _, _, rfl, jump_lab _ _⟩
  · rintro (⟨k, S, h, x, y, adj, ea, eb, t⟩ | ⟨k, S, h, v, ea, eb⟩)
    · cases h with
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
        obtain ⟨d, ⟨l, p, len⟩, n⟩ := d
        have hx := straight_down (h.reach_root r) p x.val.1 l x rfl (Prod.ext rfl len.symm)
        exact ⟨_, _, hx, .walk (y' := y) p.nodup n d, ea, eb⟩
    · obtain ⟨s, hs, l, st⟩ := h.jump_at v
      refine ⟨s, _, hs, st, l.trans ea, ?_⟩
      rw [eb, ← ea]; rfl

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

/-! ## The merge has paths that no walk takes -/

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

/-- A move that does not lengthen the label is a step on the same graph. -/
theorem Step.stays {s s' : State} (a : Step s s') (len : s'.lab.length = s.lab.length) :
    ∃ S x y y' past, s = .on S x y past ∧ s' = .on S x y' (y.val.1 :: past) := by
  cases a with
  | first => simp [State.lab, Stage.point, Stage.grow] at len
  | walk => exact ⟨_, _, _, _, _, rfl, rfl⟩
  | @jump S x y past =>
    have e := congrArg List.length (jump_lab (S.grow x) y)
    rw [List.length_append] at e
    exact absurd (e.symm.trans len) (Nat.succ_ne_self _)

/-- but no walk takes it. -/
theorem no_walk {s₀ s₁ s₂ s₃ : State} (r : Reach s₀) (e₁ : Step s₀ s₁) (e₂ : Step s₁ s₂)
    (e₃ : Step s₂ s₃) (l₀ : s₀.lab = [1, 2]) (l₁ : s₁.lab = [2, 3]) (l₂ : s₂.lab = [1, 4])
    (l₃ : s₃.lab = [1, 5]) : False := by
  obtain ⟨S, x, y₀, y₁, p, rfl, rfl⟩ := e₁.stays (by rw [l₀, l₁]; rfl)
  obtain ⟨_, _, _, y₂, _, h, rfl⟩ := e₂.stays (by rw [l₁, l₂]; rfl)
  cases h
  obtain ⟨_, _, _, y₃, _, h, rfl⟩ := e₃.stays (by rw [l₂, l₃]; rfl)
  cases h
  obtain ⟨k, hk⟩ := r.walked.1
  have hk' := Hist.grow hk x
  have len : ((S.grow x).label y₀).length = k + 1 := hk'.length y₀
  rw [show (S.grow x).label y₀ = [1, 2] from l₀] at len
  cases len
  exact no_graph hk' y₀ y₃ l₀ l₃

end Total
end Unfolding

#print axioms Unfolding.Total.reach_iff
#print axioms Unfolding.Total.arrow_iff
#print axioms Unfolding.Total.label_iff
#print axioms Unfolding.Total.Step.tick
#print axioms Unfolding.Total.labels_at_time
#print axioms Unfolding.Total.no_walk
