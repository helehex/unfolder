# One lattice under every rule

2026-12-29. Max: the rules of [`memories.md`](memories.md) are different stopping rules over one
lattice, whose dimension goes up by one at each jump.

![G3 under three rules as cuts of one lattice](../figures/lattice/cuts.svg)

## The lattice

A node of G_(k+1) is its word of k depths, so a point x of ℕᵏ. Let **L_k** be the graph on those
points with x — y when y − x is **0 on a prefix and +1 or −1 on every entry after it**, the last
one included. A point has up to 2^(k+1) − 2 neighbours.

**Every graph of every history lies in L_k**, under any rule that joins (v, d) and (w, d ± 1)
only when w = v or v — w in the graph before (by hand; checked on short histories in
`test_lattice.mojo`). If w = v only the last entry changes. Otherwise v — w is an edge before, so
by induction w − v is 0 and then ±1, and one more ±1 follows. ∎

That covers every stopping rule, and also the rules that allow fewer steps:

| Rule | Where it lies |
| --- | --- |
| any [stopping rule](stopping-rules.md), or one memory shared by all walks | in L_k: it only shortens walks |
| arrows kept (walks follow [birth arrows](variants.md) only) | in L_k |
| [no stays](no-stay.md), from one edge | in L_(k+1), on the edges with **every** entry changing |
| [loops closed](variants.md#the-loop-closing-variant) | **outside**: its return arrows join depths more than 1 apart |
| [other clocks](clocks.md): merge by (vertex, reading) | **outside** in general: they merge other pairs, so a node need not have one word of depths |

Walks that step between two graphs ([`higher-order.md`](higher-order.md)) have nodes with words of
different lengths, so they are not in any one L_k.

| In the lattice | In the unfolder |
| --- | --- |
| the shared prefix of x and y | the **birth node** of the edge x — y |
| the first entry that differs increasing | the arrow |
| y − x | the signature |
| the last entry | depth in the newest graph, and the clock reset at the jump |

With no rule to stop a walk, G_(k+1) from the origin is the whole of the region
0 ≤ x₁ ≤ x₂ ≤ … ≤ x_k. From another root r it is {(v, d) : d ≥ dist(r, v)}, which can leave that
region but not ℕᵏ.

**Distance** (by hand in ℤᵏ). Entry i moves in n_i of the steps, those whose prefix ends before it.
So n_i ≥ |Δ_i|, with the parity of Δ_i, and n₁ ≤ n₂ ≤ … ≤ n_k. Taking the least such n_i in turn
gives the distance n_k, in k operations and with no graph built (`lattice.distance`). That the
walls of 0 ≤ x₁ ≤ … do not lengthen it is checked (k ≤ 3), not proved.

## Other seeds

Start from any graph H, not only one vertex. A node of G_(k+1) is then a vertex h of H with k
depths, and the lattice over H is

> **L_0(H) = H,  L_(k+1)(H) = (L_k(H) with a loop at every node) × line**

where × is the [tensor product](https://en.wikipedia.org/wiki/Tensor_product_of_graphs) (by hand:
this is the definition of U with no walk ever stopped). The single vertex gives L_k. So (h, x) —
(h′, y) when y − x is 0 on a prefix and ±1 after it, where h′ = h, or h′ is next to h and **every**
entry changes. Distance is the same greedy sum, started at dist_H(h, h′) instead of 0.

![one step from a vertex, an edge and a triangle](../figures/lattice/seeds.svg)

- **G_2 onwards is two-coloured**, whatever H is, since the depth changes by 1 on every edge (by
  hand). So no history from one vertex ever contains a triangle.
- **An edge is nothing new**: it is G_2 of the one-vertex history.
- **A connected H with an edge is at least as large** along the always-origin history:
  |H_k| ≥ |G_(k+1)|, by monotonicity, since H contains the edge. So that history is still doubly
  exponential. For other histories from H this is expected, not checked.
- The stopping rules need to know the seed: which node or edge of H each step uses
  (`NodeBirth`, `EdgeBirth` and the rest start out for one vertex).

Node rule, always-origin history (computed by `experiments/seeds.mojo`, which also checks every
edge against the lattice and every distance from the origin against the formula):

| Seed | Nodes of H_1, H_2, … |
| --- | --- |
| one vertex | 1, 2, 5, 12, 59, 1189 |
| edge | 2, 5, 12, 59, 1189 |
| path of 3, from an end | 3, 8, 19, 114 |
| path of 3, from the middle | 3, 7, 27, 244 |
| triangle | 3, 10, 59, ≥ 1122 |
| square | 4, 15, 76, ≥ 1977 |
| complete graph on 4 | 4, 17, 204 |

"≥" marks a search that hit its budget of 10⁸ walk steps.

## Rules are stopping times

A rule says when a walk stops: at the first step that uses something a second time, the node x, the
edge {x, y}, the birth node (shared prefix), or a run of nodes. Each is a
[stopping time](https://en.wikipedia.org/wiki/Stopping_time) of the walk: it depends only on the
steps so far (`repeats.stopping_time`). On one graph, ending on a repeated node or birth node is
the earlier of the two (checked).

The rules do not share their graphs. A rule's G_(k+1) keeps the steps (v, d) — (w, d + 1) with
d ∈ D(v), where D(v) is the lengths at which its walks on G_k may go on. So the walks on G_(k+1)
depend on the rule at every level before. What all rules share is the coordinates, the steps and
the format of D.

Not a stopping time: "one memory for all walks", where when a walk stops depends on the other
walks. Not only a stopping rule: "arrows kept" and "no stays", which also remove steps, and
"loops closed", which adds edges. The standard clock is not a coordinate either: a label's
times depend on which nodes the history jumped from.

## The two clocks

Both merges are cuts of the same lattice, with a label for a point (by hand: in either, an edge of
U(G, u) joins [v, t] and [w, t ± 1] with w = v or v — w in G).

![the merges under three clocks as cuts of one lattice](../figures/lattice/clocks.svg)

| Clock | A label's entries | Where the merge lies |
| --- | --- | --- |
| reset at each jump | the depths | ℕᵏ |
| jumps cost 0 | steps taken along graphs so far | 0 ≤ x₁ ≤ … ≤ x_k |
| jumps cost 1 (standard) | the same, plus 1, 2, …, k | the same, shifted by (1, …, k) |

- **The cost is a shift of the lattice**, so it changes no step and no merge.
- **Reset is not a shift.** It moves each graph by the time its own jump was made, so it lays all
  the graphs over one another and merges more.
- With jumps free, no time falls along a label, since a time changes by at most one a step. With no
  stopping rule the merge is then the whole region, which the always-origin history already fills.
- Free jumps make the smallest numbers, and the depths store no cost at all. The price: every time
  t ≥ 0 then holds labels of every length, so cutting the merge at a time needs the length too.

## The name

We have found no name for L_k in print. The pieces have names:

- L_(k+1) is the tensor product of L_k, with a loop at every node, and a line (see "Other
  seeds").
- 0 ≤ x₁ ≤ … ≤ x_k is a closed Weyl chamber of type B, a standard home for
  [lattice walks](https://arxiv.org/abs/0705.0984). The reflection formulas for such walks need a
  step set the reflections preserve, and ours is not: swapping two entries breaks "0 then ±1".

We call it the **unfolding lattice** until there is a better word.

## Storage

One format serves every rule ([`storage.md`](storage.md)): D on each graph, in a folder named for
the rule. With the graph rebuilt from D, testing whether a walk is admitted takes one look-up a
step. Nothing stores walks themselves.
