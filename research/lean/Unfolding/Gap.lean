import Unfolding.Rooted

/-!
**The gap-free conjecture is false.** In G₆ of the history 0^ω there are vertices `b`, `t`
with paths from `b` to `t` of lengths 1 and 7, but none of length 3 or 5.

The graphs are computed (`Fin.unfold`), and the computation is proved to model the
definitions of `Basic.lean` (`Models.grow`). The final evaluations use `native_decide`,
so these two theorems also trust the Lean compiler.
-/

namespace Unfolding
namespace Gap

open Graph

/-- A finite graph on `0 .. n - 1`, by neighbour lists. -/
structure Fin where
  n : Nat
  nbr : Nat → List Nat

/-- The graph of `F`, rooted at `r`. -/
def Fin.graph (F : Fin) (r : Nat) : Graph where
  V := { v : Nat // v < F.n }
  adj a b := b.val ∈ F.nbr a.val
  start a := a.val = r

/-! ### All paths -/

/-- Depth-first search from the path `v :: p`: bit `d` of entry `w` of the result
records a path of length `d` that ends at `w`. -/
def dfs (F : Fin) : Nat → Nat → List Nat → Array Nat → Array Nat
  | 0, _, _, acc => acc
  | fuel + 1, v, p, acc =>
    (F.nbr v).foldl
      (fun a w => if w < F.n ∧ w ∉ v :: p then dfs F fuel w (v :: p) a else a)
      (acc.modify v (· ||| 1 <<< p.length))

/-- The path lengths below `k` to each vertex, as bit masks. With `k = n + 1` these
are the sets D(v). -/
def search (F : Fin) (r k : Nat) : Array Nat := dfs F k r [] (Array.replicate F.n 0)

def bit (a : Array Nat) (w d : Nat) : Bool := (a[w]?.getD 0).testBit d

/-- `Ext F k v p w d`: in fewer than `k` further steps the path `v :: p` can be
continued to a path of length `d` that ends at `w`. -/
def Ext (F : Fin) : Nat → Nat → List Nat → Nat → Nat → Prop
  | 0, _, _, _, _ => False
  | k + 1, v, p, w, d =>
    (w = v ∧ d = p.length) ∨ ∃ u ∈ F.nbr v, (u < F.n ∧ u ∉ v :: p) ∧ Ext F k u (v :: p) w d

theorem size_foldl {α} (f : Array Nat → α → Array Nat) (h : ∀ a x, (f a x).size = a.size) :
    ∀ (l : List α) a, (l.foldl f a).size = a.size
  | [], _ => rfl
  | x :: l, a => by rw [List.foldl_cons, size_foldl f h l, h]

theorem size_dfs (F : Fin) : ∀ k v p acc, (dfs F k v p acc).size = acc.size
  | 0, _, _, _ => rfl
  | k + 1, v, p, acc => by
    rw [dfs, size_foldl, Array.size_modify]
    intro a x
    split
    · exact size_dfs F k _ _ _
    · rfl

theorem bit_mark (a : Array Nat) (v i w d : Nat) (hv : v < a.size) :
    bit (a.modify v (· ||| 1 <<< i)) w d = true ↔ bit a w d = true ∨ (w = v ∧ d = i) := by
  simp only [bit, Array.getElem?_modify]
  by_cases h : v = w
  · subst h
    simp only [↓reduceIte, Array.getElem?_eq_getElem hv, Option.map_some, Option.getD_some,
      Nat.testBit_or, Bool.or_eq_true, Nat.one_shiftLeft, Nat.testBit_two_pow,
      decide_eq_true_eq, true_and]
    exact or_congr Iff.rfl eq_comm
  · simp [h, Ne.symm h]

theorem bit_foldl {α} (f : Array Nat → α → Array Nat) (P : α → Prop) (w d n : Nat)
    (size : ∀ a x, (f a x).size = a.size)
    (spec : ∀ a x, a.size = n → (bit (f a x) w d = true ↔ bit a w d = true ∨ P x)) :
    ∀ (l : List α) a, a.size = n →
      (bit (l.foldl f a) w d = true ↔ bit a w d = true ∨ ∃ x ∈ l, P x)
  | [], _, _ => by simp
  | x :: l, a, h => by
    rw [List.foldl_cons, bit_foldl f P w d n size spec l _ (by rw [size, h]), spec a x h]
    simp [or_assoc]

theorem bit_dfs (F : Fin) (w d : Nat) : ∀ k v p acc, acc.size = F.n → v < F.n →
    (bit (dfs F k v p acc) w d = true ↔ bit acc w d = true ∨ Ext F k v p w d)
  | 0, _, _, _, _, _ => by simp [dfs, Ext]
  | k + 1, v, p, acc, size, hv => by
    rw [dfs, bit_foldl _ (fun u => (u < F.n ∧ u ∉ v :: p) ∧ Ext F k u (v :: p) w d) w d F.n,
      bit_mark _ _ _ _ _ (size ▸ hv), Ext, or_assoc]
    · intro a x
      split
      · exact size_dfs F _ _ _ _
      · rfl
    · intro a x ha
      split
      · rename_i h
        rw [bit_dfs F w d k x (v :: p) a ha h.1]
        simp only [h, not_false_eq_true, and_true, true_and]
      · rename_i h
        simp only [h, false_and, or_false]
    · rw [Array.size_modify, size]

/-! ### The search finds exactly the paths -/

variable {F : Fin} {r : Nat}

/-- What the search reports is a path. -/
theorem Ext.sound : ∀ k (v : (F.graph r).V) (p : List (F.graph r).V) (w d : Nat),
    (F.graph r).IsPath (v :: p) → Ext F k v.val (p.map (·.val)) w d →
    ∃ h : w < F.n, (F.graph r).HasPath ⟨w, h⟩ d
  | 0, _, _, _, _, _, e => e.elim
  | k + 1, v, p, w, d, path, e => by
    rcases e with ⟨rfl, rfl⟩ | ⟨u, hu, ⟨lt, new⟩, e⟩
    · exact ⟨v.property, p, path, by simp⟩
    · refine Ext.sound k ⟨u, lt⟩ (v :: p) w d (.step path hu ?_) e
      intro m
      exact new (List.mem_map.mpr ⟨_, m, rfl⟩)

theorem Ext.here (k v : Nat) (p : List Nat) : Ext F (k + 1) v p v p.length :=
  Or.inl ⟨rfl, rfl⟩

/-- Every path is reached by the search. `Reach` is stated for the whole path, so that
the induction can follow `IsPath`. -/
theorem reach (s : (F.graph r).V) (_hs : s.val = r) :
    ∀ l, (F.graph r).IsPath l → ∀ (w : (F.graph r).V) t, l = w :: t →
      ∀ k (W D : Nat),
        Ext F k w.val (t.map (·.val)) W D → Ext F (k + t.length) r [] W D := by
  intro l path
  induction path with
  | @start x sx =>
    intro w t e k W D h
    cases e
    have : x.val = r := sx
    simpa [this] using h
  | @step u x t _ a new ih =>
    intro w t' e k W D h
    cases e
    have := ih u t rfl (k + 1) W D (Or.inr ⟨x.val, a, ⟨x.property, ?_⟩, h⟩)
    · rwa [List.length_cons, show k + (t.length + 1) = k + 1 + t.length by omega]
    · intro (m : x.val ∈ (u :: t).map (·.val))
      obtain ⟨y, hy, ey⟩ := List.mem_map.mp m
      exact new (Subtype.ext ey ▸ hy)

theorem Ext.lt : ∀ k v p w d, Ext F k v p w d → d < p.length + k
  | 0, _, _, _, _, e => e.elim
  | k + 1, v, p, w, d, e => by
    rcases e with ⟨_, rfl⟩ | ⟨u, _, _, e⟩
    · omega
    · have := Ext.lt k u (v :: p) w d e
      simp only [List.length_cons] at this; omega

theorem Ext.mono (j w d : Nat) : ∀ k v p, Ext F k v p w d → Ext F (k + j) v p w d
  | 0, _, _, h => h.elim
  | k + 1, v, p, h => by
    rw [Nat.add_right_comm]
    rcases h with h | ⟨u, hu, c, h⟩
    · exact Or.inl h
    · exact Or.inr ⟨u, hu, c, Ext.mono j w d k _ _ h⟩

/-- **The search is correct**: bit `d` of entry `w` is set iff some path of length
`d < k` goes from `r` to `w`. -/
theorem search_spec (hr : r < F.n) (k : Nat) (w : (F.graph r).V) (d : Nat) :
    bit (search F r k) w.val d = true ↔ (F.graph r).HasPath w d ∧ d < k := by
  have empty : bit (Array.replicate F.n 0) w.val d = false := by
    simp [bit, w.property]
  rw [search, bit_dfs F w.val d _ r [] _ (by simp) hr, empty]
  simp only [Bool.false_eq_true, false_or]
  constructor
  · intro e
    have root : (F.graph r).IsPath [⟨r, hr⟩] := .start rfl
    exact ⟨(Ext.sound _ ⟨r, hr⟩ [] w.val d root e).2, by simpa using Ext.lt _ _ _ _ _ e⟩
  · intro ⟨⟨l, p, len⟩, lt⟩
    have h := reach (F := F) (r := r) ⟨r, hr⟩ rfl _ p w l rfl 1 w.val d
      (Or.inl ⟨rfl, by simpa using len.symm⟩)
    have len' : l.length = d := len
    have := Ext.mono (k - (1 + l.length)) w.val d _ _ _ h
    rwa [show 1 + l.length + (k - (1 + l.length)) = k by omega] at this

theorem path_short {l : List (F.graph r).V} (p : (F.graph r).IsPath l) : l.length ≤ F.n := by
  have d : (l.map (·.val)).Nodup :=
    pairwise_map_of_inj (fun _ _ h => Subtype.ext h) p.nodup
  have s : l.map (·.val) ⊆ List.range F.n := by
    intro x hx
    obtain ⟨y, _, rfl⟩ := List.mem_map.mp hx
    exact List.mem_range.mpr y.property
  simpa using d.length_le_of_subset s

theorem length_lt (w : (F.graph r).V) (d : Nat) (h : (F.graph r).HasPath w d) : d < F.n := by
  obtain ⟨l, p, len⟩ := h
  have := path_short p
  have : l.length = d := len
  simp only [List.length_cons] at *; omega

/-! ### The computed unfolding -/

/-- `v ∈ N[u]`. -/
def next (F : Fin) (u v : Nat) : Bool := v == u || (F.nbr u).contains v

def present (F : Fin) (r : Nat) (D : Array Nat) (d v : Nat) : Bool :=
  (d == 0 && v == r) ||
  (d != 0 && (List.range F.n).any fun u => bit D u (d - 1) && next F u v)

/-- The nodes (v, d) of U(F, r), ordered by depth and then by vertex. -/
def nodes (F : Fin) (r : Nat) (D : Array Nat) : List (Nat × Nat) :=
  (List.range (F.n + 1)).flatMap fun d =>
    ((List.range F.n).filter (present F r D d)).map (·, d)

def arrow (F : Fin) (D : Array Nat) (a b : Nat × Nat) : Bool :=
  b.2 == a.2 + 1 && bit D a.1 a.2 && next F a.1 b.1

def joined (F : Fin) (D : Array Nat) (N : Array (Nat × Nat)) (i j : Nat) : Bool :=
  arrow F D (N[i]?.getD (0, 0)) (N[j]?.getD (0, 0)) ||
  arrow F D (N[j]?.getD (0, 0)) (N[i]?.getD (0, 0))

def build (F : Fin) (D : Array Nat) (N : Array (Nat × Nat)) : Fin :=
  let adj := (Array.range N.size).map fun i => (List.range N.size).filter (joined F D N i)
  { n := N.size, nbr := fun i => adj[i]?.getD [] }

/-- U(F, r), arrows forgotten. -/
def unfold (F : Fin) (r : Nat) : Fin :=
  let D := search F r (F.n + 1)
  build F D (nodes F r D).toArray

theorem mem_build (F : Fin) (D : Array Nat) (N : Array (Nat × Nat)) (i j : Nat) (hi : i < N.size) :
    j ∈ (build F D N).nbr i ↔ j < N.size ∧ joined F D N i j = true := by
  simp [build, hi, List.mem_filter]

theorem mem_nodes (F : Fin) (r : Nat) (D : Array Nat) (v d : Nat) :
    (v, d) ∈ nodes F r D ↔ d < F.n + 1 ∧ v < F.n ∧ present F r D d v = true := by
  simp only [nodes, List.mem_flatMap, List.mem_map, List.mem_filter, List.mem_range,
    Prod.mk.injEq]
  constructor
  · rintro ⟨_, hd, _, ⟨hv, p⟩, rfl, rfl⟩
    exact ⟨hd, hv, p⟩
  · intro ⟨hd, hv, p⟩
    exact ⟨d, hd, v, ⟨hv, p⟩, rfl, rfl⟩

theorem nodup_nodes (F : Fin) (r : Nat) (D : Array Nat) : (nodes F r D).Nodup := by
  refine List.pairwise_flatMap.mpr ⟨fun d _ => ?_, ?_⟩
  · exact pairwise_map_of_inj (fun _ _ h => (Prod.mk.inj h).1) (List.nodup_range.filter _)
  · refine List.nodup_range.imp fun ne x hx y hy e => ne ?_
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hy
    exact (Prod.mk.inj e).2

/-! ### It models the definition -/

/-- From every root, the path lengths to every vertex have no holes of the right parity. -/
def GapFree (G : Graph) : Prop :=
  ∀ (r v : G.V) (d k e : Nat), (G.at_ r).HasPath v d → (G.at_ r).HasPath v e →
    d ≤ k → k ≤ e → k % 2 = d % 2 → (G.at_ r).HasPath v k

/-- `F` is the graph `G`, up to renaming the vertices. -/
structure Models (G : Graph) (F : Fin) where
  f : { v : Nat // v < F.n } → G.V
  inj : ∀ a b, f a = f b → a = b
  surj : ∀ y, ∃ x, f x = y
  adj : ∀ a b, G.adj (f a) (f b) ↔ b.val ∈ F.nbr a.val

theorem Models.hasPath {G : Graph} {F : Fin} (m : Models G F) (r w : { v : Nat // v < F.n })
    (d : Nat) : (G.at_ (m.f r)).HasPath (m.f w) d ↔ (F.graph r.val).HasPath w d := by
  let to : Hom (F.graph r.val) (G.at_ (m.f r)) :=
    ⟨m.f, m.inj, fun a b h => (m.adj a b).mpr h, fun a (h : a.val = r.val) =>
      congrArg m.f (Subtype.ext h)⟩
  constructor
  · intro h
    let g : G.V → { v : Nat // v < F.n } := fun y => Classical.choose (m.surj y)
    have fg : ∀ y, m.f (g y) = y := fun y => Classical.choose_spec (m.surj y)
    have gf : ∀ x, g (m.f x) = x := fun x => m.inj _ _ (fg _)
    let back : Hom (G.at_ (m.f r)) (F.graph r.val) :=
      ⟨g, fun a b h => (fg a).symm.trans ((congrArg m.f h).trans (fg b)),
        fun a b h => (m.adj (g a) (g b)).mp ((fg a).symm ▸ (fg b).symm ▸ h),
        fun a (h : a = m.f r) =>
          show (g a).val = r.val from congrArg Subtype.val ((congrArg g h).trans (gf r))⟩
    have h' := back.hasPath h
    have e : back.f (m.f w) = w := gf w
    rwa [e] at h'
  · exact to.hasPath

/-- The computed unfolding models U(G, r). -/
theorem Models.growDepth {G : Graph} {F : Fin} (m : Models G F) (r : { v : Nat // v < F.n }) :
    ∃ m' : Models (G.grow (m.f r)) (unfold F r.val), ∀ i, (m'.f i).val.2 =
      ((nodes F r.val (search F r.val (F.n + 1))).toArray[i.val]?.getD (0, 0)).2 := by
  let D := search F r.val (F.n + 1)
  let N := (nodes F r.val D).toArray
  -- the sets D(v) are right
  have spec : ∀ (u : { v : Nat // v < F.n }) d,
      bit D u.val d = true ↔ (G.at_ (m.f r)).HasPath (m.f u) d := by
    intro u d
    rw [m.hasPath, search_spec r.property (F.n + 1) u d]
    exact ⟨fun h => h.1, fun h => ⟨h, Nat.lt_succ_of_lt (length_lt u d h)⟩⟩
  have nxt : ∀ u v : { v : Nat // v < F.n },
      next F u.val v.val = true ↔ (G.at_ (m.f r)).Next (m.f u) (m.f v) := by
    intro u v
    have e : m.f v = m.f u ↔ v.val = u.val :=
      ⟨fun h => congrArg Subtype.val (m.inj _ _ h), fun h => congrArg m.f (Subtype.ext h)⟩
    simp only [next, Graph.Next, Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]
    exact or_congr e.symm (m.adj u v).symm
  have isNode : ∀ (v : { v : Nat // v < F.n }) d,
      (v.val, d) ∈ nodes F r.val D ↔ (G.at_ (m.f r)).Node (m.f v) d := by
    intro v d
    rw [mem_nodes]
    have start : (G.at_ (m.f r)).start (m.f v) ↔ v.val = r.val :=
      ⟨fun h => congrArg Subtype.val (m.inj _ _ h), fun h => congrArg m.f (Subtype.ext h)⟩
    simp only [present, Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, bne_iff_ne,
      List.any_eq_true, List.mem_range, Graph.Node, start, v.property, true_and]
    constructor
    · rintro ⟨_, h | ⟨nz, u, hu, p, n⟩⟩
      · exact Or.inl h
      · exact Or.inr ⟨m.f ⟨u, hu⟩, d - 1, by omega, (spec ⟨u, hu⟩ _).mp p, (nxt ⟨u, hu⟩ v).mp n⟩
    · rintro (⟨rfl, h⟩ | ⟨y, e, rfl, p, n⟩)
      · exact ⟨by omega, Or.inl ⟨rfl, h⟩⟩
      · obtain ⟨u, rfl⟩ := m.surj y
        have p' := (spec u e).mpr p
        have short := length_lt (r := r.val) u e ((m.hasPath r u e).mp p)
        refine ⟨by omega, Or.inr ⟨by omega, u.val, u.property, ?_, (nxt u v).mpr n⟩⟩
        simpa using p'
  have get : ∀ i (h : i < N.size), N[i]?.getD (0, 0) = N[i] := by
    intro i h; simp [h]
  have valid : ∀ i (h : i < N.size), (N[i]).1 < F.n ∧ N[i] ∈ nodes F r.val D := by
    intro i h
    have mem : N[i] ∈ nodes F r.val D := Array.mem_toList_iff.mpr (Array.getElem_mem h)
    exact ⟨((mem_nodes F r.val D _ _).mp mem).2.1, mem⟩
  have size : (unfold F r.val).n = N.size := rfl
  let vert : (i : { v : Nat // v < (unfold F r.val).n }) → { v : Nat // v < F.n } :=
    fun i => ⟨(N[i.val]'i.property).1, (valid _ i.property).1⟩
  let f : { v : Nat // v < (unfold F r.val).n } → (G.grow (m.f r)).V := fun i =>
    ⟨(m.f (vert i), (N[i.val]'i.property).2), (isNode (vert i) _).mp (valid _ i.property).2⟩
  have nodup : (nodes F r.val D).Nodup := nodup_nodes F r.val D
  refine ⟨⟨f, ?_, ?_, ?_⟩, fun i => ?depth⟩
  case depth =>
    show (N[i.val]'i.property).2 = (N[i.val]?.getD (0, 0)).2
    rw [get _ i.property]
  · intro a b h
    have h' : (m.f (vert a), (N[a.val]'a.property).2) = (m.f (vert b), (N[b.val]'b.property).2) :=
      congrArg Subtype.val h
    have h1 := (Prod.mk.inj h').1
    have h2 := (Prod.mk.inj h').2
    have e : N[a.val]'a.property = N[b.val]'b.property :=
      Prod.ext (congrArg Subtype.val (m.inj _ _ h1) :) h2
    exact Subtype.ext ((List.getElem_inj nodup).mp e)
  · intro ⟨⟨y, d⟩, node⟩
    obtain ⟨v, rfl⟩ := m.surj y
    have mem := (isNode v d).mpr node
    obtain ⟨i, hi, e⟩ := List.getElem_of_mem mem
    have hi' : i < N.size := by rw [List.size_toArray]; exact hi
    have e' : N[i]'hi' = (v.val, d) := e
    have ev : vert ⟨i, hi'⟩ = v := Subtype.ext (congrArg (fun q : Nat × Nat => q.1) e')
    have ed : (N[i]'hi').2 = d := congrArg (fun q : Nat × Nat => q.2) e'
    exact ⟨⟨i, hi'⟩, Subtype.ext (show (m.f (vert ⟨i, hi'⟩), (N[i]'hi').2) = (m.f v, d) by
      rw [ev, ed])⟩
  · intro a b
    have one : ∀ a b : { v : Nat // v < (unfold F r.val).n },
        (G.at_ (m.f r)).unfold.adj (f a) (f b) ↔
          arrow F D (N[a.val]'a.property) (N[b.val]'b.property) = true := by
      intro a b
      simp only [arrow, Bool.and_eq_true, beq_iff_eq, and_assoc]
      exact and_congr Iff.rfl (and_congr (spec (vert a) _).symm (nxt (vert a) (vert b)).symm)
    show (_ ∨ _) ↔ b.val ∈ (build F D N).nbr a.val
    rw [mem_build F D N _ _ a.property, joined, get _ a.property, get _ b.property,
      Bool.or_eq_true, one a b, one b a]
    exact ⟨fun h => ⟨b.property, h⟩, fun h => h.2⟩

theorem Models.grow {G : Graph} {F : Fin} (m : Models G F) (r : { v : Nat // v < F.n }) :
    Nonempty (Models (G.grow (m.f r)) (unfold F r.val)) :=
  let ⟨m', _⟩ := m.growDepth r
  ⟨m'⟩

/-! ### The history 0^ω -/

/-- One vertex. -/
def one : Fin := { n := 1, nbr := fun _ => [] }

def pointModel : Models Graph.point one where
  f _ := ()
  inj a b _ := by
    have := a.property; have := b.property
    simp only [one] at *; exact Subtype.ext (by omega)
  surj _ := ⟨⟨0, Nat.one_pos⟩, rfl⟩
  adj _ _ := by simp [Graph.point, one]

/-- G_{k+1} of the history 0^ω: the origin is node 0. -/
def zero : Nat → Fin
  | 0 => one
  | k + 1 => unfold (zero k) 0

/-! ### The counterexample -/

/-- Bit mask of the path lengths below 8 from `b` to `t`. -/
def short (F : Fin) (b t : Nat) : Nat := (search F b 8)[t]?.getD 0

/-- Read the four lengths off a finite model. -/
theorem gap_of {G : Graph} {F : Fin} (m : Models G F) (b t : Nat) (hb : b < F.n) (ht : t < F.n)
    (h1 : bit (search F b 8) t 1 = true) (h7 : bit (search F b 8) t 7 = true)
    (h3 : bit (search F b 8) t 3 = false) (h5 : bit (search F b 8) t 5 = false) :
    ∃ r v : G.V, (G.at_ r).HasPath v 1 ∧ (G.at_ r).HasPath v 7 ∧
      ¬ (G.at_ r).HasPath v 3 ∧ ¬ (G.at_ r).HasPath v 5 := by
  have s := search_spec (F := F) hb 8 ⟨t, ht⟩
  have p := m.hasPath ⟨b, hb⟩ ⟨t, ht⟩
  refine ⟨m.f ⟨b, hb⟩, m.f ⟨t, ht⟩, (p 1).mpr ((s 1).mp h1).1, (p 7).mpr ((s 7).mp h7).1,
    fun h => ?_, fun h => ?_⟩
  · exact Bool.false_ne_true (h3.symm.trans ((s 3).mpr ⟨(p 3).mp h, by omega⟩))
  · exact Bool.false_ne_true (h5.symm.trans ((s 5).mpr ⟨(p 5).mp h, by omega⟩))

/-- Node 0 is a node of every computed unfolding, so it can be the next root. -/
theorem zero_pos : 0 < (zero 1).n ∧ 0 < (zero 2).n ∧ 0 < (zero 3).n ∧ 0 < (zero 4).n := by
  native_decide

/-- The 6th graph of the history 0^ω exists, and `zero 5` models it. -/
theorem sixth : ∃ G : Graph, Rooted 5 G ∧ Nonempty (Models G (zero 5)) := by
  have step : ∀ k G, Rooted k G → Nonempty (Models G (zero k)) → 0 < (zero k).n →
      ∃ H, Rooted (k + 1) H ∧ Nonempty (Models H (zero (k + 1))) :=
    fun k G h ⟨m⟩ pos => ⟨_, .step h (m.f ⟨0, pos⟩), m.grow ⟨0, pos⟩⟩
  obtain ⟨p1, p2, p3, p4⟩ := zero_pos
  obtain ⟨_, h1, m1⟩ := step 0 _ .point ⟨pointModel⟩ Nat.one_pos
  obtain ⟨_, h2, m2⟩ := step 1 _ h1 m1 p1
  obtain ⟨_, h3, m3⟩ := step 2 _ h2 m2 p2
  obtain ⟨_, h4, m4⟩ := step 3 _ h3 m3 p3
  obtain ⟨_, h5, m5⟩ := step 4 _ h4 m4 p4
  exact ⟨_, h5, m5⟩

/-- Nodes 1102 and 1149 of `zero 5`, the depth words 0,1,2,3,3,23 and 0,1,2,2,4,24. -/
theorem computed :
    (zero 5).n = 1189 ∧
    bit (search (zero 5) 1102 8) 1149 1 = true ∧ bit (search (zero 5) 1102 8) 1149 7 = true ∧
    bit (search (zero 5) 1102 8) 1149 3 = false ∧ bit (search (zero 5) 1102 8) 1149 5 = false := by
  native_decide

/-- **The gap-free conjecture is false**: some graph of some history has a root and a
vertex joined by paths of lengths 1 and 7, but not 3 or 5. -/
theorem not_gap_free :
    ∃ G : Graph, Rooted 5 G ∧ ∃ r v : G.V,
      (G.at_ r).HasPath v 1 ∧ (G.at_ r).HasPath v 7 ∧
      ¬ (G.at_ r).HasPath v 3 ∧ ¬ (G.at_ r).HasPath v 5 := by
  obtain ⟨G, h, ⟨m⟩⟩ := sixth
  obtain ⟨n, h1, h7, h3, h5⟩ := computed
  exact ⟨G, h, gap_of m 1102 1149 (by omega) (by omega) h1 h7 h3 h5⟩

theorem sixth_not_gapFree : ∃ G : Graph, Rooted 5 G ∧ ¬ GapFree G := by
  obtain ⟨G, h, r, v, h1, h7, h3, _⟩ := not_gap_free
  exact ⟨G, h, fun free => h3 (free r v 1 3 7 h1 h7 (by omega) (by omega) rfl)⟩

#print axioms sixth_not_gapFree

/-! ### The letter rule fails -/

theorem computed_neighbours :
    ((zero 5).nbr 1149).all (fun u => !bit (search (zero 5) 1102 8) u 3 && decide (u < 1189)) ∧
    bit (search (zero 5) 1102 8) 1149 3 = false := by
  native_decide

/-- In G₇ = U(G₆, b) the node (t, 4) is missing, although t has paths of lengths 1
and 7: the letter rule, which assumes gap-freeness, predicts it. -/
theorem letter_rule_fails :
    ∃ G : Graph, Rooted 5 G ∧ ∃ r v : G.V,
      (G.at_ r).HasPath v 1 ∧ (G.at_ r).HasPath v 7 ∧ ¬ (G.at_ r).Node v 4 := by
  obtain ⟨G, h, ⟨m⟩⟩ := sixth
  obtain ⟨n, h1, h7, _, _⟩ := computed
  obtain ⟨around, self⟩ := computed_neighbours
  have hb : 1102 < (zero 5).n := by omega
  have ht : 1149 < (zero 5).n := by omega
  have s := search_spec (F := zero 5) hb 8
  have p := m.hasPath ⟨1102, hb⟩
  refine ⟨G, h, m.f ⟨1102, hb⟩, m.f ⟨1149, ht⟩, (p _ 1).mpr ((s ⟨1149, ht⟩ 1).mp h1).1,
    (p _ 7).mpr ((s ⟨1149, ht⟩ 7).mp h7).1, ?_⟩
  rintro (⟨zero4, _⟩ | ⟨y, d, e, path, step⟩)
  · exact absurd zero4 (by decide)
  obtain rfl : d = 3 := by omega
  obtain ⟨u, rfl⟩ := m.surj y
  have found := (s u 3).mpr ⟨(p u 3).mp path, by omega⟩
  rcases step with same | adj
  · obtain rfl : (⟨1149, ht⟩ : { v // v < (zero 5).n }) = u := m.inj _ _ same
    exact Bool.false_ne_true (self.symm.trans found)
  · -- `u` is a neighbour of `t`
    have back : G.adj (m.f ⟨1149, ht⟩) (m.f u) := h.symm _ _ adj
    have mem := (m.adj _ _).mp back
    have := List.all_eq_true.mp around u.val mem
    rw [found] at this
    exact Bool.false_ne_true this

/-! ### Unfolding does not preserve gap-freeness -/

/-- The domino (2 by 3 grid): `0 1 2` above `3 4 5`. -/
def domino : Fin where
  n := 6
  nbr v := [[1, 3], [0, 2, 4], [1, 5], [0, 4], [1, 3, 5], [2, 4]][v]?.getD []

def dominoModel : Models (domino.graph 0) domino where
  f x := x
  inj _ _ h := h
  surj x := ⟨x, rfl⟩
  adj _ _ := Iff.rfl

theorem domino_table :
    ∀ r ∈ List.range 6, ∀ v ∈ List.range 6, ∀ d ∈ List.range 6, ∀ k ∈ List.range 6,
    ∀ e ∈ List.range 6,
      bit (search domino r 7) v d = true → bit (search domino r 7) v e = true →
      d ≤ k → k ≤ e → k % 2 = d % 2 → bit (search domino r 7) v k = true := by
  native_decide

theorem domino_gapFree : GapFree (domino.graph 0) := by
  intro r v d k e hd he dk ke par
  have p := fun n => dominoModel.hasPath r v n
  have hd' := (p d).mp hd
  have he' := (p e).mp he
  have d6 : d < 6 := length_lt (r := r.val) v d hd'
  have e6 : e < 6 := length_lt (r := r.val) v e he'
  have s := fun n => search_spec (F := domino) r.property 7 v n
  refine (p k).mpr ((s k).mp ?_).1
  have m : ∀ n, n < 6 → n ∈ List.range 6 := fun _ => List.mem_range.mpr
  exact domino_table r.val (m _ r.property) v.val (m _ v.property) d (m _ d6) k (m _ (by omega)) e (m _ e6)
    ((s d).mpr ⟨hd', by omega⟩) ((s e).mpr ⟨he', by omega⟩) dk ke par

/-- Nodes 19 and 22 of U(domino, 1) are (3, 4) and (0, 5). -/
theorem domino_computed :
    (unfold domino 1).n = 32 ∧
    bit (search (unfold domino 1) 19 8) 22 1 = true ∧
    bit (search (unfold domino 1) 19 8) 22 5 = true ∧
    bit (search (unfold domino 1) 19 8) 22 3 = false := by
  native_decide

/-- **U does not preserve gap-freeness.** -/
theorem domino_unfolds_to_a_gap : ¬ GapFree ((domino.graph 0).grow ⟨1, by decide⟩) := by
  intro free
  obtain ⟨m⟩ := dominoModel.grow ⟨1, by decide⟩
  obtain ⟨n, h1, h5, h3⟩ := domino_computed
  have b : 19 < (unfold domino 1).n := by omega
  have t : 22 < (unfold domino 1).n := by omega
  have s := search_spec (F := unfold domino 1) b 8 ⟨22, t⟩
  have p := m.hasPath ⟨19, b⟩ ⟨22, t⟩
  have := free (m.f ⟨19, b⟩) (m.f ⟨22, t⟩) 1 3 5 ((p 1).mpr ((s 1).mp h1).1)
    ((p 5).mpr ((s 5).mp h5).1) (by omega) (by omega) rfl
  exact Bool.false_ne_true (h3.symm.trans ((s 3).mpr ⟨(p 3).mp this, by omega⟩))

end Gap
end Unfolding
