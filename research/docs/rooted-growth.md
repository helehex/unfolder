# Rooted unfolding grows doubly exponentially

2026-12-26. This settles task 1 of the [plan](plan.md) for the growth rate.

**Theorem D.** Take any history: any choice of the roots r_1, r_2, … Then for every
k ≥ 9, with x = 2^(2^(k−9)), the graph G_k contains the lattice L(64x, 32x). So G_k has
a path of length at least 64x and at least 1024x² nodes.

Together with |G_(k+1)| ≤ |G_k| (|G_k| + 1), this gives log log |G_k| = Θ(k).

**How it is known.** Lemmas 0 to 2 are proved by hand below (not in Lean). The starting
case is a finite computer check, [`../experiments/rooted_growth.mojo`](../experiments/rooted_growth.mojo).
The gap-free conjecture is not used.

## The object: a lattice

L(M, H) has the nodes (i, y) with 0 ≤ i ≤ M, 0 ≤ y ≤ H and i + y even, and edges
between (i, y) and (i ± 1, y ± 1). It is a square grid turned by 45°, one component of
the tensor product of two paths. "G contains L(M, H)" means as a subgraph; no root is
involved.

The difficulty named in the plan was that a rooted path guarantees only one depth per
vertex. The way round it: do not start from a path. Carry a lattice. A lattice offers
many path lengths to each of its nodes, whatever the root is.

## Lemma 0: many lengths along a path give a lattice

Let q_0 … q_M be a path in G, and suppose each q_i has paths from r of every length
d in [a, a+H−1] with d ≡ a + i (mod 2). Then U(G, r) contains L(M, H).

![A path in G whose vertices have many depths lifts to a lattice](../figures/growth/fat-path.svg)

Proof. Send (i, y) to the node (q_i, a+y). A path of length d to q_i, then one step to
q_(i±1), is a path or a lasso, so (q_i, d) – (q_(i±1), d+1) is an edge of U(G, r). ∎

## Lemma 1: paths of every length

For n ≥ 1 and h ≥ 2, L(4n, h) has a path from (0, 0) to (4n, 0) of **every** even length
from 4n to 2nh.

![Three teeth of different depths](../figures/growth/teeth.svg)

Proof. Use one tooth in each block of four columns. With c the first column and
1 ≤ t ≤ h−1, the tooth goes down through columns c, c+1 to row t, crosses at row t+1,
comes back up through columns c+2, c+3 to row 1, and steps to (c+4, 0). It is
self-avoiding and has 2t + 2 steps, any even number from 4 to 2h. Add n of them. ∎

## Lemma 2: the lattice squares itself

Let x ≥ 1 be an integer and let the connected graph G contain L(64x, 32x). Then for
**every** root r, U(G, r) contains L(64x², 32x²).

![Enter anywhere, spend any length, then walk to x](../figures/growth/squaring.svg)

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

## The starting case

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
minutes with Mojo 1.3.0. ∎

## What this covers, and what it does not

- **Covered:** the current rule (rooted, arrows forgotten, stays allowed), for every
  history, including 0^ω, 01^ω and (01)^ω.
- **Not proved:** the sharper guess ℓ_(k+1) ≥ ℓ_k²/3 about longest paths. Theorem D
  squares the side of a lattice inside G_k. That side can be much smaller than the longest
  path, so the theorem says nothing about the ratio ℓ_(k+1) / ℓ_k².
- **Constants:** k ≥ 9 and 64 are what the search and the lemma happen to give. The
  lattices surely appear much earlier.
- **Not formalised:** Lemmas 0 to 2 are short and finite, and would be a natural next
  step for the [Lean library](../lean/Unfolding/README.md). Checking A to D in Lean would
  need the program to write out its paths as certificates.

## Connections

- The lattice is the tensor (categorical) product of two paths, so Lemma 0 says U(G, r)
  contains a product of a path in G with a window of time, as in the time-expanded graph.
- Lemma 1 is a panconnectivity statement for grid graphs, compare
  [Itai, Papadimitriou and Szwarcfiter](https://doi.org/10.1137/0211056) on Hamiltonian paths in grid graphs.
- The argument is a self-reproducing gadget: a structure that, under one step of the
  dynamics and from any starting point, builds a larger copy of itself. This is the usual
  shape of growth and universality proofs in cellular automata and rewriting.
