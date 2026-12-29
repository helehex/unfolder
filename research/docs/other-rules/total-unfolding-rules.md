# Total unfoldings of the other rules

2026-12-27. The [total unfolding](../rule/total-unfolding.md) is the reference for the current rule.
This is the same object for the other rules of [`variants.md`](variants.md),
[`no-stay.md`](no-stay.md) and [`repeat-rules.md`](repeat-rules.md).

## Definition

As for the current rule, a rule's **total unfolding** is the infinite set of its infinite walks
from one vertex. A walk starts at [], makes one move per tick, and runs along a graph G from a
node x as the rule allows, recording itself in H = U(G, x), one row down at each step. **The
repeat that would end it** ends its path, and from any node y of H, after a repeat only so, it
jumps to [y, t], the root of U(H, y), where t is one more than the last entry of y. There, node
(v, d) is labelled [v, t + d]. Only the rule changes from one total unfolding to the next.

Drawing the walks at once, with one node for each label (a list of times), gives their
**merge**. It is the union of all the rule's histories on the causal clock, and it has paths
that no single walk takes.

## The rules

Start with a graph G and a root r. A **walk** starts at r and moves along edges. It may also
**stay** where it is, which uses a loop at that node. **A walk may repeat once, and that ends
it** (a path is a walk that has not yet repeated, a lasso one that just has). The rules differ
in what counts as the repeat. The next graph U(G, r) has a node (v, d) when a walk of d steps
ends at v. G_k is the k-th graph, G_1 one vertex.

| Rule | A walk moves | It ends on its first repeated | A stay |
| --- | --- | --- | --- |
| arrows kept | along arrows, from shallower to deeper | node | repeats the node |
| current | along any edge, either way | node | repeats the node |
| no stays (G_1 is one edge) | along any edge, and must move | node | is not allowed |
| loops closed | along arrows. The repeat also adds an arrow from the end back to the first visit | node | repeats the node |
| repeated edge | along any edge, either way | edge, in either direction | uses the loop once |
| repeated directed edge | along any edge, either way | edge used twice in one direction | uses the loop once |
| three in a row | along any edge, either way | run of three nodes | is an ordinary step |
| one memory for all walks | along any edge, either way | vertex that any walk has already gone on from | repeats the node |

## Size of each rule

c = lim log₂|G_k| / 2^k, along the history rooted at the origin. c > 0 means doubly exponential.

| Rule | \|G_k\| | How known |
| --- | --- | --- |
| arrows kept | 2^(k−1) | proved, Lean (`theorem_A_size`) |
| current | 0.121 ≤ c ≤ 0.146 | computed lattices and bounds, then by hand ([`growth-constant.md`](../growth/growth-constant.md)). Doubly exponential in every history: Lean (`theorem_D`) |
| no stays | 0.081 ≤ c ≤ 0.093 | the same. Every history: Lean (`theorem_G`) |
| loops closed | F(2k−1), every history | by hand ([`variants.md`](variants.md)) |
| repeated edge | c exists, 0.121 ≤ c < 0.731 | exists: by hand. Lower bound: it contains the current rule. Upper bound: by hand from the computed G4 ([`edge-rule.md`](../hardness/edge-rule.md)), where c ≈ 0.72 is estimated |
| repeated directed edge | c ≈ 0.97345; 0.95 < c < 1 | the range is proved, the digits computed ([`repeat-rules.md`](repeat-rules.md)) |
| three in a row | c exists, 0.95 < c | exists: by hand; lower bound by inclusion. No formula |
| one memory for all walks | Pell numbers 1, 2, 5, 12, 29, 70, so c = 0 | by hand |

**The merge is as large** (by hand). Let T_k be the number of its labels of length k under the
current rule. Every node of G_(k+1) in every history is such a label, so
T_k ≥ |G_(k+1)|. A label is a shorter label followed by a time. No time at length k exceeds
M_k ≤ M_(k−1) + 1 + max |G_k| ≤ 2^(2^(k−1)+1), since a walk in G_k has at most |G_k| steps and
|G_k| < 2^(2^(k−1)). So T_k ≤ M_1 ⋯ M_k ≤ 2^(2^k+k−1). Hence log₂ log₂ T_k = k + O(1). ∎

![the merges of six total unfoldings, to labels of length 2](../../figures/total/rules.svg)

| Rule: what ends a walk | Nodes of the merge at label length 0, 1, 2, 3, … | How known |
| --- | --- | --- |
| a repeated node, arrows kept | 1, 2, 4, 8, … = 2^k | proved |
| a repeated node (current) | 1, 2, 7, 39 | checked |
| a repeated node, loops closed | 1, 2, 7, 45, 486, 8098 | checked |
| a repeated edge | 1, 3, 22 | checked |
| a repeated directed edge | 1, 3, 29 | checked |
| a repeated run of three nodes | 1, 4, 116 | checked |
| a vertex another walk has used | 1, 2, 7, 39, 326 | checked |
| a repeated node, no stays (from an edge) | –, 2, 4, 11 | checked |

**The merges nest** (proved, by monotonicity; checked on short labels): when a rule allows every
walk of another, its merge contains the other's, label for label.

    no stays ⊂ current ⊂ repeated edge ⊂ repeated directed edge ⊂ three in a row
    arrows kept ⊂ current,  arrows kept ⊂ loops closed

## Edges by birth node

[`repeat-rules.md`](repeat-rules.md), section 7: edges born at one node count as one edge. Two rules, one
where a walk ends on its first repeated birth node among its edges (edge-birth), one where it ends
on its first repeated vertex or such a birth node.

![the total unfolding to G4 when a walk ends on a repeated birth node among its edges](../../figures/total/birth-g4.svg)

| Rule | Nodes of the merge to G1, G2, …, G5 | With the clock reset |
| --- | --- | --- |
| a repeated vertex (current) | 1, 3, 10, 49, 435 | 1, 3, 9, 39, 317 |
| a repeated birth node among the edges | 1, 4, 22, 195, 3187 | 1, 4, 19, 154, 2437 |
| either | 1, 3, 10, 49, 340 | 1, 3, 9, 39, 239 |

Counts are totals over label lengths, checked by computer. With the clock kept, "either" first
differs from the current rule in G5. `mojo run -I mojo mojo/draw_variants.mojo` draws each of
these, with both clocks.

## The clocks

A jump starts a new graph. Its nodes can be timed from the start, with the jump costing a move
(the standard labels) or nothing, or from that jump (**reset**: the label is the word of depths,
and graphs reached from different roots merge). Each changes which nodes are simultaneous; the
cost changes no step and no causal order ([`causal.md`](../rule/causal.md), "What a jump costs";
[`lattice.md`](../rule/lattice.md), "The two clocks").

![five graphs jumped onto, under three clocks](../../figures/total/clocks.svg)

## Arrows kept: solved

Here a walk can only repeat by staying, and every graph is a tree below its root.

- **Every label with steps of 1 or 2 occurs, and no other** (proved). A node x of some graph,
  at time t, can be jumped from. That gives x followed by t+1, the new root, and by t+2, its
  stay. Conversely a node of U(G, u) lies over some v below u, and t(u) + dist(u, v) = t(v),
  so its label is v followed by t(v)+1 or t(v)+2. ∎
- So there are 2^k labels of length k, and the number of labels at time t is the
  **Fibonacci number** F(t+1): 1, 1, 2, 3, 5, 8, … (compositions of t into 1s and 2s).
- The walks themselves, not merged, are counted by the
  **[Motzkin numbers](https://oeis.org/A001006)**: 1, 1, 2, 4, 9, 21, 51, … (proved). Each
  graph is a binomial tree ([`variants.md`](variants.md), Theorem A), and all that matters is
  the order j of the subtree below the walk. It moves to a child, of order 0 to j−1, or jumps,
  to order j+1: the Motzkin generating tree.

```mermaid
flowchart LR
  x["x, at time t"] -->|"jump"| a["x, t+1"]
  a -->|"stay of the new graph"| b["x, t+2"]
```

## The other rules

- **Loops closed.** The repeat adds an arrow back to the first visit (orange in the figure), so
  the merge has arrows that go back in time. Every graph is a directed cactus, so from its root
  such an arrow only leads to a node the walk has used: no walk follows one before it jumps.
  The arrows are still part of the graph, and shape the next graph from a node inside a cycle.
- **No stays.** One vertex has no step and nothing to repeat, so it has no total unfolding.
  Its walks can start on the edge [1] — [2], and their merge lies inside the current rule's.
- **Edges, directed edges, windows.** A walk can now stay once without repeating,
  so the graphs fill in far sooner: the figure's last two panels.
- **One memory for all walks.** Only shortest walks go on. The merge matches the current rule's
  through length 3, where the graphs walked are trees.

## Rules without a natural total unfolding

| Rule | Why |
| --- | --- |
| no memory: a repeat never ends a walk | U of one vertex is infinite, so no walk ever jumps |
| rootless (walks start everywhere) | there is no root, so a jump has no place to land and the clock has no start. Landing on (x, 0) would be a choice, and even with arrows kept it is not the rooted rule: a walk can go on past a stay that other walks keep alive |

The higher-order rules ([`higher-order.md`](../walks/higher-order.md)) are also maps (G, u) → graph,
so the definition applies. They are not computed here.

## Times are move counts

Every step of a walk goes one row down the graph that records it, whatever the rule's repeat
is, and a jump takes one tick. So under every rule the time of a label is the number of moves.

## Reproduce

From `research/`: `mojo run -I mojo -I experiments experiments/total_rules.mojo` and
`mojo run -I mojo -I experiments mojo/draw_total_rules.mojo`.
