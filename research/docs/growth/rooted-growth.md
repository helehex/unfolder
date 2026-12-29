# Rooted unfolding grows doubly exponentially

2026-12-26. This settles the growth rate of rooted histories, the first target of the [plan](../plan.md).

**Theorem D.** Take any history: any choice of the roots r_1, r_2, … Then G_k contains
large lattices L(M, H) whose sides are doubly exponential in k. So log₂ log₂ |G_k| grows
linearly in k, since also |G_(k+1)| ≤ |G_k| (|G_k| + 1).

It comes with two sets of constants. They differ only in where the induction starts.

| Version | From | G_k contains | with x = | Nodes at least | Starting case | How it is known |
| --- | --- | --- | --- | --- | --- | --- |
| **main** | k ≥ 519 | L(80x, 16x) | 2^(2^(k−519)) | 640x² | by hand | proved, all of it in Lean |
| early start | k ≥ 9 | L(64x, 32x) | 2^(2^(k−9)) | 1024x² | computer search | Lemmas 0 to 2 by hand, starting case checked by computer |

The main proof is `theorem_D` and `theorem_D_size` in
[`../lean/Unfolding/`](../../lean/Unfolding/README.md). It needs no search, and its only axioms
are `propext`, `Classical.choice` and `Quot.sound`. The early start is not in Lean. The
gap-free conjecture is used in neither.

```mermaid
flowchart TD
  L0["Lemma 0: lengths along a path give a lattice"] --> L2
  L1["Lemma 1: paths of every even length"] --> L2["Lemma 2: a lattice builds a larger one, from any root"]
  H["by hand: binary trees give L(160, 32) in G_519"] --> L2
  C["by computer: L(128, 64) in G_9"] --> L2
  L2 --> D["Theorem D"]
```

## The object: a lattice

L(M, H) has the nodes (i, y) with 0 ≤ i ≤ M, 0 ≤ y ≤ H and i + y even, and edges
between (i, y) and (i ± 1, y ± 1). It is a square grid turned by 45°, one component of
the tensor product of two paths. "G contains L(M, H)" means as a subgraph; no root is
involved.

The difficulty named in the plan was that a rooted path guarantees only one depth per
vertex. The way round it: do not start from a path. Carry a lattice. A lattice offers
many path lengths to each of its nodes, whatever the root is.

![A path through the old lattice becomes a side of the new one](../../figures/growth/square.svg)

The lattice drawings here have no arrows, because a lattice is a subgraph with no root.

## Lemma 0: many lengths along a path give a lattice

Let q_0 … q_M be a path in G, and suppose each q_i has paths from r of every length
d in [a, a+H−1] with d ≡ a + i (mod 2). Then U(G, r) contains L(M, H).

![A path in G whose vertices have many depths lifts to a lattice](../../figures/growth/fat-path.svg)

Proof. Send (i, y) to the node (q_i, a+y). A path of length d to q_i, then one step to
q_(i±1), is a path or a lasso, so (q_i, d) – (q_(i±1), d+1) is an edge of U(G, r). ∎

## Lemma 1: paths of every length

For n ≥ 1 and h ≥ 2, L(4n, h) has a path from (0, 0) to (4n, 0) of **every** even length
from 4n to 2nh.

![Three teeth of different depths](../../figures/growth/teeth.svg)

Proof. Use one tooth in each block of four columns. With c the first column and
1 ≤ t ≤ h−1, the tooth goes down through columns c, c+1 to row t, crosses at row t+1,
comes back up through columns c+2, c+3 to row 1, and steps to (c+4, 0). It is
self-avoiding and has 2t + 2 steps, any even number from 4 to 2h. Add n of them. ∎

## Lemma 2: the lattice squares itself

Let x ≥ 1 be an integer and let the connected graph G contain L(64x, 32x). Then for
**every** root r, U(G, r) contains L(64x², 32x²).

![Enter anywhere, spend any length, then walk to x](../../figures/growth/squaring.svg)

Proof. Put h = 16x and n = 2x, so the lattice is L(4h, 2h).

1. **Enter.** Take a shortest path from r to the lattice. It has some length t₀ and
   meets the lattice only at its end z.
2. **Turn the lattice.** Reflect so that z is in the left half (column s ≤ 2h) and there
   are h rows below it. Use those rows, and measure from z.
3. **Spend length.** By Lemma 1, the columns 0 … 4n hold a path from z = (0, 0) to
   (4n, 0) of any even length ℓ in [4n, 2nh].
4. **Walk to the target.** Let v = (i, y) have 4n + h ≤ i ≤ 8n + h. From (4n, 0) a path
   of length δ = i − 4n reaches v: go down to row y, then zigzag. It stays right of the
   meander. It fits, because s + 8n + h ≤ 4h.

So every such v has paths from r of all lengths t₀ + ℓ + δ. Since δ lies in
[h, h + 4n], all of them share the lengths of the right parity in
[t₀ + 8n + h, t₀ + 2nh + h]. That window is 2nh − 8n = 64x² − 16x ≥ 32x² wide.

5. **The new fat path.** In the target columns, Lemma 1 with every tooth at full depth
   is a path q′ of length 2nh = 64x².

Lemma 0, applied to q′, gives L(64x², 32x²) in U(G, r). ∎

For x ≥ 2 the lattice grows, and x is squared at each step.

## The main proof: from k = 519

**Squaring.** Lemma 2 also holds in a general form. Let H ≥ 2 and M be even,
M ≥ 3H + 8n + 8m and 1 ≤ K ≤ 2nH − 4n − 4m. If G contains L(M, H), then U(G, r) contains
L(2mH, K) for every root r. The proof is the one above with three changes: turn the lattice
so that z is in its first quarter and walk from z down to row 0, give Lemma 1 the full
height H, and make the target columns 4m wide. With M = 80x, H = 16x, n = x and m = 3x this
gives L(96x², 16x²), which contains L(80x², 16x²). So L(160, 32) at x = 2 is enough to
start.

**Starting case, by hand.**

1. **Trees are everywhere.** G_k is connected and two-coloured. So for any root, the nodes
   (v, dist v) carry a copy of G_k, and the nodes (v, dist v + 1) add a new leaf at every
   vertex. Adding a leaf at every vertex builds the binomial trees, which contain the binary
   trees. So G_517 contains a binary tree of depth 258.
2. **Enter at the top.** A tree one level deeper than needed holds two disjoint copies, so a
   root's path into it can be continued to the top of a copy it has not touched.
3. **One unfolding doubles the tree.** Stepping back from a child w·a gives a second copy w′
   of w, two steps deeper, joined to all the children of w. So G_518 contains a doubled tree.
4. **The doubled tree has many lengths.** Going down one level takes 1 step (w → w0), or 3
   steps (w → w1 → w′ → w0). So the vertex at depth n on the branch 000… is reached with
   every length n, n+2, …, 3n.
5. **So there is a lattice.** The vertices at depths 96 to 256 on that branch form a path,
   all reached with the lengths of the right parity from 256 to 288. Lemma 0 gives L(160, 32)
   in G_519.

```mermaid
flowchart TD
  w["w"] --- a["w0"]
  w --- b["w1"]
  w2["w′ (second copy of w)"] --- a
  w2 --- b
  a --- aa["w00"]
  a --- ab["w01"]
```

## The early start: from k = 9, by computer

Lemma 0 and the entering step work for any lattice, so small lattices can be grown by
search where Lemma 2 does not yet apply. All paths found are explicit.

```mermaid
flowchart LR
  A["every (G5, r)<br/>5948 cases"] --> B["G6 has L(8,4)<br/>23 nodes"]
  B -->|"8 entries"| C["G7 has L(12,8)"]
  C -->|"18 entries"| D["G8 has L(40,24)"]
  D -->|"137 entries"| E["G9 has L(128,64)"]
  E -->|"Lemma 2, x = 2"| F["G10 has L(256,128)"]
  F -->|"Lemma 2, x = 4"| G["…"]
```

- **A.** For all 5948 pairs of a history up to G5 and a root r of G5, a path in G5 was
  found that gives L(8, 4) in G6 by Lemma 0.
- **B, C, D.** For each node z of the small lattice (up to its two reflections), a path
  was found whose nodes have enough lengths from z. A shortest path from r to the
  lattice adds the same t₀ to all of them, as in Lemma 2.
- The program also builds the paths of Lemma 2 for x = 2 from all 4193 entries and checks
  310,282 of them (a sample of targets and the two ends of the window).

Run `mojo run experiments/rooted_growth.mojo` from `research/`; it takes about three
minutes with Mojo 1.3.0.

**Independent check** (2026-12-26). Separately written code repeated A to D on all 5948,
8, 18 and 137 cases. For each it wrote down the path q and one path for every length Lemma 0
needs, then verified them edge by edge. No case failed. That code is not in the repository. ∎

## Each step almost squares

**In every history, |G_(k+1)| = |G_k|^(2 − o(1)).** This is
`eventually_almost_square` in Lean: for every q, all late steps have
(|G_k| + 1)^(2q − 1) < (|G_(k+1)| + 1)^q.

Let e_k = log₂(|G_k| + 1) / 2^(k−1), with G₁ one vertex.

```mermaid
flowchart LR
  U["U(G) has at most |G| (|G| + 1) nodes"] --> M["e_k never increases"]
  D["Theorem D"] --> P["e_k stays above a positive number"]
  M --> L["e_k has a positive limit e"]
  P --> L
  L --> S["log |G_(k+1)| / log |G_k| → 2"]
```

So |G_k| = 2^((e + o(1)) 2^(k−1)), with a constant e > 0 that may depend on the history. A step
with exponent at most 2 − 1/q multiplies e_k by at most 1 − 1/(2q), so there are fewer than
2^517 (2q − 1) such steps (`slow_le`). Theorem D alone only gives rate 1,
log₂ log₂ |G_k| / k → 1, which would allow the exponent to keep swinging.

The sizes along 0^w show it: the exponents of the last three steps, 12 → 59 → 1189 → G7,
are 1.64, 1.74 and 1.87. Since e_k only falls, the size of G7
([`path-lengths.md`](../paths/path-lengths.md)) gives e < 0.299.

## What this covers, and what it does not

- **Covered:** the current rule (rooted, arrows forgotten, stays allowed), for every
  history, including 0^ω, 01^ω and (01)^ω.
- **Not proved:** the sharper guess ℓ_(k+1) ≥ ℓ_k²/3 about longest paths. Theorem D
  squares the side of a lattice inside G_k. That side can be much smaller than the longest
  path, so the theorem alone says nothing about the ratio ℓ_(k+1) / ℓ_k². With the rate
  theorem it is ℓ_k^(o(1)) ([`growth-constant.md`](growth-constant.md), section 5).
- **Constants:** 519, 9, 80 and 64 are what the arguments happen to give. The lattices
  surely appear much earlier.
- **Not formalised:** the early start. Checking A to D in Lean would need the program to
  write out its paths as certificates. The half-height form of Lemma 2 that it feeds is not
  in Lean either.

## Connections

- The lattice is the tensor (categorical) product of two paths, so Lemma 0 says U(G, r)
  contains a product of a path in G with a window of time, as in the time-expanded graph.
- Lemma 1 is a panconnectivity statement for grid graphs, compare
  [Itai, Papadimitriou and Szwarcfiter](https://doi.org/10.1137/0211056) on Hamiltonian paths in grid graphs.
- The argument is a self-reproducing gadget: a structure that, under one step of the
  dynamics and from any starting point, builds a larger copy of itself. This is the usual
  shape of growth and universality proofs in cellular automata and rewriting.
