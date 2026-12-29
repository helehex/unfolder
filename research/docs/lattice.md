# One lattice under every rule

2026-12-29. Max: the rules of [`memories.md`](memories.md) are different stopping rules over one
lattice, whose dimension goes up by one at each jump.

![G3 under three rules as cuts of one lattice](../figures/lattice/cuts.svg)

## The lattice

A node of G_(k+1) is its word of k depths, so a point x of ℕᵏ. Let **L_k** be the graph on those
points with x — y when y − x is **0 on a prefix and +1 or −1 on every entry after it**, the last
one included. A point has up to 2^(k+1) − 2 neighbours.

**Every graph of every history, under any rule below, is a subgraph of L_(k)** (by hand;
checked on short histories in `test_lattice.mojo`). An edge of U(G, r) joins (v, d) and
(w, d ± 1) with w = v or v — w in G. If w = v only the last entry changes. Otherwise v — w is an
edge of G, so by induction w − v is 0 and then ±1, and one more ±1 follows. ∎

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

Not of this form: "loops closed", which adds edges, and "one memory for all walks", where when a
walk stops depends on the other walks. The standard clock is not a coordinate either: a label's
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

- L_(k+1) is, within the region a root reaches, the
  [tensor product](https://en.wikipedia.org/wiki/Tensor_product_of_graphs) of L_k, with a loop at
  every node, and a line.
- 0 ≤ x₁ ≤ … ≤ x_k is a closed Weyl chamber of type B, a standard home for
  [lattice walks](https://arxiv.org/abs/0705.0984). The reflection formulas for such walks need a
  step set the reflections preserve, and ours is not: swapping two entries breaks "0 then ±1".

We call it the **unfolding lattice** until there is a better word.

## Storage

One format serves every rule ([`storage.md`](storage.md)): D on each graph, in a folder named for
the rule. With the graph rebuilt from D, testing whether a walk is admitted takes one look-up a
step. Nothing stores walks themselves.
