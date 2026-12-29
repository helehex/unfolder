# The Lean core

`lake build` from `research/lean` (Lean 4.33.0, no Mathlib). No `sorry`; the only
axioms are Lean's standard `propext`, `Classical.choice` and `Quot.sound`, except in
`Gap.lean` and one theorem of `Origin.lean`, which also use `native_decide`.

| File | Contents |
| --- | --- |
| `Basic.lean` | the definitions: `Graph`, `unfold`, `forget`, `everywhere`. Start here |
| `Growth.lean` | histories; Theorems A to C |
| `Lattice.lean` | the lattice L(M, H); Lemmas 0 to 2 |
| `Rooted.lean` | `at_` and `grow` (one rooted step); Theorem D, given one starting lattice |
| `Start.lean` | that starting lattice, by hand; `TwoColoured`, `Rooted.twoColoured` |
| `Rate.lean` | each step almost squares the size |
| `Criterion.lean`, `Tame.lean` | what growth uses; the tame cases |
| `NoStay.lean` | unfolding without stays |
| `Cover.lean` | independent sets bound paths, and lift through one unfolding ([`window.md`](../../docs/paths/window.md)) |
| `Memories.lean` | the two repeated edge rules; splicing into trails |
| `Trails.lean` | repeated directed edge: D(u) is every length from d to A − d (`arcLengths_iff`) |
| `Gap.lean`, `Origin.lean` | gap-free: false in general; the reduction at the origin |
| `Join.lean` | every root at once: no time of a path's end is skipped ([`../../docs/join.md`](../../docs/walks/join.md)) |
| `Total.lean` | the total unfolding: the walks, their labels and their merge ([`../../docs/total-unfolding.md`](../../docs/rule/total-unfolding.md)) |
| `Walker.lean` | the even-choice walker as a program, proved to give the rule's moves, each once ([`../../docs/rule/total-unfolding.md`](../../docs/rule/total-unfolding.md), "The walker is exact") |
| `Check.lean` | an executable test of the lasso rule: `check w` says yes exactly when some walk of the total unfolding takes the labels `w` (`check_iff`) |
| `Interval.lean` | the interval between two events: the longest chain in one past outside another obeys the triangle inequality and vanishes exactly on the causal order ([`../../docs/causal.md`](../../docs/rule/causal.md), "Spacetime") |
| `JumpCost.lean` | what a jump costs only renames the nodes, and adds the same to every path between two of them ([`../../docs/causal.md`](../../docs/rule/causal.md), "What a jump costs") |
| `Past.lean` | what a past must hold: the shadow of each edge and a path of its length; three sides of a square do not give the fourth ([`../../docs/rule/causal.md`](../../docs/rule/causal.md), "Minimal enablings") |
| `Horn.lean` | causal pasts as proofs in a Horn program: what is in every past is what some move cannot be derived without ([`../../docs/rule/proofs.md`](../../docs/rule/proofs.md)) |
| `Causal.lean` | causal time and graded birth arrows ([`../../docs/causal.md`](../../docs/rule/causal.md)) |
| `Balls.lean` | unfolding forgets its seed |
| `Stutter.lean` | one more origin step only adds ([`../../docs/hardness/compute.md`](../../docs/hardness/compute.md)) |
| `Flat.lean` | the copy is a retract; flat copies of G form a lattice, two of them with a bridge at the root |
| `Choice.lean` | the edges of U(G) are the orbit steps of choice functions ([`walks.md`](../../docs/walks/walks.md)) |
| `Detour.lean`, `UTurn.lean` | two lemmas for the limit graph |

Shared pieces that are not where one would look:

| Name | What it is | File |
| --- | --- | --- |
| `at_`, `grow` | one step rooted at r | `Rooted.lean` |
| `Walk`, `Walk.hasPath` | walks, and the path inside one | `Rooted.lean` |
| `origin` | the node (r, 0) | `Origin.lean` |
| `IsDist`, `path_step` | distance from a root; extending a path | `Flat.lean` |
| `path_rise` | a path cannot climb a slowly growing function faster than its length | `NoStay.lean` |
| `TwoColoured` | two-colouring | `Start.lean` |

```mermaid
flowchart TD
  U["Basic: Graph, unfold, forget, everywhere"]
  U --> H["Hom.unfold: monotonicity"]
  U --> A["theorem_A: binomial trees, 2^(k-1)"]
  U --> B["theorem_B: generating tree, Catalan"]
  U --> C["theorem_C: the snake"]
  H --> W["four worlds are nested"]
  C --> G["theorem_C_growth: 2^(2^(k-3)+1) < |G_k| < 2^(2^(k-1))"]
  A --> L["rootedForgot_lower: 2^(k-1) <= |G_k|"]
  W --> L
```

`history next n` is G_{n+1}. "Rooted" means the history 0^ω: the next root is the
origin. With another root and arrows kept, only what lies below that root is
reached, so Theorem A needs this.

`Gap.lean` disproves the gap-free conjecture (`not_gap_free`, `domino_unfolds_to_a_gap`,
`letter_rule_fails`). It and `Origin.lean`'s `bowtie_unfolds_to_a_gap` use `native_decide`.
`Origin.lean` reduces gap-freeness from the origin to one statement (`gapFree_of_missing`,
[`../../docs/paths/gaps.md`](../../docs/paths/gaps.md)). See
[`../../docs/paths/gaps.md`](../../docs/paths/gaps.md).

`Balls.lean` has `forgets_seed`: after R steps that move the root to the stay leaf, the ball of
radius R about the root does not depend on the starting graph
([`../../docs/structure.md`](../../docs/rule/structure.md)).

`Detour.lean` has `detour`: each free neighbour along a path of X adds 2 to the length of a
path of U(X). It is the key step of [`../../docs/limit.md`](../../docs/growth/limit.md).

`UTurn.lean` has `uturn`: two paths of X that are never at the same vertex at the same index
give a path of U(X) that goes down one and back up the other (section 6.1 of the same note).

## What explosive growth uses, and the tame cases

`Criterion.lean` and `Tame.lean`, written up in
[`../../docs/ingredients.md`](../../docs/growth/ingredients.md).

| Lean | statement |
| --- | --- |
| `theorem_E` | whatever sits on top of 518 + j unfoldings (`Grows`) contains L(80x, 16x) |
| `Remembered.grows` | so does every history of a memory that admits all self-avoiding paths (`Memory`) |
| `theorem_F` | and every history that forgets the arrows on any 518 + j of its steps |
| `kept_at_most_doubles` | a step that keeps the arrows of a levelled graph at most doubles it |
| `size_le_of_bounded` | walks of at most L steps: a step multiplies the size by at most L + 2 |
| `unmerged_tree_size` | no merging: every history consists of trees with (3^k + 1)/2 vertices |
| `Remembered.balls` | under any memory, a ball of radius R in G_(k+1) has at most (2R+1)^k vertices |

## The snake of Theorem C

Columns are the vertices v₀ … v_L of the path, rows are depths 0 … ⌊L/2⌋+1.
The numbers give the order of the steps, here for L = 3:

```text
         v0   v1   v2   v3
depth 0   0    4         8
depth 1   1    3    5    7
depth 2   2         6
```

That is (L+1)(⌊L/2⌋+1) = 8 steps, each one row up or down and at most one column
to the right.

## Without stays

`NoStay.lean`, written up in [`../../docs/no-stay.md`](../../docs/other-rules/no-stay.md).

| Lean | statement |
| --- | --- |
| `unfoldS`, `growS`, `NoStay` | U'(G), a walk that moves at every step; its histories from one edge |
| `stay_node_is_leaf` | on a two-coloured graph all that stays add to U(G, r) are leaves |
| `NoStay.long`, `comb_grows`, `chain_grows`, `lattice_of_chain` | paths, a comb, a chain of squares, L(160, 32) |
| `theorem_G` | every G'_(4130+j) contains L(80x, 16x), x = 2^(2^j); no search, no `native_decide` |

## Theorem D: rooted, arrows forgotten, any roots

**For every choice of roots, G_{519+j} contains the lattice L(80x, 16x) with
x = 2^(2^j)**, so |G_{519+j}| ≥ 640 x². This is `theorem_D` and `theorem_D_size`.
The whole proof is in Lean and needs no computer search: no `native_decide`, no
certificates. Here `Rooted k G` says that `G` is G_{k+1} for some choice of roots, and
`lattice M H` is L(M, H).

```mermaid
flowchart LR
  A["G_517 contains a<br/>binary tree of depth 258"] -->|"any root"| B["G_518 contains a<br/>doubled tree of depth 257"]
  B -->|"any root"| C["G_519 contains<br/>L(160, 32)"]
  C -->|"lemma2, x = 2"| D["L(320, 64)"]
  D -->|"x = 4"| E["L(1280, 256) …"]
```

| Lean | statement |
| --- | --- |
| `Rooted.increasing` | G_{k+1} contains the binomial tree of order k, whatever the roots |
| `enter` | a graph with two copies of `C` lets any root reach one copy at its root first |
| `doubled_of_tree` | unfolding a binary tree gives a doubled tree, for any root |
| `lattice_of_doubled` | unfolding a doubled tree gives a lattice, for any root |
| `lemma0` | a path whose vertices have many depths lifts to a lattice |
| `Run.teeth` | Lemma 1: paths of every even length from 4n to 2nH |
| `lemma2` | from L(M, H) with M ≥ 3H + 8n + 8m to L(2mH, K) with K ≤ 2nH − 4n − 4m, for any root |
| `starting_lattice` | every G_519 contains L(160, 32) |
| `theorem_D` | Theorem D |
| `slow_le`, `eventually_almost_square` | every history: log |G_{k+1}| / log |G_k| → 2 (`Rate.lean`) |

### The starting case by hand

**1. Trees are everywhere.** G_k is connected and two-coloured. So for any root, the
nodes (v, dist v) carry a copy of G_k, and the nodes (v, dist v + 1) add a new leaf at
every vertex. Adding a leaf at every vertex builds the binomial trees, which contain the
binary trees.

**2. Enter at the top.** Take the tree one level deeper than needed. It holds two disjoint
copies, so a root's path into it can be continued to the top of a copy it has not touched.
From there, depth in the tree is depth in the unfolding.

**3. One unfolding doubles the tree.** Stepping back from a child w·a gives a second copy
w′ of w, two steps deeper. It is joined to all the children of w.

```mermaid
flowchart TD
  w["w"] --- a["w0"]
  w --- b["w1"]
  w2["w′"] --- a
  w2 --- b
  a --- aa["w00"]
  a --- ab["w01"]
```

**4. The doubled tree has many lengths.** Going down one level takes 1 step
(w → w0), or 3 steps (w → w1 → w′ → w0). So the vertex at depth n on the branch 000… is
reached with every length n, n+2, …, 3n.

```mermaid
flowchart LR
  w["w"] -->|"1 step"| t["w0"]
  w -.->|"1"| s["w1"] -.->|"2"| c["w′"] -.->|"3"| t
```

**5. So there is a lattice.** The vertices at depths 96 to 256 on that branch form a path,
and all of them are reached with the lengths of the right parity from 256 to 288.
`lemma0` turns this into L(160, 32). The same argument gives L(M, H) of any size from a
deeper tree.

### Compared with the hand proof

[`rooted-growth.md`](../../docs/growth/rooted-growth.md) gets its starting case from a computer
search, which gives the much earlier G_9 and the constants 64 and 32. The argument above
starts at G_519 and is checked from end to end. Lemma 2 also differs a little: the teeth
use the full height H instead of half of it, so that both sides of the new lattice can be
chosen.
