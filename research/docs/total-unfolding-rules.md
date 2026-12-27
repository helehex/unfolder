# Total unfoldings of the other rules

2026-12-27. The [total unfolding](total-unfolding.md) is the reference for the current rule.
This is the same object for the other rules of [`variants.md`](variants.md),
[`no-stay.md`](no-stay.md) and [`memories.md`](memories.md).

## Definition

As for the current rule, a rule's **total unfolding** is the infinite set of its infinite walks
from one vertex. A walk starts at [], takes one step per tick, and runs along its graph G as
the rule allows. **In place of the repeat that would end it**, it jumps from the node u where it
stands to [u, t], the root of U(G, u), where t is one more than the last entry of u. There, node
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
| current | 0.121 ≤ c ≤ 0.150 | computed lattices and bounds, then by hand ([`growth-constant.md`](growth-constant.md)). Doubly exponential in every history: Lean (`theorem_D`) |
| no stays | 0.081 ≤ c ≤ 0.093 | the same. Every history: Lean (`theorem_G`) |
| loops closed | F(2k−1), every history | by hand ([`variants.md`](variants.md)) |
| repeated edge | c exists, 0.121 ≤ c < 0.731 | exists: by hand. Lower bound: it contains the current rule. Upper bound: by hand from the computed G4 ([`edge-rule.md`](edge-rule.md)), where c ≈ 0.72 is estimated |
| repeated directed edge | c ≈ 0.97345; 0.95 < c < 1 | the range is proved, the digits computed ([`memories.md`](memories.md)) |
| three in a row | c exists, 0.95 < c | exists: by hand; lower bound by inclusion. No formula |
| one memory for all walks | Pell numbers 1, 2, 5, 12, 29, 70, so c = 0 | by hand |

**The merge is as large** (by hand). Let T_k be the number of its labels of length k under the
current rule. Every node of G_(k+1) in every history is such a label, so
T_k ≥ |G_(k+1)|. A label is a shorter label followed by a time. No time at length k exceeds
M_k ≤ M_(k−1) + 1 + max |G_k| ≤ 2^(2^(k−1)+1), since a walk in G_k has at most |G_k| steps and
|G_k| < 2^(2^(k−1)). So T_k ≤ M_1 ⋯ M_k ≤ 2^(2^k+k−1). Hence log₂ log₂ T_k = k + O(1). ∎

![the merges of six total unfoldings, to labels of length 2](../figures/total/rules.svg)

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

The higher-order rules ([`higher-order.md`](higher-order.md)) are also maps (G, u) → graph,
so the definition applies. They are not computed here: that work is paused.

## When the times are step counts

A walk's label entries are its own step counts as long as it only steps away from roots.

- With arrows kept, loops closed or one shared memory, every step along a graph goes one
  deeper, so this always holds.
- With edges that go both ways, a walk can reach u by a detour. It has then taken more steps
  than the last entry of u says, and its jump is still labelled from that entry.
- Under the edge rules a stay is a step that goes no deeper, so it counts as a detour.

```mermaid
flowchart LR
  u["u, last entry t(u)"] -->|"jump"| a["[u, t(u) + 1]"]
  u -.->|"however many steps the walk took to get there"| a
```

## Reproduce

From `research/`: `mojo run -I mojo -I experiments experiments/total_rules.mojo` and
`mojo run -I mojo -I experiments mojo/draw_total_rules.mojo`.
