import Unfolding.Total
import Std.Data.HashMap

/-!
The **even-choice walker** of `mojo/unfolding/lazy.mojo`, as a program, and the proof that
its open moves are the moves of the rule (`Total.Step`), each once.

The program follows the Mojo code function by function, with its node ids, interning
tables and memos:

| Mojo | here |
| --- | --- |
| `_Level`, `Walker.levels` | `Level`, `Store` (the root a graph was unfolded about sits in the level above it) |
| `_node` | `add` |
| `_apart` | `apart` |
| `neighbours` | `nearStep`, `nbLoop` |
| `has_path` | `pathStep` |
| `_search` | `search`, `anyNew` |
| `Walker`, `moves`, `take`, `label` | `Walker`, `Walker.moves`, `Walker.take`, `Walker.label` |

`Walker.path` is kept newest first; Mojo appends at the end. Numbers are `Nat`; Mojo's are
64-bit `Int`.

The result is `exact_moves`; `run_exact` and `run_complete` say which states are reached.
-/

namespace Unfolding
namespace Walking
open Graph Total

/-! ## The program -/

/-- What a walk has found out about one of its graphs, `U(G, root)`. -/
structure Level where
  /-- The node of the graph before that this one was unfolded about. -/
  root : Nat
  /-- Memo of paths of the graph before, from `root`. -/
  path : Std.HashMap Nat Bool
  /-- Each node's node in the graph before. -/
  below : Array Nat
  time : Array Nat
  index : Std.HashMap Nat Nat
  /-- Memo of neighbours. -/
  near : Std.HashMap Nat (List Nat)

/-- The graphs after G₁, which has one node and nothing to remember. -/
def Store : Nat → Type
  | 0 => Unit
  | k + 1 => Store k × Level

def size : (k : Nat) → Store k → Nat
  | 0, _ => 1
  | _ + 1, s => s.2.below.size

def timeOf : (k : Nat) → Store k → Nat → Nat
  | 0, _, _ => 0
  | _ + 1, s, v => s.2.time.getD v 0

/-- A node's list of times. -/
def lab : (k : Nat) → Store k → Nat → List Nat
  | 0, _, _ => []
  | k + 1, s, v => lab k s.1 (s.2.below.getD v 0) ++ [s.2.time.getD v 0]

def dist (a b : Nat) : Nat := (a - b) + (b - a)

def apart : (k : Nat) → Store k → Nat → Nat → Nat
  | 0, _, _, _ => 0
  | k + 1, s, a, b =>
    if a = b then 0 else
      max (dist (s.2.time.getD a 0) (s.2.time.getD b 0))
        (apart k s.1 (s.2.below.getD a 0) (s.2.below.getD b 0))

/-- The packing of two numbers into a key. -/
def key (a b : Nat) : Nat := a * 2 ^ 32 + b

/-- The id of the node over `below` at `time`, made if new. -/
def add {k : Nat} (st : Store (k + 1)) (below time : Nat) : Store (k + 1) × Nat :=
  match st.2.index[key below time]? with
  | some i => (st, i)
  | none =>
    ((st.1, { st.2 with
        index := st.2.index.insert (key below time) st.2.below.size
        below := st.2.below.push below
        time := st.2.time.push time }),
      st.2.below.size)

/-- The neighbour and path queries of the graph of a `Store k`. -/
abbrev Near (k : Nat) := Nat → Store k → Store k × List Nat
/-- `target`, `d`: a path of `d` steps of the graph below the level on top, from its root. -/
abbrev Has (k : Nat) := Nat → Nat → Store (k + 1) → Store (k + 1) × Bool

def nbLoop {k : Nat} (hp : Has k) (up : Bool) (s d : Nat) :
    List Nat → Store (k + 1) → Store (k + 1) × List Nat
  | [], st => (st, [])
  | w :: ws, st =>
    let a := if up then
        let r := add st w (s + 1)
        (r.1, [r.2])
      else (st, [])
    let b := if 1 ≤ d then
        let q := hp w (d - 1) a.1
        if q.2 then
          let r := add q.1 w (s - 1)
          (r.1, [r.2])
        else (q.1, [])
      else (a.1, [])
    let c := nbLoop hp up s d ws b.1
    (c.1, a.2 ++ b.2 ++ c.2)

def nearStep {k : Nat} (nb : Near k) (hp : Has k) : Near (k + 1) := fun v st =>
  match st.2.near[v]? with
  | some out => (st, out)
  | none =>
    let u := st.2.below.getD v 0
    let s := st.2.time.getD v 0
    let d := s - timeOf k st.1 st.2.root - 1
    let low := nb u st.1
    let up := hp u d (low.1, st.2)
    let r := nbLoop hp up.2 s d (low.2 ++ [u]) up.1
    ((r.1.1, { r.1.2 with near := r.1.2.near.insert v r.2 }), r.2)

/-- `any(f w for w in ws if w not in past)`, stopping at the first hit. -/
def anyNew {σ : Type} (f : Nat → σ → σ × Bool) (past : List Nat) : List Nat → σ → σ × Bool
  | [], st => (st, false)
  | w :: ws, st =>
    if w ∈ past then anyNew f past ws st
    else
      let r := f w st
      if r.2 then (r.1, true) else anyNew f past ws r.1

def search {k : Nat} (nb : Near k) (target : Nat) :
    Nat → Nat → List Nat → Store k → Store k × Bool
  | 0, v, _, st => (st, v == target)
  | left + 1, v, past, st =>
    if v = target ∨ left + 1 < apart k st v target then (st, false)
    else
      let n := nb v st
      anyNew (fun w st => search nb target left w (v :: past) st) (v :: past) n.2 n.1

def pathStep {k : Nat} (nb : Near (k + 1)) : Has (k + 1) := fun target d st =>
  let root := st.2.root
  let tt := timeOf (k + 1) st.1 target
  let tr := timeOf (k + 1) st.1 root
  let gap := dist tt tr
  let top := timeOf k st.1.1 st.1.2.root + 1
  if d < gap ∨ (d - gap) % 2 ≠ 0 then (st, false)
  else if tr = top ∧ d = tt - top then (st, true)
  else if d < apart (k + 1) st.1 root target then (st, false)
  else match st.2.path[key target d]? with
    | some b => (st, b)
    | none =>
      let r := search nb target d root [] st.1
      ((r.1, { st.2 with path := st.2.path.insert (key target d) r.2 }), r.2)

structure Ops (k : Nat) where
  near : Near k
  has : Has k

def ops : (k : Nat) → Ops k
  | 0 => ⟨fun _ st => (st, []), fun _ d st => (st, d == 0)⟩
  | k + 1 =>
    let nb := nearStep (ops k).near (ops k).has
    ⟨nb, pathStep nb⟩

structure Walker where
  k : Nat
  store : Store k
  /-- Nodes of the last graph, the one stood on first. -/
  path : List Nat
  repeated : Bool
  time : Nat

def Walker.init : Walker := ⟨0, (), [], false, 0⟩

def Walker.moves (w : Walker) : Walker × List Nat :=
  match w.path with
  | [] => (w, [])
  | v :: _ =>
    if w.repeated then (w, [])
    else
      let n := (ops w.k).near v w.store
      ({ w with store := n.1 }, n.2 ++ [v])

/-- A fresh graph, with the one node over `v` at time `t`. -/
def fresh (root v t : Nat) : Level :=
  ⟨root, ∅, #[v], #[t], (∅ : Std.HashMap Nat Nat).insert (key v t) 0, ∅⟩

def Walker.take (w : Walker) (opened : List Nat) (i : Nat) : Walker :=
  match opened[i]? with
  | some v => { w with path := v :: w.path, repeated := decide (v ∈ w.path), time := w.time + 1 }
  | none =>
    match w.path with
    | [] => { w with path := [0], time := w.time + 1 }
    | v :: l =>
      ⟨w.k + 1, (w.store, fresh ((v :: l).getLast (by simp)) v w.time), [0], false, w.time + 1⟩

def Walker.label (w : Walker) : List Nat :=
  match w.path with
  | [] => []
  | v :: _ => lab w.k w.store v ++ [w.time]

/-! ## The rule's side -/

/-- A path that goes on from `v` for `n` steps to `t`, new at every step. -/
inductive Onward (G : Graph) : List G.V → G.V → G.V → Nat → Prop
  | here {past v} : Onward G past v v 0
  | step {past v w t n} : G.adj v w → w ∉ v :: past → Onward G (v :: past) w t n →
      Onward G past v t (n + 1)

theorem Onward.path {G : Graph} {r : G.V} {past v t n} (o : Onward G past v t n)
    (p : (G.at_ r).IsPath (v :: past)) :
    ∃ l, (G.at_ r).IsPath (t :: l) ∧ l.length = past.length + n := by
  induction o with
  | here => exact ⟨_, p, rfl⟩
  | step a new _ ih =>
    obtain ⟨l, q, len⟩ := ih (.step p a new)
    exact ⟨l, q, by simp at len; omega⟩

theorem Onward.of_path {G : Graph} {r : G.V} {l} (p : (G.at_ r).IsPath l) :
    ∀ u past t n, l = u :: past → Onward G past u t n → Onward G [] r t (past.length + n) := by
  induction p with
  | start s =>
    intro u past t n e o
    cases e; cases s
    show Onward G [] _ t (0 + n)
    rw [Nat.zero_add]; exact o
  | @step u w l p a new ih =>
    intro x past t n e o
    cases e
    have := ih u l t (n + 1) rfl (.step a new o)
    rwa [show (u :: l).length + n = l.length + (n + 1) by simp; omega]

theorem hasPath_iff_onward {G : Graph} {r t : G.V} {d} :
    (G.at_ r).HasPath t d ↔ Onward G [] r t d := by
  constructor
  · rintro ⟨l, p, rfl⟩
    have := Onward.of_path p t l t 0 rfl .here
    simpa using this
  · intro o
    obtain ⟨l, p, len⟩ := o.path (r := r) (.start rfl)
    exact ⟨l, p, by simpa using len⟩

/-- A path that goes on does not end where it has been. -/
theorem Onward.new {G : Graph} {past v t n} (o : Onward G past v t n) (h : 0 < n) :
    t ∉ v :: past := by
  induction o with
  | here => omega
  | @step past v w t n _ new o ih =>
    cases n with
    | zero => cases o; exact new
    | succ n => exact fun c => ih (by omega) (List.mem_cons_of_mem _ c)

/-- One step moves every entry of a label by at most one. -/
theorem near_entry {k S} (h : Hist k S) {x y} (a : S.G.adj x y) (i : Nat) :
    dist (entry (S.label x) i) (entry (S.label y) i) ≤ 1 := by
  obtain ⟨j, before, after⟩ := h.signature x y a
  unfold dist
  by_cases c : i < j
  · rw [before i c]; omega
  · rcases after i (by omega) with e | e <;> omega

theorem Onward.entries {k S} (h : Hist k S) {past v t n} (o : Onward S.G past v t n) (i : Nat) :
    dist (entry (S.label v) i) (entry (S.label t) i) ≤ n := by
  induction o with
  | here => simp [dist]
  | step a _ _ ih =>
    have := near_entry h a i
    unfold dist at *
    omega

/-- One step moves the time by exactly one. -/
theorem Onward.parity {k S} (h : Hist k S) {past v t n} (o : Onward S.G past v t n) :
    dist (time (S.label t)) (time (S.label v)) ≤ n ∧
      (n - dist (time (S.label t)) (time (S.label v))) % 2 = 0 := by
  induction o with
  | here => simp [dist]
  | step a _ _ ih =>
    have := h.tick a
    unfold Tick at this
    unfold dist at *
    omega

/-- From the root of U(G, r), a path of the length of its row ends at every node. -/
theorem from_top (S : Stage) (r : S.G.V) (x : (S.G.grow r).V) :
    ((S.G.grow r).at_ (S.top r)).HasPath x x.val.2 := by
  have go : ∀ l, (S.G.at_ r).IsPath l → ∀ u l', l = u :: l' →
      ∀ x : (S.G.grow r).V, x.val = (u, l'.length) →
      ∃ p, ((S.G.grow r).at_ (S.top r)).IsPath (x :: p) ∧ p.length = l'.length ∧
        ∀ z ∈ x :: p, z.val.2 ≤ l'.length := by
    intro l h
    induction h with
    | start s =>
      intro u l' e x ex
      cases e; cases s
      have : x = S.top _ := Subtype.ext ex
      subst this
      refine ⟨[], .start rfl, rfl, fun z hz => ?_⟩
      rw [List.mem_singleton.mp hz]
      exact Nat.zero_le _
    | @step v w l p a new ih =>
      intro u l' e x ex
      cases e
      let parent : (S.G.grow r).V := ⟨(v, l.length), node_of_path p⟩
      obtain ⟨q, hq, len, le⟩ := ih v l rfl parent rfl
      have adj : (S.G.grow r).adj parent x := by
        refine Or.inl ⟨by rw [ex]; rfl, ⟨l, p, rfl⟩, ?_⟩
        rw [ex]; exact Or.inr a
      refine ⟨parent :: q, .step hq adj ?_, congrArg (· + 1) len, ?_⟩
      · intro c
        have := le x c
        rw [ex] at this
        simp at this
        omega
      · intro z hz
        rcases List.mem_cons.mp hz with rfl | hz
        · rw [ex]; simp
        · have := le z hz; simp; omega
  rcases x.property with ⟨d, (s : x.val.1 = r)⟩ | ⟨u, m, d, ⟨l, p, len⟩, n⟩
  · have : x = S.top r := Subtype.ext (Prod.ext s d)
    subst this
    exact .zero (G := Graph.at_ _ _) rfl
  · let parent : (S.G.grow r).V := ⟨(u, m), HasPath.node ⟨l, p, len⟩⟩
    obtain ⟨q, hq, ql, le⟩ := go _ p u l rfl parent (show (u, m) = (u, l.length) by rw [len])
    have adj : (S.G.grow r).adj parent x := Or.inl ⟨d, ⟨l, p, len⟩, n⟩
    refine ⟨parent :: q, .step hq adj ?_, by show q.length + 1 = x.val.2; omega⟩
    intro c
    have := le x c
    omega

/-- A node is later than the node below it. -/
theorem below_earlier {k S} (h : Hist k S) (r : S.G.V) (x : (S.G.grow r).V) :
    time (S.label x.val.1) < time (S.label r) + 1 + x.val.2 := by
  obtain ⟨T, e⟩ := h.traced
  have go : ∀ (u : S.G.V) n, T.time u < T.time r + n → time (S.label u) < time (S.label r) + n :=
    fun u n h => by rw [e, e] at h; exact h
  have l : T.time x.val.1 < T.time r + 1 + x.val.2 := T.later r x
  rw [Nat.add_assoc] at l ⊢
  exact go _ _ l

theorem grow_label (S : Stage) (r : S.G.V) (x : (S.G.grow r).V) :
    (S.grow r).label x = S.label x.val.1 ++ [time (S.label r) + 1 + x.val.2] := rfl

/-- The edges of U(G, r) over a symmetric graph: one row up or down, over equal or joined
nodes, along a path to the upper end. -/
theorem grow_adj {G : Graph} (s : Symm G) (r : G.V) (x y : (G.grow r).V) :
    (G.grow r).adj x y ↔ G.Next x.val.1 y.val.1 ∧
      ((y.val.2 = x.val.2 + 1 ∧ (G.at_ r).HasPath x.val.1 x.val.2) ∨
        (x.val.2 = y.val.2 + 1 ∧ (G.at_ r).HasPath y.val.1 y.val.2)) := by
  have flip : ∀ u v : G.V, G.Next u v → G.Next v u := fun u v h =>
    h.elim (fun e => Or.inl e.symm) (fun a => Or.inr (s _ _ a))
  constructor
  · rintro (⟨e, p, n⟩ | ⟨e, p, n⟩)
    · exact ⟨n, Or.inl ⟨e, p⟩⟩
    · exact ⟨flip _ _ n, Or.inr ⟨e, p⟩⟩
  · rintro ⟨n, ⟨e, p⟩ | ⟨e, p⟩⟩
    · exact Or.inl ⟨e, p, n⟩
    · exact Or.inr ⟨e, p, flip _ _ n⟩

/-! ## What the tables must hold -/

/-- `out` lists the neighbours of node `v`, by id, each once. -/
def NbrOK (S : Stage) (f : Nat → List Nat) (n v : Nat) (out : List Nat) : Prop :=
  (∀ w ∈ out, w < n) ∧ out.Nodup ∧
    ∀ x, S.label x = f v → ∀ y, S.G.adj x y ↔ ∃ w ∈ out, f w = S.label y

/-- `b` says whether a path of `d` steps from `r` ends at the node labelled `l`. -/
def PathOK (S : Stage) (r : S.G.V) (l : List Nat) (d : Nat) (b : Bool) : Prop :=
  ∀ x, S.label x = l → (b = true ↔ (S.G.at_ r).HasPath x d)

structure LevelOK {k : Nat} (s : Store k) (S : Stage) (r : S.G.V) (lv : Level) : Prop where
  root_lt : lv.root < size k s
  root_lab : lab k s lv.root = S.label r
  sizes : lv.time.size = lv.below.size
  node : ∀ i, i < lv.below.size → lv.below.getD i 0 < size k s ∧
    time (S.label r) + 1 ≤ lv.time.getD i 0 ∧
    ∃ x, (S.grow r).label x = lab (k + 1) (s, lv) i
  found : ∀ b t i, t < 2 ^ 32 → lv.index[key b t]? = some i →
    i < lv.below.size ∧ lv.below.getD i 0 = b ∧ lv.time.getD i 0 = t
  indexed : ∀ i, i < lv.below.size → lv.time.getD i 0 < 2 ^ 32 ∧
    lv.index[key (lv.below.getD i 0) (lv.time.getD i 0)]? = some i
  near : ∀ v out, lv.near[v]? = some out → v < lv.below.size ∧
    NbrOK (S.grow r) (lab (k + 1) (s, lv)) lv.below.size v out
  memo : ∀ t d b, d < 2 ^ 32 → lv.path[key t d]? = some b →
    t < size k s ∧ PathOK S r (lab k s t) d b

/-- The store holds graphs of the history that ends in `S`. -/
def Rep : (k : Nat) → Store k → Stage → Prop
  | 0, _, S => S = .point
  | k + 1, s, S => ∃ (S' : Stage) (r : S'.G.V), S = S'.grow r ∧ Rep k s.1 S' ∧ LevelOK s.1 S' r s.2

theorem key_inj {a b c d : Nat} (hb : b < 2 ^ 32) (hd : d < 2 ^ 32) (e : key a b = key c d) :
    a = c ∧ b = d := by
  unfold key at e
  omega

theorem Rep.hist : ∀ {k s S}, Rep k s S → Hist k S
  | 0, _, _, h => h ▸ .point
  | _ + 1, _, _, ⟨_, r, e, rep, _⟩ => e ▸ .grow rep.hist r

theorem Rep.exists_node : ∀ {k s S}, Rep k s S → ∀ v, v < size k s → ∃ x, S.label x = lab k s v
  | 0, _, _, h, _, _ => by cases h; exact ⟨(), rfl⟩
  | _ + 1, _, _, ⟨_, _, e, _, ok⟩, v, hv => by
    subst e
    exact (ok.node v hv).2.2

theorem Rep.time_lab : ∀ {k s S}, Rep k s S → ∀ v, time (lab k s v) = timeOf k s v
  | 0, _, _, _, _ => rfl
  | _ + 1, _, _, _, _ => by simp [lab, timeOf]

/-- **An id is a label**: the interning tables give no label two ids. -/
theorem Rep.lab_inj : ∀ {k s S}, Rep k s S → ∀ v w, v < size k s → w < size k s →
    lab k s v = lab k s w → v = w
  | 0, _, _, _, v, w, hv, hw, _ => by simp [size] at hv hw; omega
  | k + 1, s, _, ⟨_, _, _, rep, ok⟩, v, w, hv, hw, e => by
    have e' := List.append_inj' e rfl
    have eb := rep.lab_inj _ _ (ok.node v hv).1 (ok.node w hw).1 e'.1
    have et : s.2.time.getD v 0 = s.2.time.getD w 0 := by simpa using e'.2
    have iv := (ok.indexed v hv).2
    have iw := (ok.indexed w hw).2
    rw [eb, et, iw] at iv
    exact (Option.some.inj iv).symm

/-! ### Growth of the tables -/

def Ext : (k : Nat) → Store k → Store k → Prop
  | 0, _, _ => True
  | k + 1, s, t => Ext k s.1 t.1 ∧ t.2.root = s.2.root ∧ s.2.below.size ≤ t.2.below.size ∧
      ∀ i, i < s.2.below.size →
        t.2.below.getD i 0 = s.2.below.getD i 0 ∧ t.2.time.getD i 0 = s.2.time.getD i 0

theorem Ext.refl : ∀ (k) (s : Store k), Ext k s s
  | 0, _ => trivial
  | k + 1, s => ⟨Ext.refl k s.1, rfl, Nat.le_refl _, fun _ _ => ⟨rfl, rfl⟩⟩

theorem Ext.trans : ∀ {k} {a b c : Store k}, Ext k a b → Ext k b c → Ext k a c
  | 0, _, _, _, _, _ => trivial
  | _ + 1, _, _, _, ⟨l, r, n, e⟩, ⟨l', r', n', e'⟩ =>
    ⟨l.trans l', r'.trans r, Nat.le_trans n n', fun i hi =>
      ⟨(e' i (by omega)).1.trans (e i hi).1, (e' i (by omega)).2.trans (e i hi).2⟩⟩

theorem Ext.size : ∀ {k} {s t : Store k}, Ext k s t → size k s ≤ size k t
  | 0, _, _, _ => Nat.le_refl _
  | _ + 1, _, _, h => h.2.2.1

theorem Ext.timeOf : ∀ {k} {s t : Store k}, Ext k s t → ∀ v, v < Walking.size k s →
    Walking.timeOf k t v = Walking.timeOf k s v
  | 0, _, _, _, _, _ => rfl
  | _ + 1, _, _, h, v, hv => (h.2.2.2 v hv).2

theorem Ext.lab : ∀ {k} {s t : Store k} {S}, Rep k s S → Ext k s t → ∀ v, v < Walking.size k s →
    Walking.lab k t v = Walking.lab k s v
  | 0, _, _, _, _, _, _, _ => rfl
  | k + 1, _, _, _, ⟨_, _, _, rep, ok⟩, h, v, hv => by
    simp only [Walking.lab]
    rw [(h.2.2.2 v hv).1, (h.2.2.2 v hv).2,
      Ext.lab rep h.1 _ (ok.node v hv).1]

theorem NbrOK.congr {S f g n m v out} (h : NbrOK S f n v out) (hv : v < n) (le : n ≤ m)
    (e : ∀ i, i < n → g i = f i) : NbrOK S g m v out := by
  obtain ⟨lt, nd, iff⟩ := h
  refine ⟨fun w hw => Nat.lt_of_lt_of_le (lt w hw) le, nd, fun x hx y => ?_⟩
  rw [iff x (hx.trans (e v hv)) y]
  constructor
  · rintro ⟨w, hw, c⟩
    exact ⟨w, hw, (e w (lt w hw)).trans c⟩
  · rintro ⟨w, hw, c⟩
    exact ⟨w, hw, (e w (lt w hw)).symm.trans c⟩

/-- A level stays right while the graphs before it grow. -/
theorem LevelOK.lower {k} {s t : Store k} {S r lv} (rep : Rep k s S) (h : Ext k s t)
    (ok : LevelOK s S r lv) : LevelOK t S r lv := by
  have same : ∀ i, i < lv.below.size → lab (k + 1) (t, lv) i = lab (k + 1) (s, lv) i := by
    intro i hi
    simp only [lab]
    rw [h.lab rep _ (ok.node i hi).1]
  refine
    { root_lt := Nat.lt_of_lt_of_le ok.root_lt h.size
      root_lab := by rw [h.lab rep _ ok.root_lt, ok.root_lab]
      sizes := ok.sizes
      node := fun i hi => ?_
      found := ok.found
      indexed := ok.indexed
      near := fun v out e => ?_
      memo := fun t' d b hd e => ?_ }
  · obtain ⟨b, tm, x, hx⟩ := ok.node i hi
    exact ⟨Nat.lt_of_lt_of_le b h.size, tm, x, hx.trans (same i hi).symm⟩
  · obtain ⟨hv, ok'⟩ := ok.near v out e
    exact ⟨hv, ok'.congr hv (Nat.le_refl _) same⟩
  · obtain ⟨c, p⟩ := ok.memo t' d b hd e
    exact ⟨Nat.lt_of_lt_of_le c h.size, by rw [h.lab rep _ c]; exact p⟩

/-! ## Making a node -/

theorem getD_push_lt {a : Array Nat} {x i : Nat} (h : i < a.size) :
    (a.push x).getD i 0 = a.getD i 0 := by
  simp [Array.getD_eq_getD_getElem?, Array.getElem?_push, Nat.ne_of_lt h]

theorem getD_push_eq {a : Array Nat} {x : Nat} : (a.push x).getD a.size 0 = x := by
  simp [Array.getD_eq_getD_getElem?]

theorem add_ok {k} {st : Store (k + 1)} {S r} (rep : Rep k st.1 S) (ok : LevelOK st.1 S r st.2)
    {w t : Nat} (hw : w < size k st.1) (low : time (S.label r) + 1 ≤ t) (high : t < 2 ^ 32)
    (node : ∃ x, (S.grow r).label x = lab k st.1 w ++ [t]) :
    Rep k (add st w t).1.1 S ∧ LevelOK (add st w t).1.1 S r (add st w t).1.2 ∧
      Ext (k + 1) st (add st w t).1 ∧ (add st w t).2 < size (k + 1) (add st w t).1 ∧
      lab (k + 1) (add st w t).1 (add st w t).2 = lab k (add st w t).1.1 w ++ [t] ∧
      (add st w t).1.1 = st.1 := by
  unfold add
  split
  · rename_i i hi
    obtain ⟨lt, hb, ht⟩ := ok.found w t i high hi
    refine ⟨rep, ok, Ext.refl _ _, lt, ?_, rfl⟩
    simp only [lab, hb, ht]
  · rename_i miss
    let lv' : Level := { st.2 with
      index := st.2.index.insert (key w t) st.2.below.size
      below := st.2.below.push w
      time := st.2.time.push t }
    have size' : lv'.below.size = st.2.below.size + 1 := by simp [lv']
    have old : ∀ i, i < st.2.below.size →
        lv'.below.getD i 0 = st.2.below.getD i 0 ∧ lv'.time.getD i 0 = st.2.time.getD i 0 :=
      fun i hi => ⟨getD_push_lt hi, getD_push_lt (by rw [ok.sizes]; exact hi)⟩
    have new : lv'.below.getD st.2.below.size 0 = w ∧ lv'.time.getD st.2.below.size 0 = t := by
      refine ⟨getD_push_eq, ?_⟩
      show (st.2.time.push t).getD st.2.below.size 0 = t
      rw [← ok.sizes]; exact getD_push_eq
    have same : ∀ i, i < st.2.below.size →
        lab (k + 1) (st.1, lv') i = lab (k + 1) (st.1, st.2) i := by
      intro i hi
      simp only [lab]
      rw [(old i hi).1, (old i hi).2]
    have newlab : lab (k + 1) (st.1, lv') st.2.below.size = lab k st.1 w ++ [t] := by
      simp only [lab]
      rw [new.1, new.2]
    have split : ∀ i, i < lv'.below.size → i < st.2.below.size ∨ i = st.2.below.size := by
      intro i hi; omega
    have ok' : LevelOK st.1 S r lv' :=
      { root_lt := ok.root_lt
        root_lab := ok.root_lab
        sizes := by simp [lv', ok.sizes]
        node := fun i hi => by
          rcases split i hi with c | rfl
          · obtain ⟨b, tm, x, hx⟩ := ok.node i c
            rw [(old i c).1, (old i c).2, same i c]
            exact ⟨b, tm, x, hx⟩
          · rw [new.1, new.2, newlab]
            exact ⟨hw, low, node⟩
        found := fun b t' i ht' e => by
          simp only [lv', Std.HashMap.getElem?_insert] at e
          split at e
          · rename_i same_key
            obtain ⟨rfl, rfl⟩ := key_inj high ht' (by simpa using same_key)
            cases e
            exact ⟨by omega, new.1, new.2⟩
          · obtain ⟨lt, hb, hs⟩ := ok.found b t' i ht' e
            exact ⟨by omega, (old i lt).1.trans hb, (old i lt).2.trans hs⟩
        indexed := fun i hi => by
          rcases split i hi with c | rfl
          · obtain ⟨tm, e⟩ := ok.indexed i c
            rw [(old i c).1, (old i c).2]
            refine ⟨tm, ?_⟩
            simp only [lv']
            generalize st.2.below.getD i 0 = bi at e tm ⊢
            generalize st.2.time.getD i 0 = ti at e tm ⊢
            rw [Std.HashMap.getElem?_insert]
            split
            · rename_i same_key
              obtain ⟨a, b⟩ := key_inj high tm (by simpa using same_key)
              rw [← a, ← b, miss] at e
              cases e
            · exact e
          · rw [new.1, new.2]
            refine ⟨high, ?_⟩
            simp [lv']
        near := fun v out e => by
          obtain ⟨hv, n⟩ := ok.near v out e
          exact ⟨by omega, n.congr hv (by omega) same⟩
        memo := ok.memo }
    exact ⟨rep, ok', ⟨Ext.refl _ _, rfl, by simp, old⟩,
      by show st.2.below.size < lv'.below.size; omega, newlab, rfl⟩

/-! ## The two queries -/

/-- A neighbour query is right on every graph of a history. `bound` keeps every time it
can meet below the width of the keys. -/
def NearSpec {k} (nb : Near k) : Prop :=
  ∀ (s : Store k) (S : Stage) (v bound : Nat), Rep k s S → v < size k s →
    timeOf k s v + 1 < bound → bound ≤ 2 ^ 32 →
    Rep k (nb v s).1 S ∧ Ext k s (nb v s).1 ∧
      NbrOK S (lab k (nb v s).1) (size k (nb v s).1) v (nb v s).2

def HasSpec {k} (hp : Has k) : Prop :=
  ∀ (st : Store (k + 1)) (S : Stage) (r : S.G.V) (target d bound : Nat),
    Rep k st.1 S → LevelOK st.1 S r st.2 → target < size k st.1 →
    timeOf k st.1 st.2.root + d < bound → bound ≤ 2 ^ 32 →
    Rep k (hp target d st).1.1 S ∧ LevelOK (hp target d st).1.1 S r (hp target d st).1.2 ∧
      Ext (k + 1) st (hp target d st).1 ∧
      PathOK S r (lab k (hp target d st).1.1 target) d (hp target d st).2

/-- What one node `w` of the closed neighbourhood gives: the node below and the node
above, each if a path reaches the upper end of the edge. -/
def given (l : List Nat) (up : Bool) (s d : Nat) (down : Bool) : List (List Nat) :=
  (if up then [l ++ [s + 1]] else []) ++ (if 1 ≤ d ∧ down = true then [l ++ [s - 1]] else [])

theorem nbLoop_ok {k} {hp : Has k} (spec : HasSpec hp) {S : Stage} {r : S.G.V}
    (up : Bool) (s d bound : Nat) (down : List Nat → Bool)
    (hs : s = time (S.label r) + 1 + d) (hb : s + 1 < bound) (hbound : bound ≤ 2 ^ 32)
    (downOK : ∀ x, 1 ≤ d → PathOK S r (S.label x) (d - 1) (down (S.label x))) :
    ∀ (ws : List Nat) (st : Store (k + 1)), Rep k st.1 S → LevelOK st.1 S r st.2 →
      (∀ w ∈ ws, w < size k st.1) →
      (up = true → ∀ w ∈ ws, ∀ x, S.label x = lab k st.1 w →
        ∃ y, (S.grow r).label y = lab k st.1 w ++ [s + 1]) →
      (1 ≤ d → ∀ w ∈ ws, ∀ x, S.label x = lab k st.1 w → down (S.label x) = true →
        ∃ y, (S.grow r).label y = lab k st.1 w ++ [s - 1]) →
      let res := nbLoop hp up s d ws st
      Rep k res.1.1 S ∧ LevelOK res.1.1 S r res.1.2 ∧ Ext (k + 1) st res.1 ∧
        (∀ i ∈ res.2, i < size (k + 1) res.1) ∧
        res.2.map (lab (k + 1) res.1) =
          ws.flatMap (fun w => given (lab k st.1 w) up s d (down (lab k st.1 w)))
  | [], st, rep, ok, _, _, _ => by
    exact ⟨rep, ok, Ext.refl _ _, by simp [nbLoop], by simp [nbLoop]⟩
  | w :: ws, st, rep, ok, lt, upNode, downNode => by
    have hw : w < size k st.1 := lt w List.mem_cons_self
    obtain ⟨x, hx⟩ := rep.exists_node w hw
    -- the node below
    have A : ∀ a, a = (if up then ((add st w (s + 1)).1, [(add st w (s + 1)).2]) else (st, [])) →
        Rep k a.1.1 S ∧ LevelOK a.1.1 S r a.1.2 ∧ Ext (k + 1) st a.1 ∧ a.1.1 = st.1 ∧
        (∀ i ∈ a.2, i < size (k + 1) a.1) ∧
        a.2.map (lab (k + 1) a.1) = (if up then [lab k st.1 w ++ [s + 1]] else []) := by
      intro a ha
      cases hu : up with
      | false =>
        rw [hu] at ha; subst ha
        exact ⟨rep, ok, Ext.refl _ _, rfl, by simp, by simp⟩
      | true =>
        rw [hu] at ha; subst ha
        obtain ⟨rep', ok', ext, ilt, ilab, same⟩ :=
          add_ok rep ok hw (t := s + 1) (by omega) (by omega) (upNode hu w List.mem_cons_self x hx)
        refine ⟨rep', ok', ext, same, by simpa using ilt, ?_⟩
        simp [ilab, same]
    generalize ha : (if up then ((add st w (s + 1)).1, [(add st w (s + 1)).2]) else (st, [])) = a
    obtain ⟨repA, okA, extA, sameA, ltA, mapA⟩ := A a ha.symm
    -- the node above
    have B : ∀ b, b = (if 1 ≤ d then
          if (hp w (d - 1) a.1).2 then
            ((add (hp w (d - 1) a.1).1 w (s - 1)).1, [(add (hp w (d - 1) a.1).1 w (s - 1)).2])
          else ((hp w (d - 1) a.1).1, [])
        else (a.1, [])) →
        Rep k b.1.1 S ∧ LevelOK b.1.1 S r b.1.2 ∧ Ext (k + 1) a.1 b.1 ∧
        (∀ i ∈ b.2, i < size (k + 1) b.1) ∧
        b.2.map (lab (k + 1) b.1) =
          (if 1 ≤ d ∧ down (lab k st.1 w) = true then [lab k st.1 w ++ [s - 1]] else []) := by
      intro b hb'
      by_cases hd : 1 ≤ d
      · rw [if_pos hd] at hb'
        have hwa : w < size k a.1.1 := by rw [sameA]; exact hw
        have root : timeOf k a.1.1 a.1.2.root = time (S.label r) := by
          rw [← repA.time_lab, okA.root_lab]
        obtain ⟨repQ, okQ, extQ, pathQ⟩ :=
          spec a.1 S r w (d - 1) bound repA okA hwa (by omega) hbound
        have labQ : lab k (hp w (d - 1) a.1).1.1 w = lab k st.1 w := by
          rw [extQ.1.lab repA _ hwa, sameA]
        have answer : (hp w (d - 1) a.1).2 = down (lab k st.1 w) := by
          rw [← hx]
          apply Bool.eq_iff_iff.mpr
          rw [pathQ x (hx.trans labQ.symm), downOK x hd x rfl]
        have hwq : w < size k (hp w (d - 1) a.1).1.1 := Nat.lt_of_lt_of_le hwa extQ.1.size
        rw [answer] at hb'
        cases hdown : down (lab k st.1 w) with
        | false =>
          rw [hdown] at hb'; subst hb'
          exact ⟨repQ, okQ, extQ, by simp, by simp⟩
        | true =>
          rw [hdown] at hb'; subst hb'
          obtain ⟨y, hy⟩ := downNode hd w List.mem_cons_self x hx (by rw [hx]; exact hdown)
          obtain ⟨rep', ok', ext, ilt, ilab, same⟩ :=
            add_ok repQ okQ hwq (t := s - 1) (by omega) (by omega) ⟨y, by rw [labQ]; exact hy⟩
          refine ⟨rep', ok', extQ.trans ext, by simpa using ilt, ?_⟩
          simp [ilab, same, labQ, hd]
      · rw [if_neg hd] at hb'; subst hb'
        exact ⟨repA, okA, Ext.refl _ _, by simp, by simp [hd]⟩
    generalize hb' : (if 1 ≤ d then
          if (hp w (d - 1) a.1).2 then
            ((add (hp w (d - 1) a.1).1 w (s - 1)).1, [(add (hp w (d - 1) a.1).1 w (s - 1)).2])
          else ((hp w (d - 1) a.1).1, [])
        else (a.1, [])) = b
    obtain ⟨repB, okB, extB, ltB, mapB⟩ := B b hb'.symm
    have extSB : Ext (k + 1) st b.1 := extA.trans extB
    have keep : ∀ v, v < size k st.1 → lab k b.1.1 v = lab k st.1 v :=
      fun v hv => extSB.1.lab rep v hv
    have ltws : ∀ v ∈ ws, v < size k b.1.1 := fun v hv =>
      Nat.lt_of_lt_of_le (lt v (List.mem_cons_of_mem _ hv)) extSB.1.size
    have ih := nbLoop_ok spec up s d bound down hs hb hbound downOK ws b.1 repB okB ltws
      (fun hu v hv z hz => by
        have hv' := lt v (List.mem_cons_of_mem _ hv)
        rw [keep v hv'] at hz ⊢
        exact upNode hu v (List.mem_cons_of_mem _ hv) z hz)
      (fun hd v hv z hz hdz => by
        have hv' := lt v (List.mem_cons_of_mem _ hv)
        rw [keep v hv'] at hz ⊢
        exact downNode hd v (List.mem_cons_of_mem _ hv) z hz hdz)
    obtain ⟨repC, okC, extC, ltC, mapC⟩ := ih
    have eq : nbLoop hp up s d (w :: ws) st =
        ((nbLoop hp up s d ws b.1).1, a.2 ++ b.2 ++ (nbLoop hp up s d ws b.1).2) := by
      simp only [nbLoop, ha, hb']
    -- later ids keep their labels
    have later : ∀ {s₁ s₂ : Store (k + 1)}, Rep (k + 1) s₁ (S.grow r) → Ext (k + 1) s₁ s₂ →
        ∀ l : List Nat, (∀ i ∈ l, i < size (k + 1) s₁) →
          l.map (lab (k + 1) s₂) = l.map (lab (k + 1) s₁) :=
      fun rp e l h => List.map_congr_left fun i hi => e.lab rp i (h i hi)
    have RA : Rep (k + 1) a.1 (S.grow r) := ⟨S, r, rfl, repA, okA⟩
    have RB : Rep (k + 1) b.1 (S.grow r) := ⟨S, r, rfl, repB, okB⟩
    intro res
    have hres : res = ((nbLoop hp up s d ws b.1).1,
        a.2 ++ b.2 ++ (nbLoop hp up s d ws b.1).2) := eq
    rw [hres]
    refine ⟨repC, okC, extSB.trans extC, ?_, ?_⟩
    · intro i hi
      rcases List.mem_append.mp hi with h | h
      · rcases List.mem_append.mp h with h | h
        · exact Nat.lt_of_lt_of_le (ltA i h) (Ext.size (k := k + 1) (extB.trans extC))
        · exact Nat.lt_of_lt_of_le (ltB i h) (Ext.size (k := k + 1) extC)
      · exact ltC i h
    · show (a.2 ++ b.2 ++ (nbLoop hp up s d ws b.1).2).map
          (lab (k + 1) (nbLoop hp up s d ws b.1).1) = _
      rw [List.map_append, List.map_append, later RA (extB.trans extC) a.2 ltA,
        later RB extC b.2 ltB, mapA, mapB, mapC, List.flatMap_cons, given]
      congr 1
      have : ∀ l : List Nat, (∀ v ∈ l, v < size k st.1) →
          l.flatMap (fun v => given (lab k b.1.1 v) up s d (down (lab k b.1.1 v))) =
            l.flatMap (fun v => given (lab k st.1 v) up s d (down (lab k st.1 v))) := by
        intro l
        induction l with
        | nil => simp
        | cons v l ih =>
          intro h
          rw [List.flatMap_cons, List.flatMap_cons, keep v (h v List.mem_cons_self),
            ih fun u hu => h u (List.mem_cons_of_mem _ hu)]
      exact this ws fun v hv => lt v (List.mem_cons_of_mem _ hv)

theorem given_mem {l up s d down m} :
    m ∈ given l up s d down ↔
      (up = true ∧ m = l ++ [s + 1]) ∨ (1 ≤ d ∧ down = true ∧ m = l ++ [s - 1]) := by
  unfold given
  cases up <;> by_cases h : 1 ≤ d ∧ down = true <;> simp [h] <;> grind

/-- No label is given twice. -/
theorem given_nodup {ls : List (List Nat)} (nd : ls.Nodup) (up : Bool) (s d : Nat)
    (down : List Nat → Bool) (ds : 1 ≤ d → 1 ≤ s) :
    (ls.flatMap (fun l => given l up s d (down l))).Nodup := by
  induction ls with
  | nil => simp
  | cons l ls ih =>
    obtain ⟨new, nd⟩ := List.nodup_cons.mp nd
    rw [List.flatMap_cons]
    refine List.nodup_append.mpr ⟨?_, ih nd, ?_⟩
    · unfold given
      cases up <;> by_cases h : 1 ≤ d ∧ down l = true <;> simp [h]
      have := ds h.1
      omega
    · intro a ha b hb e
      subst e
      obtain ⟨m, hm, ha'⟩ := List.mem_flatMap.mp hb
      have init : ∀ {l' : List Nat} {down'}, a ∈ given l' up s d down' → a.dropLast = l' := by
        intro l' down' h
        rcases given_mem.mp h with ⟨_, e⟩ | ⟨_, _, e⟩ <;> simp [e]
      have : l = m := (init ha).symm.trans (init ha')
      exact new (this ▸ hm)

theorem nodup_of_map {α β : Type} {f : α → β} {l : List α} (h : (l.map f).Nodup) : l.Nodup :=
  (List.pairwise_map.mp h).imp fun ne e => ne (congrArg f e)

theorem nodup_map_on {α β : Type} {f : α → β} {l : List α} (nd : l.Nodup)
    (inj : ∀ a ∈ l, ∀ b ∈ l, f a = f b → a = b) : (l.map f).Nodup := by
  induction l with
  | nil => simp
  | cons x l ih =>
    obtain ⟨new, nd⟩ := List.nodup_cons.mp nd
    rw [List.map_cons]
    refine List.nodup_cons.mpr ⟨fun h => ?_, ih nd fun a ha b hb =>
      inj a (List.mem_cons_of_mem _ ha) b (List.mem_cons_of_mem _ hb)⟩
    obtain ⟨y, hy, e⟩ := List.mem_map.mp h
    exact new (inj y (List.mem_cons_of_mem _ hy) x List.mem_cons_self e ▸ hy)

theorem nearStep_ok {k} {nb : Near k} {hp : Has k} (nspec : NearSpec nb) (hspec : HasSpec hp) :
    NearSpec (nearStep nb hp) := by
  intro st T v bound ⟨S, r, eT, rep, ok⟩ hv htime hbound
  subst eT
  unfold nearStep
  split
  · rename_i out e
    exact ⟨⟨S, r, rfl, rep, ok⟩, Ext.refl _ _, (ok.near v out e).2⟩
  · -- the node of U(S.G, r) that `v` is
    obtain ⟨hu, hlow, x, hx⟩ := ok.node v hv
    let u := st.2.below.getD v 0
    let s := st.2.time.getD v 0
    have hist := rep.hist
    have symm : Symm S.G := hist.rooted.symm
    have hx' : S.label x.val.1 ++ [time (S.label r) + 1 + x.val.2] =
        lab k st.1 (st.2.below.getD v 0) ++ [st.2.time.getD v 0] := hx
    obtain ⟨xl, xt⟩ := List.append_inj' hx' rfl
    have xt : time (S.label r) + 1 + x.val.2 = s := (List.cons.inj xt).1
    have troot : timeOf k st.1 st.2.root = time (S.label r) := by
      rw [← rep.time_lab, ok.root_lab]
    have hd : s - timeOf k st.1 st.2.root - 1 = x.val.2 := by omega
    have utime : timeOf k st.1 u < s := by
      have := below_earlier hist r x
      rw [xl, rep.time_lab, xt] at this
      exact this
    have htime' : s + 1 < bound := htime
    -- the neighbours of the node below
    obtain ⟨rep₁, ext₁, nbr⟩ := nspec st.1 S u bound rep hu (by omega) hbound
    generalize hlowq : nb u st.1 = low at rep₁ ext₁ nbr
    have ok₁ : LevelOK low.1 S r st.2 := ok.lower rep ext₁
    have hu₁ : u < size k low.1 := Nat.lt_of_lt_of_le hu ext₁.size
    have ulab₁ : lab k low.1 u = S.label x.val.1 := by
      rw [ext₁.lab rep _ hu]; exact xl.symm
    have troot₁ : timeOf k low.1 st.2.root = time (S.label r) := by
      rw [← rep₁.time_lab, ok₁.root_lab]
    obtain ⟨rep₂, ok₂, ext₂, path₂⟩ :=
      hspec (low.1, st.2) S r u x.val.2 bound rep₁ ok₁ hu₁
        (by show timeOf k low.1 st.2.root + x.val.2 < bound; omega) hbound
    generalize hupq : hp u x.val.2 (low.1, st.2) = up at rep₂ ok₂ ext₂ path₂
    have ulab₂ : lab k up.1.1 u = S.label x.val.1 := by
      rw [ext₂.1.lab rep₁ _ hu₁, ulab₁]
    have upiff : up.2 = true ↔ (S.G.at_ r).HasPath x.val.1 x.val.2 := path₂ _ ulab₂.symm
    -- the closed neighbourhood
    let closed := low.2 ++ [u]
    have extL : Ext k low.1 up.1.1 := ext₂.1
    have closed_lt₁ : ∀ w ∈ closed, w < size k low.1 := by
      intro w hw
      rcases List.mem_append.mp hw with h | h
      · exact nbr.1 w h
      · rw [List.mem_singleton.mp h]; exact hu₁
    have closed_lt : ∀ w ∈ closed, w < size k up.1.1 := fun w hw =>
      Nat.lt_of_lt_of_le (closed_lt₁ w hw) extL.size
    have keep : ∀ w ∈ closed, lab k up.1.1 w = lab k low.1 w := fun w hw =>
      extL.lab rep₁ w (closed_lt₁ w hw)
    have adjacent := nbr.2.2 x.val.1 ulab₁.symm
    have closed_next : ∀ z : S.G.V, S.G.Next x.val.1 z ↔ ∃ w ∈ closed, lab k up.1.1 w = S.label z := by
      intro z
      constructor
      · rintro (rfl | a)
        · exact ⟨u, by simp [closed], ulab₂⟩
        · obtain ⟨w, hw, e⟩ := (adjacent z).mp a
          have hw' : w ∈ closed := List.mem_append_left _ hw
          exact ⟨w, hw', (keep w hw').trans e⟩
      · rintro ⟨w, hw, e⟩
        rcases List.mem_append.mp hw with h | h
        · exact Or.inr ((adjacent z).mpr ⟨w, h, (keep w hw).symm.trans e⟩)
        · rw [List.mem_singleton.mp h, ulab₂] at e
          exact Or.inl (hist.injective _ _ e).symm
    have closed_nodup : closed.Nodup := by
      refine List.nodup_append.mpr ⟨nbr.2.1, by simp, fun a ha b hb e => ?_⟩
      rw [List.mem_singleton.mp hb] at e
      rw [e] at ha
      -- no graph has a loop
      obtain ⟨z, hz⟩ := rep₁.exists_node u hu₁
      have : z = x.val.1 := hist.injective _ _ (hz.trans ulab₁)
      have loop : S.G.adj x.val.1 x.val.1 := (adjacent _).mpr ⟨u, ha, ulab₁⟩
      have := hist.tick loop
      unfold Tick at this
      omega
    let down : List Nat → Bool := fun l =>
      @decide (∃ z, S.label z = l ∧ (S.G.at_ r).HasPath z (x.val.2 - 1)) (Classical.propDecidable _)
    have downiff : ∀ z, down (S.label z) = true ↔ (S.G.at_ r).HasPath z (x.val.2 - 1) := by
      intro z
      simp only [down, decide_eq_true_eq]
      constructor
      · rintro ⟨z', e, p⟩
        rw [hist.injective _ _ e] at p
        exact p
      · exact fun p => ⟨z, rfl, p⟩
    have next_of : ∀ w ∈ closed, ∀ z, S.label z = lab k up.1.1 w → S.G.Next x.val.1 z :=
      fun w hw z e => (closed_next z).mpr ⟨w, hw, e.symm⟩
    have loop := nbLoop_ok hspec up.2 s x.val.2 bound down xt.symm htime' hbound
      (fun z _ z' e => by
        rw [hist.injective _ _ e]; exact downiff z)
      closed up.1 rep₂ ok₂ closed_lt
      (fun hup w hw z hz => by
        have p := upiff.mp hup
        refine ⟨⟨(z, x.val.2 + 1), Or.inr ⟨_, _, rfl, p, next_of w hw z hz⟩⟩, ?_⟩
        show S.label z ++ [time (S.label r) + 1 + (x.val.2 + 1)] = _
        rw [hz]
        congr 2
        omega)
      (fun hd1 w hw z hz hdz => by
        have p := (downiff z).mp hdz
        refine ⟨⟨(z, x.val.2 - 1), p.node⟩, ?_⟩
        show S.label z ++ [time (S.label r) + 1 + (x.val.2 - 1)] = _
        rw [hz]
        congr 2
        omega)
    obtain ⟨rep₃, ok₃, ext₃, lt₃, map₃⟩ := loop
    have goal : (nb u st.1) = low := hlowq
    have hd' : st.2.time.getD v 0 - timeOf k st.1 st.2.root - 1 = x.val.2 := hd
    simp only [show st.2.below.getD v 0 = u from rfl, show st.2.time.getD v 0 = s from rfl] at hd' ⊢
    rw [hd', goal, hupq]
    generalize hres : nbLoop hp up.2 s x.val.2 closed up.1 = res at rep₃ ok₃ ext₃ lt₃ map₃
    have extAll : Ext (k + 1) st res.1 :=
      Ext.trans (k := k + 1) (b := (low.1, st.2)) ⟨ext₁, rfl, Nat.le_refl _, fun _ _ => ⟨rfl, rfl⟩⟩
        (ext₂.trans ext₃)
    have R : Rep (k + 1) st (S.grow r) := ⟨S, r, rfl, rep, ok⟩
    have vlt : v < size (k + 1) res.1 := Nat.lt_of_lt_of_le hv extAll.size
    have vlab : lab (k + 1) res.1 v = (S.grow r).label x := by
      exact (extAll.lab R v hv).trans hx.symm
    -- the list, as labels
    have labels_nodup : (closed.map (lab k up.1.1)).Nodup :=
      nodup_map_on closed_nodup fun a ha b hb e =>
        rep₂.lab_inj a b (closed_lt a ha) (closed_lt b hb) e
    have flat : res.2.map (lab (k + 1) res.1) =
        (closed.map (lab k up.1.1)).flatMap (fun l => given l up.2 s x.val.2 (down l)) := by
      rw [map₃, List.flatMap_map]
    have out_nodup_lab : (res.2.map (lab (k + 1) res.1)).Nodup := by
      rw [flat]
      exact given_nodup labels_nodup _ _ _ _ (fun _ => by omega)
    have nbrOK : NbrOK (S.grow r) (lab (k + 1) res.1) (size (k + 1) res.1) v res.2 := by
      refine ⟨lt₃, nodup_of_map out_nodup_lab, fun y hy z => ?_⟩
      have yx : y = x := (Hist.grow hist r).injective _ _ (hy.trans vlab)
      subst yx
      have mem : (∃ w ∈ res.2, lab (k + 1) res.1 w = (S.grow r).label z) ↔
          (S.grow r).label z ∈ res.2.map (lab (k + 1) res.1) := by
        rw [List.mem_map]
      rw [mem, flat, List.mem_flatMap]
      refine (show (S.grow r).G.adj y z ↔ _ from grow_adj symm r y z).trans ?_
      constructor
      · rintro ⟨n, c⟩
        obtain ⟨w, hw, e⟩ := (closed_next _).mp n
        refine ⟨_, List.mem_map_of_mem hw, given_mem.mpr ?_⟩
        rw [e]; erw [grow_label]
        rcases c with ⟨e₁, p⟩ | ⟨e₁, p⟩
        · refine Or.inl ⟨upiff.mpr p, ?_⟩
          congr 2
          omega
        · have dz : z.val.2 = y.val.2 - 1 := by omega
          refine Or.inr ⟨by omega, (downiff _).mpr (dz ▸ p), ?_⟩
          congr 2
          omega
      · rintro ⟨l, hl, m⟩
        obtain ⟨w, hw, rfl⟩ := List.mem_map.mp hl
        rcases given_mem.mp m with ⟨hup, e⟩ | ⟨hd1, hdown, e⟩
        all_goals
          erw [grow_label] at e
          obtain ⟨el, et⟩ := List.append_inj' e rfl
          have et := (List.cons.inj et).1
          have n : S.G.Next y.val.1 z.val.1 := next_of w hw _ el
        · refine ⟨n, Or.inl ⟨by omega, upiff.mp hup⟩⟩
        · have dz : z.val.2 = y.val.2 - 1 := by omega
          refine ⟨n, Or.inr ⟨by omega, ?_⟩⟩
          rw [dz]
          exact (downiff _).mp (el ▸ hdown)
    -- and remember it
    have ok₄ : LevelOK res.1.1 S r { res.1.2 with near := res.1.2.near.insert v res.2 } :=
      { root_lt := ok₃.root_lt
        root_lab := ok₃.root_lab
        sizes := ok₃.sizes
        node := ok₃.node
        found := ok₃.found
        indexed := ok₃.indexed
        near := fun v' out e => by
          simp only [Std.HashMap.getElem?_insert] at e
          split at e
          · rename_i same
            have : v = v' := by simpa using same
            cases e
            subst this
            exact ⟨vlt, nbrOK⟩
          · exact ok₃.near v' out e
        memo := ok₃.memo }
    refine ⟨⟨S, r, rfl, rep₃, ok₄⟩, ?_, ?_⟩
    · exact ⟨extAll.1, extAll.2.1, extAll.2.2.1, extAll.2.2.2⟩
    · exact nbrOK

theorem anyNew_ok {σ : Type} (f : Nat → σ → σ × Bool) (past : List Nat) (Inv : σ → Prop)
    (P : Nat → Prop) :
    ∀ (ws : List Nat), (∀ w ∈ ws, w ∉ past → ∀ st, Inv st → Inv (f w st).1 ∧ ((f w st).2 = true ↔ P w)) →
      ∀ st, Inv st → Inv (anyNew f past ws st).1 ∧
        ((anyNew f past ws st).2 = true ↔ ∃ w ∈ ws, w ∉ past ∧ P w)
  | [], _, st, h => by simp [anyNew, h]
  | w :: ws, spec, st, h => by
    have ih := anyNew_ok f past Inv P ws fun v hv => spec v (List.mem_cons_of_mem _ hv)
    unfold anyNew
    by_cases c : w ∈ past
    · rw [if_pos c]
      obtain ⟨a, b⟩ := ih st h
      exact ⟨a, by simp [b, c]⟩
    · rw [if_neg c]
      obtain ⟨a, b⟩ := spec w List.mem_cons_self c st h
      dsimp only
      by_cases d : (f w st).2 = true
      · rw [if_pos d]
        exact ⟨a, by simpa using Or.inl ⟨c, b.mp d⟩⟩
      · rw [if_neg d]
        obtain ⟨a', b'⟩ := ih _ a
        refine ⟨a', b'.trans ?_⟩
        constructor
        · rintro ⟨v, hv, q⟩
          exact ⟨v, List.mem_cons_of_mem _ hv, q⟩
        · rintro ⟨v, hv, q⟩
          rcases List.mem_cons.mp hv with rfl | hv
          · exact absurd (b.mpr q.2) d
          · exact ⟨v, hv, q⟩

/-- Past its length a label repeats its last entry. -/
theorem entry_past {l : List Nat} {i} (h : l.length ≤ i) : entry l i = entry l (l.length - 1) := by
  rw [entry_of_length_le h]
  rcases List.eq_nil_or_concat l with rfl | ⟨p, t, rfl⟩
  · rfl
  · simp [entry_snoc, Total.time]

theorem apart_le : ∀ {k s S}, Rep k s S → ∀ a b n, a < size k s → b < size k s →
    (∀ i, dist (entry (lab k s a) i) (entry (lab k s b) i) ≤ n) → apart k s a b ≤ n
  | 0, _, _, _, _, _, _, _, _, _ => by simp [apart]
  | k + 1, s, _, ⟨S, _, _, rep, ok⟩, a, b, n, ha, hb, h => by
    unfold apart
    split
    · omega
    have len : ∀ v, v < size k s.1 → (lab k s.1 v).length = k := by
      intro v hv
      obtain ⟨x, hx⟩ := rep.exists_node v hv
      rw [← hx, rep.hist.length]
    have ua := (ok.node a ha).1
    have ub := (ok.node b hb).1
    refine Nat.max_le.mpr ⟨?_, apart_le rep _ _ n ua ub fun i => ?_⟩
    · have := h k
      simp only [lab] at this
      rw [entry_snoc, entry_snoc, if_neg (by rw [len _ ua]; omega),
        if_neg (by rw [len _ ub]; omega)] at this
      exact this
    · by_cases c : i < k
      · have := h i
        simp only [lab] at this
        rwa [entry_snoc, entry_snoc, if_pos (by rw [len _ ua]; omega),
          if_pos (by rw [len _ ub]; omega)] at this
      · have past : ∀ v, v < size k s.1 → entry (lab k s.1 v) i = entry (lab k s.1 v) (k - 1) := by
          intro v hv
          have l := len v hv
          rw [entry_past (by omega), l]
        rw [past _ ua, past _ ub]
        by_cases z : k = 0
        · subst z
          simp [lab, entry, Total.time, dist]
        · have := h (k - 1)
          simp only [lab] at this
          rwa [entry_snoc, entry_snoc, if_pos (by rw [len _ ua]; omega),
            if_pos (by rw [len _ ub]; omega)] at this

theorem search_ok {k} {nb : Near k} (nspec : NearSpec nb) {S : Stage} (target bound : Nat)
    (hbound : bound ≤ 2 ^ 32) (goal : S.G.V) :
    ∀ left v past (st : Store k) (x : S.G.V) (xs : List S.G.V), Rep k st S → v < size k st →
      (∀ w ∈ past, w < size k st) → target < size k st → S.label x = lab k st v →
      S.label goal = lab k st target → xs.map S.label = past.map (lab k st) →
      timeOf k st v + left < bound →
      let res := search nb target left v past st
      Rep k res.1 S ∧ Ext k st res.1 ∧ (res.2 = true ↔ Onward S.G xs x goal left)
  | 0, v, past, st, x, xs, rep, hv, _, ht, hx, hg, _, _ => by
    refine ⟨rep, Ext.refl _ _, ?_⟩
    show (v == target) = true ↔ _
    rw [beq_iff_eq]
    constructor
    · intro e
      have : x = goal := rep.hist.injective _ _ (by rw [hx, hg, e])
      rw [this]; exact .here
    · intro o
      cases o
      exact rep.lab_inj _ _ hv ht (hx.symm.trans hg)
  | left + 1, v, past, st, x, xs, rep, hv, hpast, ht, hx, hg, hxs, htime => by
    have hist := rep.hist
    show let res := search nb target (left + 1) v past st; _
    simp only [search]
    split
    · rename_i pruned
      refine ⟨rep, Ext.refl _ _, ?_⟩
      simp only [Bool.false_eq_true, false_iff]
      intro o
      rcases pruned with e | far
      · have : goal = x := hist.injective _ _ (by rw [hg, hx, e])
        exact o.new (by omega) (this ▸ List.mem_cons_self)
      · have := apart_le rep v target (left + 1) hv ht fun i => by
          rw [← hx, ← hg]; exact o.entries hist i
        omega
    · rename_i go
      have go : v ≠ target := fun e => go (Or.inl e)
      obtain ⟨rep₁, ext₁, nbr⟩ := nspec st S v bound rep hv (by omega) hbound
      generalize hn : nb v st = n at rep₁ ext₁ nbr
      have keep : ∀ w, w < size k st → lab k n.1 w = lab k st w := fun w hw => ext₁.lab rep w hw
      have vlab : S.label x = lab k n.1 v := by rw [keep v hv]; exact hx
      -- what each neighbour is asked
      let P : Nat → Prop := fun w => ∃ y, S.label y = lab k n.1 w ∧ Onward S.G (x :: xs) y goal left
      let Inv : Store k → Prop := fun s => Rep k s S ∧ Ext k n.1 s
      have spec : ∀ w ∈ n.2, w ∉ v :: past → ∀ s, Inv s →
          Inv (search nb target left w (v :: past) s).1 ∧
            ((search nb target left w (v :: past) s).2 = true ↔ P w) := by
        intro w hw _ s ⟨reps, exts⟩
        have hwn : w < size k n.1 := nbr.1 w hw
        have ext' : Ext k st s := ext₁.trans exts
        have hws : w < size k s := Nat.lt_of_lt_of_le hwn exts.size
        obtain ⟨y, hy⟩ := reps.exists_node w hws
        have wlab : lab k s w = lab k n.1 w := exts.lab rep₁ w hwn
        have past_lt : ∀ u ∈ v :: past, u < size k st := fun u hu => by
          rcases List.mem_cons.mp hu with rfl | h
          · exact hv
          · exact hpast u h
        have adj : S.G.adj x y := (nbr.2.2 x vlab y).mpr ⟨w, hw, by rw [hy, wlab]⟩
        have wtime : timeOf k s w + left < bound := by
          have tk := hist.tick adj
          rw [hx, hy, rep.time_lab, reps.time_lab] at tk
          unfold Tick at tk
          omega
        have maps : (x :: xs).map S.label = (v :: past).map (lab k s) := by
          rw [List.map_cons, List.map_cons, hxs, hx, ext'.lab rep v hv]
          congr 1
          exact List.map_congr_left fun u hu => (ext'.lab rep u (hpast u hu)).symm
        have ih := search_ok nspec target bound hbound goal left w (v :: past) s y (x :: xs) reps hws
          (fun u hu => Nat.lt_of_lt_of_le (past_lt u hu) ext'.size)
          (Nat.lt_of_lt_of_le ht ext'.size) hy (by rw [ext'.lab rep _ ht]; exact hg) maps wtime
        obtain ⟨a, b, c⟩ := ih
        refine ⟨⟨a, exts.trans b⟩, c.trans ?_⟩
        constructor
        · exact fun o => ⟨y, hy.trans wlab, o⟩
        · rintro ⟨y', hy', o⟩
          rwa [hist.injective y' y (hy'.trans (wlab.symm.trans hy.symm))] at o
      obtain ⟨⟨rep₂, ext₂⟩, ans⟩ :=
        anyNew_ok _ (v :: past) Inv P n.2 spec n.1 ⟨rep₁, Ext.refl _ _⟩
      refine ⟨rep₂, ext₁.trans ext₂, ans.trans ?_⟩
      -- a neighbour is new exactly when its id is
      have fresh_iff : ∀ w ∈ n.2, ∀ y, S.label y = lab k n.1 w → (w ∉ v :: past ↔ y ∉ x :: xs) := by
        intro w hw y hy
        have hwn := nbr.1 w hw
        have past_lt : ∀ u ∈ v :: past, u < size k n.1 := fun u hu => by
          refine Nat.lt_of_lt_of_le ?_ ext₁.size
          rcases List.mem_cons.mp hu with rfl | h
          · exact hv
          · exact hpast u h
        have maps : (x :: xs).map S.label = (v :: past).map (lab k n.1) := by
          rw [List.map_cons, List.map_cons, hxs, vlab]
          congr 1
          exact List.map_congr_left fun u hu => (keep u (hpast u hu)).symm
        apply not_congr
        constructor
        · intro h
          have : S.label y ∈ (x :: xs).map S.label := by
            rw [maps, hy]; exact List.mem_map_of_mem h
          obtain ⟨z, hz, e⟩ := List.mem_map.mp this
          exact hist.injective _ _ e ▸ hz
        · intro h
          have : S.label y ∈ (v :: past).map (lab k n.1) := by
            rw [← maps]; exact List.mem_map_of_mem h
          obtain ⟨u, hu, e⟩ := List.mem_map.mp this
          rwa [rep₁.lab_inj u w (past_lt u hu) hwn (e.trans hy)] at hu
      constructor
      · rintro ⟨w, hw, new, y, hy, o⟩
        have adj : S.G.adj x y := (nbr.2.2 x vlab y).mpr ⟨w, hw, hy.symm⟩
        exact .step adj ((fresh_iff w hw y hy).mp new) o
      · intro o
        cases o with
        | @step _ _ y _ _ adj new o =>
          obtain ⟨w, hw, e⟩ := (nbr.2.2 x vlab y).mp adj
          exact ⟨w, hw, (fresh_iff w hw y e.symm).mpr new, y, e.symm, o⟩

theorem pathStep_ok {k} {nb : Near (k + 1)} (nspec : NearSpec nb) : HasSpec (pathStep nb) := by
  intro st S r target d bound rep ok ht htime hbound
  have hist := rep.hist
  obtain ⟨goal, hg⟩ := rep.exists_node target ht
  have troot : time (S.label r) = timeOf (k + 1) st.1 st.2.root := by
    rw [← ok.root_lab, rep.time_lab]
  have ttime : time (S.label goal) = timeOf (k + 1) st.1 target := by rw [hg, rep.time_lab]
  have unique : ∀ x, S.label x = lab (k + 1) st.1 target → x = goal :=
    fun x e => hist.injective _ _ (e.trans hg.symm)
  -- an answer that leaves the tables alone
  have quick : ∀ b : Bool, (b = true ↔ (S.G.at_ r).HasPath goal d) →
      Rep (k + 1) st.1 S ∧ LevelOK st.1 S r st.2 ∧ Ext (k + 2) st st ∧
        PathOK S r (lab (k + 1) st.1 target) d b :=
    fun b h => ⟨rep, ok, Ext.refl _ _, fun x e => unique x e ▸ h⟩
  have no : ¬ (S.G.at_ r).HasPath goal d →
      (false = true ↔ (S.G.at_ r).HasPath goal d) := fun h => by simp [h]
  unfold pathStep
  dsimp only
  split
  · rename_i pruned
    refine quick false (no fun p => ?_)
    have := (hasPath_iff_onward.mp p).parity hist
    rw [ttime, troot] at this
    omega
  split
  · rename_i straight
    refine quick true ⟨fun _ => ?_, fun _ => rfl⟩
    -- the root of this graph is the node its unfolding was rooted at
    obtain ⟨S₀, r₀, eS, rep₀, ok₀⟩ := id rep
    subst eS
    have t₀ : time (S₀.label r₀) = timeOf k st.1.1 st.1.2.root := by
      rw [← ok₀.root_lab, rep₀.time_lab]
    have er : r = S₀.top r₀ := by
      have : r.val.2 = 0 := by
        have h : time (S₀.label r₀) + 1 + r.val.2 = timeOf (k + 1) st.1 st.2.root :=
          (time_snoc _ _).symm.trans troot
        omega
      rcases r.property with ⟨_, (s : r.val.1 = r₀)⟩ | ⟨_, _, c, _⟩
      · exact Subtype.ext (Prod.ext s this)
      · omega
    have ed : d = goal.val.2 := by
      have h : time (S₀.label r₀) + 1 + goal.val.2 = timeOf (k + 1) st.1 target :=
        (time_snoc _ _).symm.trans ttime
      omega
    rw [er, ed]
    exact from_top S₀ r₀ goal
  split
  · rename_i far
    refine quick false (no fun p => ?_)
    have := apart_le rep st.2.root target d ok.root_lt ht fun i => by
      rw [ok.root_lab, ← hg]
      exact (hasPath_iff_onward.mp p).entries hist i
    omega
  split
  · rename_i b e
    have hd : d < 2 ^ 32 := by omega
    exact quick b ((ok.memo target d b hd e).2 goal hg)
  · have hd : d < 2 ^ 32 := by omega
    have s := search_ok nspec target bound hbound goal d st.2.root [] st.1 r [] rep ok.root_lt
      (by simp) ht ok.root_lab.symm hg rfl htime
    obtain ⟨rep₁, ext₁, ans⟩ := s
    generalize search nb target d st.2.root [] st.1 = res at rep₁ ext₁ ans
    have ans' : res.2 = true ↔ (S.G.at_ r).HasPath goal d := ans.trans hasPath_iff_onward.symm
    have ok₁ := ok.lower rep ext₁
    have tlab : lab (k + 1) res.1 target = S.label goal := by rw [ext₁.lab rep _ ht, hg]
    have answer : PathOK S r (lab (k + 1) res.1 target) d res.2 := fun x e => by
      rw [hist.injective x goal (e.trans tlab)]
      exact ans'
    refine ⟨rep₁, ?_, ⟨ext₁, rfl, Nat.le_refl _, fun _ _ => ⟨rfl, rfl⟩⟩, answer⟩
    exact
      { root_lt := ok₁.root_lt
        root_lab := ok₁.root_lab
        sizes := ok₁.sizes
        node := ok₁.node
        found := ok₁.found
        indexed := ok₁.indexed
        near := ok₁.near
        memo := fun t d' b hd' e => by
          simp only [Std.HashMap.getElem?_insert] at e
          split at e
          · rename_i same
            obtain ⟨rfl, rfl⟩ := key_inj hd hd' (by simpa using same)
            cases e
            exact ⟨Nat.lt_of_lt_of_le ht ext₁.size, answer⟩
          · exact ok₁.memo t d' b hd' e }

theorem ops_ok : ∀ k, NearSpec (ops k).near ∧ HasSpec (ops k).has
  | 0 => by
    constructor
    · intro s S v bound rep hv _ _
      cases rep
      refine ⟨rfl, trivial, by simp [ops], by simp [ops], fun x _ y => ?_⟩
      simp only [ops]
      exact ⟨fun h => h.elim, fun ⟨_, h, _⟩ => by simp at h⟩
    · intro st S r target d bound rep ok _ _ _
      cases rep
      refine ⟨rfl, ok, Ext.refl _ _, fun x _ => ?_⟩
      show (d == 0) = true ↔ _
      rw [beq_iff_eq]
      constructor
      · rintro rfl
        exact .zero (G := Graph.at_ _ _) rfl
      · rintro ⟨l, p, rfl⟩
        cases p with
        | start => rfl
        | step _ a _ => exact a.elim
  | k + 1 => by
    have ih := ops_ok k
    have n := nearStep_ok ih.1 ih.2
    exact ⟨n, pathStep_ok n⟩

/-! ## The walker -/

/-- The walker `w` stands for the state `s` of the total unfolding. -/
inductive Sim : Walker → Total.State → Prop
  | start : Sim .init .start
  | on {k store v past repeated time S x y sp} :
      Rep k store S →
      (∀ u ∈ v :: past, u < size k store) →
      (v :: past).map (lab k store) = (y.val.1 :: sp).map S.label →
      lab k store ((v :: past).getLast (by simp)) = S.label x →
      y.val.2 = past.length →
      time = Total.time ((S.grow x).label y) →
      (repeated = true ↔ ¬ (v :: past).Nodup) →
      Sim ⟨k, store, v :: past, repeated, time⟩ (.on S x y sp)

/-- The label each move leads to: the steps, then the jump. -/
def Walker.targets (w : Walker) (opened : List Nat) : List (List Nat) :=
  opened.map (fun v => lab w.k w.store v ++ [w.time + 1]) ++ [w.label ++ [w.time + 1]]

/-- No two moves of the rule from one state lead to one label, so labels name the moves. -/
theorem step_determined {s s₁ s₂} (h : Reach s) (a : Step s s₁) (b : Step s s₂)
    (e : s₁.lab = s₂.lab) : s₁ = s₂ := by
  cases a with
  | first => cases b; rfl
  | @walk S x y y₁ past nd n d =>
    cases b with
    | @walk _ _ _ y₂ _ _ n' d' =>
      obtain ⟨k, hk⟩ := h.walked.1
      have : y₁ = y₂ := (Hist.grow hk x).injective _ _ e
      rw [this]
    | jump =>
      obtain ⟨k, hk⟩ := h.walked.1
      have := congrArg List.length e
      simp only [Total.State.lab] at this
      have a₁ := (Hist.grow hk x).length y₁
      have a₂ := (Hist.grow (Hist.grow hk x) y).length ((S.grow x).top y)
      omega
  | @jump S x y past =>
    cases b with
    | @walk _ _ _ y₂ _ _ n' d' =>
      obtain ⟨k, hk⟩ := h.walked.1
      have := congrArg List.length e
      simp only [Total.State.lab] at this
      have a₁ := (Hist.grow hk x).length y₂
      have a₂ := (Hist.grow (Hist.grow hk x) y).length ((S.grow x).top y)
      omega
    | jump => rfl

theorem Sim.label {w s} (h : Sim w s) : w.label = s.lab := by
  cases h with
  | start => rfl
  | @on k store v past rep time S x y sp R lt maps xl depth tm rp =>
    show lab k store v ++ [time] = (S.grow x).label y
    have e := (List.cons.inj maps).1
    have : time = Total.time (S.label x) + 1 + y.val.2 := tm.trans (time_snoc _ _)
    refine (show _ = S.label y.val.1 ++ [Total.time (S.label x) + 1 + y.val.2] from ?_)
    rw [e, this]

/-- A jump from a node of the walker's graph: the fresh level is right. -/
theorem fresh_ok {k} {s : Store k} {S : Stage} (R : Rep k s S) {root v t : Nat} {x u : S.G.V}
    (hr : root < size k s) (hv : v < size k s) (rl : lab k s root = S.label x)
    (vl : lab k s v = S.label u) (y : (S.G.grow x).V) (yu : y.val.1 = u)
    (ht : t = Total.time ((S.grow x).label y)) (high : t + 1 < 2 ^ 32) :
    Rep (k + 1) (s, fresh root v t) (S.grow x) ∧
      lab (k + 1) (s, fresh root v t) 0 = (S.grow x).label y := by
  have z : lab (k + 1) (s, fresh root v t) 0 = (S.grow x).label y := by
    simp only [lab, fresh, grow_label, yu]
    rw [show (#[v] : Array Nat).getD 0 0 = v from rfl, show (#[t] : Array Nat).getD 0 0 = t from rfl,
      vl, ht, grow_label, time_snoc]
  have one : ∀ i, i < (fresh root v t).below.size → i = 0 := by
    intro i hi; simp [fresh] at hi; omega
  have low : Total.time (S.label x) + 1 ≤ t := by
    rw [ht, grow_label, time_snoc]; omega
  refine ⟨⟨S, x, rfl, R, ?_⟩, z⟩
  exact
    { root_lt := hr
      root_lab := rl
      sizes := rfl
      node := fun i hi => by
        cases one i hi
        exact ⟨hv, low, y, z.symm⟩
      found := fun b t' i ht' e => by
        simp only [fresh, Std.HashMap.getElem?_insert] at e
        split at e
        · rename_i same
          obtain ⟨rfl, rfl⟩ := key_inj (show t < 2 ^ 32 by omega) ht' (by simpa using same)
          cases e
          exact ⟨by simp [fresh], rfl, rfl⟩
        · simp at e
      indexed := fun i hi => by
        cases one i hi
        refine ⟨show t < 2 ^ 32 by omega, ?_⟩
        show ((∅ : Std.HashMap Nat Nat).insert (key v t) 0)[key v t]? = some 0
        simp
      near := fun v' out e => by simp [fresh] at e
      memo := fun t' d b _ e => by simp [fresh] at e }

/-- **The open moves are exactly the moves of the rule, each once.** `opened` and the jump
(index `opened.length`) lead to distinct labels; each leads to a move of the rule, and every
move of the rule is among them. -/
theorem exact_moves {w s} (sim : Sim w s) (reach : Reach s) (bound : w.time + 1 < 2 ^ 32) :
    let m := w.moves
    Sim m.1 s ∧ m.1.time = w.time ∧
      (m.1.targets m.2).Nodup ∧
      (∀ i, i ≤ m.2.length → ∃ s', Step s s' ∧ Sim (m.1.take m.2 i) s' ∧
        (m.1.targets m.2)[i]? = some s'.lab) ∧
      (∀ s', Step s s' → s'.lab ∈ m.1.targets m.2) := by
  intro m
  cases sim with
  | start =>
    have hm : m = (Walker.init, []) := rfl
    rw [hm]
    refine ⟨.start, rfl, by simp [Walker.targets], fun i hi => ?_, fun s' a => ?_⟩
    · have : i = 0 := by simpa using hi
      subst this
      refine ⟨_, .first, ?_, rfl⟩
      show Sim ⟨0, (), [0], false, 1⟩ _
      refine .on (S := .point) rfl (by simp [size]) rfl rfl rfl rfl (by simp)
    · cases a
      exact List.mem_singleton.mpr rfl
  | @on k store v past repeated time S x y sp R lt maps xl depth tm rp =>
    have w_sim : Sim ⟨k, store, v :: past, repeated, time⟩ (.on S x y sp) :=
      .on R lt maps xl depth tm rp
    obtain ⟨⟨k₀, hk⟩, walked⟩ := reach.walked
    replace bound : time + 1 < 2 ^ 32 := bound
    have hist := R.hist
    have hv : v < size k store := lt v List.mem_cons_self
    have vlab : lab k store v = S.label y.val.1 := (List.cons.inj maps).1
    have tlab : time = Total.time (S.label x) + 1 + y.val.2 := tm.trans (time_snoc _ _)
    -- the walk has not repeated exactly when both paths are without repeats
    have nodup_iff : (v :: past).Nodup ↔ (y.val.1 :: sp).Nodup := by
      have inj : ∀ a ∈ v :: past, ∀ b ∈ v :: past, lab k store a = lab k store b → a = b :=
        fun a ha b hb e => R.lab_inj a b (lt a ha) (lt b hb) e
      constructor
      · intro nd
        have := nodup_map_on nd inj
        exact nodup_of_map (maps ▸ this)
      · intro nd
        have : ((y.val.1 :: sp).map S.label).Nodup :=
          nodup_map_on nd fun a _ b _ e => hist.injective a b e
        exact nodup_of_map (maps.symm ▸ this)
    -- the jump, open in every state
    have jump : ∀ (store' : Store k), Ext k store store' → Rep k store' S →
        ∃ s', Step (.on S x y sp) s' ∧
          Sim ⟨k + 1, (store', fresh ((v :: past).getLast (by simp)) v time), [0], false, time + 1⟩ s' ∧
          s'.lab = (lab k store' v ++ [time]) ++ [time + 1] := by
      intro store' ext R'
      have last_lt : (v :: past).getLast (by simp) < size k store :=
        lt _ (List.getLast_mem _)
      have vlab' : lab k store' v = S.label y.val.1 := by rw [ext.lab R v hv, vlab]
      have ylab : lab k store' v ++ [time] = (S.grow x).label y := by
        erw [grow_label]; rw [vlab', tlab]
      obtain ⟨R'', z⟩ := fresh_ok R' (root := (v :: past).getLast (by simp)) (v := v) (t := time)
        (x := x) (u := y.val.1) (Nat.lt_of_lt_of_le last_lt ext.size)
        (Nat.lt_of_lt_of_le hv ext.size) (by rw [ext.lab R _ last_lt, xl]) vlab' y rfl tm bound
      refine ⟨_, .jump, ?_, ?_⟩
      · refine .on (S := S.grow x) (x := y) (sp := []) R'' (by simp [size, fresh]) ?_ z rfl ?_ (by simp)
        · simpa [Stage.top] using z
        · show time + 1 = Total.time (((S.grow x).grow y).label ((S.grow x).top y))
          rw [show ((S.grow x).grow y).label ((S.grow x).top y) = _ from jump_lab _ _, time_snoc, ← tm]
      · show ((S.grow x).grow y).label ((S.grow x).top y) = _
        rw [show ((S.grow x).grow y).label ((S.grow x).top y) = _ from jump_lab _ _, ← tm, ylab]
    cases hr : repeated with
    | true =>
      have hm : m = (⟨k, store, v :: past, true, time⟩, []) := by
        show Walker.moves ⟨k, store, v :: past, repeated, time⟩ = _
        simp [Walker.moves, hr]
      rw [hm]
      rw [hr] at w_sim rp
      obtain ⟨s', step, sim', lab'⟩ := jump store (Ext.refl _ _) R
      refine ⟨w_sim, rfl, by simp [Walker.targets], fun i hi => ?_, fun s'' a => ?_⟩
      · have : i = 0 := by simpa using hi
        subst this
        exact ⟨s', step, sim', by simp [Walker.targets, Walker.label, lab']⟩
      · -- after a repeat the rule allows nothing but the jump
        have no : ¬ (y.val.1 :: sp).Nodup := fun h => rp.mp rfl (nodup_iff.mpr h)
        cases a with
        | walk nd => exact absurd nd no
        | jump =>
          rw [step_determined reach .jump step (show _ = s'.lab from (jump_lab _ _).trans (by
            rw [← tm, lab']
            congr 1
            show S.label y.val.1 ++ [Total.time (S.label x) + 1 + y.val.2] = _
            rw [← vlab, ← tlab]))]
          simp [Walker.targets, Walker.label, lab']
    | false =>
      rw [hr] at w_sim rp
      have nd : (v :: past).Nodup :=
        Classical.byContradiction fun h => Bool.noConfusion (rp.mpr h)
      have ndS := nodup_iff.mp nd
      obtain ⟨path, len⟩ := walked.path ndS
      have vtime : timeOf k store v + 1 < time + 1 := by
        have h := below_earlier hist x y
        rw [← vlab, R.time_lab, ← tlab] at h
        omega
      obtain ⟨R', ext, nbr⟩ := (ops_ok k).1 store S v (time + 1) R hv vtime (by omega)
      generalize hn : (ops k).near v store = n at R' ext nbr
      have hm : m = (⟨k, n.1, v :: past, false, time⟩, n.2 ++ [v]) := by
        show Walker.moves ⟨k, store, v :: past, repeated, time⟩ = _
        simp [Walker.moves, hr, hn]
      rw [hm]
      have keep : ∀ u, u < size k store → lab k n.1 u = lab k store u := fun u hu => ext.lab R u hu
      have lt' : ∀ u ∈ v :: past, u < size k n.1 := fun u hu => Nat.lt_of_lt_of_le (lt u hu) ext.size
      have maps' : (v :: past).map (lab k n.1) = (y.val.1 :: sp).map S.label := by
        exact (List.map_congr_left fun u hu => keep u (lt u hu)).trans maps
      have xl' : lab k n.1 ((v :: past).getLast (by simp)) = S.label x := by
        rw [keep _ (lt _ (List.getLast_mem _)), xl]
      have vlab' : lab k n.1 v = S.label y.val.1 := by rw [keep v hv, vlab]
      have sim₁ : Sim ⟨k, n.1, v :: past, false, time⟩ (.on S x y sp) :=
        .on R' lt' maps' xl' depth tm rp
      have closed_lt : ∀ u ∈ n.2 ++ [v], u < size k n.1 := by
        intro u hu
        rcases List.mem_append.mp hu with h | h
        · exact nbr.1 u h
        · rw [List.mem_singleton.mp h]; exact lt' v List.mem_cons_self
      -- the open list, as nodes of G
      have adjacent := nbr.2.2 y.val.1 vlab'.symm
      have next : ∀ z : S.G.V, S.G.Next y.val.1 z ↔ ∃ u ∈ n.2 ++ [v], lab k n.1 u = S.label z := by
        intro z
        constructor
        · rintro (rfl | a)
          · exact ⟨v, by simp, vlab'⟩
          · obtain ⟨u, hu, e⟩ := (adjacent z).mp a
            exact ⟨u, List.mem_append_left _ hu, e⟩
        · rintro ⟨u, hu, e⟩
          rcases List.mem_append.mp hu with h | h
          · exact Or.inr ((adjacent z).mpr ⟨u, h, e⟩)
          · rw [List.mem_singleton.mp h, vlab'] at e
            exact Or.inl (hist.injective _ _ e).symm
      have nodup : (n.2 ++ [v]).Nodup := by
        refine List.nodup_append.mpr ⟨nbr.2.1, by simp, fun a ha b hb e => ?_⟩
        rw [List.mem_singleton.mp hb] at e
        rw [e] at ha
        have loop : S.G.adj y.val.1 y.val.1 := (adjacent _).mpr ⟨v, ha, vlab'⟩
        have := hist.tick loop
        unfold Tick at this
        omega
      -- the node of U(S.G, x) a step to `z` goes to
      have node : ∀ z, S.G.Next y.val.1 z → ∃ y' : (S.G.grow x).V, y'.val = (z, y.val.2 + 1) :=
        fun z h => ⟨⟨(z, y.val.2 + 1), Or.inr ⟨_, _, rfl, ⟨sp, path, len⟩, h⟩⟩, rfl⟩
      have steplab : ∀ z (y' : (S.G.grow x).V), y'.val = (z, y.val.2 + 1) →
          (S.grow x).label y' = S.label z ++ [time + 1] := by
        intro z y' e
        erw [grow_label]; rw [e, tlab]
        rfl
      obtain ⟨js, jstep, jsim, jlab⟩ := jump n.1 ext R'
      have targets : (⟨k, n.1, v :: past, false, time⟩ : Walker).targets (n.2 ++ [v]) =
          (n.2 ++ [v]).map (fun u => lab k n.1 u ++ [time + 1]) ++ [js.lab] := by
        simp [Walker.targets, Walker.label, jlab]
      refine ⟨sim₁, rfl, ?_, fun i hi => ?_, fun s' a => ?_⟩
      · -- each once
        rw [targets]
        refine List.nodup_append.mpr ⟨nodup_map_on nodup fun a ha b hb e => ?_, by simp,
          fun a ha b hb e => ?_⟩
        · exact R'.lab_inj a b (closed_lt a ha) (closed_lt b hb) (List.append_inj' e rfl).1
        · rw [List.mem_singleton.mp hb, jlab] at e
          obtain ⟨u, hu, rfl⟩ := List.mem_map.mp ha
          have len₁ : ∀ u ∈ n.2 ++ [v], (lab k n.1 u).length = k := fun u hu => by
            obtain ⟨z, hz⟩ := R'.exists_node u (closed_lt u hu)
            rw [← hz, hist.length]
          have := congrArg List.length e
          simp [len₁ u hu, len₁ v (by simp)] at this
      · have hi : i ≤ (n.2 ++ [v]).length := hi
        rw [targets]
        by_cases c : i < (n.2 ++ [v]).length
        · -- a step
          have hu : (n.2 ++ [v])[i] ∈ n.2 ++ [v] := List.getElem_mem c
          generalize hq : (n.2 ++ [v])[i] = q at hu
          have get : (n.2 ++ [v])[i]? = some q := by rw [List.getElem?_eq_getElem c, hq]
          have hql := closed_lt q hu
          obtain ⟨z, hz⟩ := R'.exists_node q hql
          have nz := (next z).mpr ⟨q, hu, hz.symm⟩
          obtain ⟨y', ey⟩ := node z nz
          refine ⟨.on S x y' (y.val.1 :: sp), .walk ndS (by rw [ey]; exact nz) (by rw [ey]), ?_, ?_⟩
          · have htake : (⟨k, n.1, v :: past, false, time⟩ : Walker).take (n.2 ++ [v]) i =
                ⟨k, n.1, q :: v :: past, decide (q ∈ v :: past), time + 1⟩ := by
              simp only [Walker.take, get]
            rw [htake]
            refine .on (S := S) (x := x) (y := y') (sp := y.val.1 :: sp) R' ?_ ?_ ?_ ?_ ?_ ?_
            · intro u h
              rcases List.mem_cons.mp h with rfl | h
              · exact hql
              · exact lt' u h
            · rw [List.map_cons, maps']
              show _ = S.label y'.val.1 :: List.map S.label (y.val.1 :: sp)
              rw [show y'.val.1 = z from congrArg Prod.fst ey, hz]
              rfl
            · rw [List.getLast_cons (by simp)]; exact xl'
            · rw [ey, depth]; simp
            · rw [steplab z y' ey, time_snoc]
            · rw [decide_eq_true_eq, List.nodup_cons]
              constructor
              · exact fun h c => c.1 h
              · exact fun h => Classical.byContradiction fun c => h ⟨c, nd⟩
          · rw [List.getElem?_append_left (by simpa using c), List.getElem?_map, get]
            show some _ = some ((S.grow x).label y')
            rw [steplab z y' ey, hz]
        · -- the jump
          have hi' : i = (n.2 ++ [v]).length := by omega
          have get : (n.2 ++ [v])[i]? = none := List.getElem?_eq_none (by omega)
          refine ⟨js, jstep, ?_, ?_⟩
          · have htake : (⟨k, n.1, v :: past, false, time⟩ : Walker).take (n.2 ++ [v]) i =
                ⟨k + 1, (n.1, fresh ((v :: past).getLast (by simp)) v time), [0], false, time + 1⟩ := by
              simp only [Walker.take, get]
            rw [htake]; exact jsim
          · rw [List.getElem?_append_right (by simp [hi'])]
            simp [hi']
      · -- every move of the rule is there
        rw [targets]
        cases a with
        | @walk _ _ _ y' _ _ nx dp =>
          refine List.mem_append_left _ (List.mem_map.mpr ?_)
          obtain ⟨u, hu, e⟩ := (next _).mp nx
          refine ⟨u, hu, ?_⟩
          show _ = (S.grow x).label y'
          rw [steplab y'.val.1 y' (Prod.ext rfl dp), e]
        | jump =>
          rw [step_determined reach .jump jstep (show _ = js.lab from (jump_lab _ _).trans (by
            rw [← tm, jlab]
            congr 1
            show S.label y.val.1 ++ [Total.time (S.label x) + 1 + y.val.2] = _
            rw [← vlab', ← tlab]))]
          exact List.mem_append_right _ (List.mem_singleton.mpr rfl)

/-- The walkers some run of choices gets to: from `init`, ask for the moves, take any. -/
inductive Run : Nat → Walker → Prop
  | init : Run 0 .init
  | take {n w} (h : Run n w) (i : Nat) : i ≤ w.moves.2.length → Run (n + 1) (w.moves.1.take w.moves.2 i)

/-- **Every run of the walker is a walk of the rule**, for up to 2³² − 1 moves. -/
theorem run_exact {n w} (h : Run n w) (bound : n < 2 ^ 32) :
    w.time = n ∧ ∃ s, Reach s ∧ Sim w s := by
  induction h with
  | init => exact ⟨rfl, _, .start, .start⟩
  | @take n w _ i hi ih =>
    obtain ⟨tm, s, reach, sim⟩ := ih (by omega)
    obtain ⟨_, mt, _, taken, _⟩ := exact_moves sim reach (by omega)
    obtain ⟨s', step, sim', _⟩ := taken i hi
    refine ⟨?_, s', reach.step step, sim'⟩
    have t' := step.tick
    have l := sim'.label
    have : ∀ {w' : Walker} {s'}, Sim w' s' → w'.time = Total.time s'.lab := by
      intro w' s' h
      cases h with
      | start => rfl
      | on _ _ _ _ _ t _ => exact t
    rw [this sim', t', ← this sim, tm]

/-- **And every walk of the rule is a run of the walker.** -/
theorem run_complete {n s} (h : After n s) (bound : n < 2 ^ 32) : ∃ w, Run n w ∧ Sim w s := by
  induction h with
  | start => exact ⟨_, .init, .start⟩
  | @step n s s' h a ih =>
    obtain ⟨w, run, sim⟩ := ih (by omega)
    obtain ⟨tm, _⟩ := run_exact run (by omega)
    obtain ⟨_, _, _, taken, all⟩ := exact_moves sim h.reach (by omega)
    obtain ⟨i, hi, e⟩ := List.mem_iff_getElem.mp (all s' a)
    have hi' : i ≤ w.moves.2.length := by
      simp [Walker.targets] at hi; omega
    obtain ⟨s'', step, sim', at_i⟩ := taken i hi'
    rw [List.getElem?_eq_getElem hi, e] at at_i
    rw [step_determined h.reach a step (Option.some.inj at_i)]
    exact ⟨_, .take run i hi', sim'⟩

/-! ## The pick -/

/-- Mojo's `random_ui64` draws a 64-bit word again while it is under `2^64 % n`, then takes
it mod `n`. The words kept fall into the `n` classes evenly: for each class `r` they are
`first + q * n`, one for each `q < 2^64 / n`. -/
theorem pick_even (n r : Nat) (hr : r < n) :
    ∃ first, ∀ x, (2 ^ 64 % n ≤ x ∧ x < 2 ^ 64 ∧ x % n = r) ↔
      ∃ q, q < 2 ^ 64 / n ∧ x = first + q * n := by
  have hn : 0 < n := by omega
  generalize hM : 2 ^ 64 = M
  have split : M = M % n + M / n * n := by rw [Nat.mul_comm]; exact (Nat.mod_add_div M n).symm
  have tl : M % n < n := Nat.mod_lt _ hn
  generalize ht : M % n = t at split tl
  generalize hK : M / n = K at split
  -- the least word kept in class r
  let first := t + (r + n - t) % n
  have off : (r + n - t) % n < n := Nat.mod_lt _ hn
  have fr : first % n = r := by
    show (t + (r + n - t) % n) % n = r
    rw [Nat.add_mod_mod, show t + (r + n - t) = r + n by omega, Nat.add_mod_right,
      Nat.mod_eq_of_lt hr]
  refine ⟨first, fun x => ⟨fun ⟨lo, hi, xr⟩ => ?_, fun ⟨q, hq, e⟩ => ?_⟩⟩
  · have ge : first ≤ x := by
      apply Classical.byContradiction
      intro c
      have h1 : x - t < (r + n - t) % n := by omega
      have h2 : (t + (x - t)) % n = r := by rw [show t + (x - t) = x by omega]; exact xr
      -- two residues that agree after adding `t` agree
      have wrap : ∀ y, y < n → (y + t) % n = if y + t < n then y + t else y + t - n := by
        intro y hy
        split
        · exact Nat.mod_eq_of_lt (by assumption)
        · rw [Nat.mod_eq_sub_mod (by omega), Nat.mod_eq_of_lt (by omega)]
      have h3 : ((x - t) % n + t) % n = ((r + n - t) % n + t) % n := by
        rw [Nat.mod_add_mod, Nat.add_comm (x - t), h2, Nat.add_comm _ t]; exact fr.symm
      rw [wrap _ (Nat.mod_lt _ hn), wrap _ off] at h3
      have : (x - t) % n ≤ x - t := Nat.mod_le _ _
      have : (x - t) % n < n := Nat.mod_lt _ hn
      split at h3 <;> split at h3 <;> omega
    have d : (x - first) % n = 0 :=
      Nat.sub_mod_eq_zero_of_mod_eq (by rw [xr, fr])
    have ex : x = first + (x - first) / n * n := by
      have := Nat.div_add_mod (x - first) n
      rw [d, Nat.mul_comm] at this
      omega
    refine ⟨(x - first) / n, ?_, ex⟩
    apply Nat.lt_of_mul_lt_mul_right (a := n)
    have : t ≤ first := by show t ≤ t + _; omega
    omega
  · subst e
    have : (q + 1) * n ≤ K * n := Nat.mul_le_mul_right n hq
    rw [Nat.add_mul, Nat.one_mul] at this
    refine ⟨by show t ≤ t + _ + _; omega, by show t + _ + q * n < M; omega, ?_⟩
    rw [Nat.add_mul_mod_self_right, fr]

end Walking
end Unfolding

#print axioms Unfolding.Walking.exact_moves
#print axioms Unfolding.Walking.run_exact
#print axioms Unfolding.Walking.run_complete
#print axioms Unfolding.Walking.pick_even
