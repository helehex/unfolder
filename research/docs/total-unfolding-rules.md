# Total unfoldings of the other rules

2026-12-27. The [total unfolding](total-unfolding.md) is the reference for the current rule.
This is the same object for the other rules of [`variants.md`](variants.md),
[`no-stay.md`](no-stay.md) and [`memories.md`](memories.md).

## Definition

A rule is a map (G, u) → U(G, u). Its **total unfolding** is the union of all its histories
from one vertex on the causal clock: a node is a list of times, the root is [], and a jump
from x starts U(G, x) one tick after x. A step along a graph or a jump takes one tick. Only
the map U changes from rule to rule. For the current rule this is the graph that
`draw_jumps.mojo` draws.

A jump stands **in place of a repeat**: what may not repeat is what tells the rules apart.

![six total unfoldings to names of length 2](../figures/total/rules.svg)

| Rule: a walk may not repeat | Names of length 0, 1, 2, 3, … | How known |
| --- | --- | --- |
| a vertex, arrows kept | 1, 2, 4, 8, … = 2^k | proved |
| a vertex (current) | 1, 2, 7, 39 | checked |
| a vertex, loops closed | 1, 2, 7, 45, 486, 8098 | checked |
| an edge | 1, 3, 22 | checked |
| a directed edge | 1, 3, 29 | checked |
| three vertices in a row | 1, 4, 116 | checked |
| a vertex, one memory for all walks | 1, 2, 7, 39, 326 | checked |
| a vertex, no stays (from an edge) | –, 2, 4, 11 | checked |

**They nest** (proved, by monotonicity; checked on the short names): a rule that allows more
walks has a total unfolding that contains the other's, name for name.

    no stays ⊂ current ⊂ no edge twice ⊂ no directed edge twice ⊂ three in a row
    arrows kept ⊂ current,  arrows kept ⊂ loops closed

## Arrows kept: solved

Here a walk can only repeat by staying, and every graph is a tree below its root.

- **Every name with steps of 1 or 2 occurs, and no other** (proved). A node x of some graph,
  at time t, can be jumped from. That gives x followed by t+1, the new root, and by t+2, its
  stay. Conversely a node of U(G, u) lies over some v below u, and t(u) + dist(u, v) = t(v),
  so its name is v followed by t(v)+1 or t(v)+2. ∎
- So there are 2^k names of length k, and the number of names at time t is the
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

- **Loops closed.** Every graph is a directed cactus, so from its root a return arrow only
  leads back to a node the walk has used. A walk never follows one: it jumps instead. The
  return arrows still matter, because they are followed after a jump to a node inside a cycle.
- **No stays.** One vertex has no step and nothing to repeat, so it has no total unfolding.
  From the edge [1] — [2] it is the part of the current one without the stay leaves.
- **Edges, directed edges, windows.** A stay is now used once before it counts as a repeat,
  so the graphs fill in far sooner: the figure's last two panels.
- **One memory for all walks.** Only shortest walks go on. The names match the current rule
  through length 3, where the graphs walked are trees.

## Rules without a natural one

| Rule | Why |
| --- | --- |
| no memory: anything may repeat | U of one vertex is infinite, so no walk ever jumps |
| rootless (walks start everywhere) | there is no root, so a jump has no place to land and the clock has no start. Landing on (x, 0) would be a choice, and even with arrows kept it is not the rooted rule: a walk can go on past a stay that other walks keep alive |

The higher-order rules ([`higher-order.md`](higher-order.md)) are also maps (G, u) → graph,
so the definition applies. They are not computed here: that work is paused.

## Walks against histories

"Union of histories" and "every infinite walk" agree when a walk can only go deeper in its
graph: arrows kept, loops closed, one shared memory. When edges go both ways, a walk can
reach x **later** than t(x), by a detour. If its jump is then named by its own step count, it
makes names that the union does not have, from length 4 on (for the current rule, since
U(G4, r) has nodes deeper than any copy or stay). This note takes the union, where a jump
from x is always named t(x) + 1, as the code of the current reference does.

## Reproduce

From `research/`: `mojo run -I mojo -I experiments experiments/total_rules.mojo` and
`mojo run -I mojo -I experiments mojo/draw_total_rules.mojo`.
