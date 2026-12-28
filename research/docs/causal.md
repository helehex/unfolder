# Causal order, birth order and edge signatures

2026-12-26. From Max's questions about the causal structure of rules, asynchronous
properties, and what edge signatures and birth rules mean.

Throughout, `G_{k+1} = U(G_k, r_k)`, a node is a depth word, and `δ_k` is the depth of the
root `r_k` in `G_k`.

| Result | How known |
| --- | --- |
| The earliest time a node can be built is `depth + Σ (δ_j + 1)`, for every history | proof below; the inequality in Lean (`Traced.later`); times checked |
| At causal time `t ≥ 1` at most `2^(t−1)` nodes are built, counting all graphs together, in every history | Lean (`labels_at_time`, over all histories merged) |
| Birth arrows are graded: each raises an integer height `h` by exactly 1 | Lean (`Traced.diagonal`) |
| So every `G_k` maps edge to edge into the square lattice, by `(h, depth)` | follows |
| Birth order is not determined by the graph | the two leaves of `G3` |
| Always-origin history: `e(t) / 2^(t−1)` tends to about 0.4496 | **conjectured**, computed to `t = 16` |

Lean: [`../lean/Unfolding/Causal.lean`](../lean/Unfolding/Causal.lean). Checks:
[`../experiments/causal.mojo`](../experiments/causal.mojo).

## 1. What causes a node

Call every node of every graph of a history an **event**. The node `(v, d)` of `G_{k+1}`
needs the vertex `v`, and for `d > 0` also one walk of length `d − 1` to grow from:

```
(v, d)  needs  v  and  ( (u, d−1) for some u equal or next to v that a path reaches )
(r, 0)  needs  r
```

The "and" is ordinary causality and the "some" is **or-causality**. Nothing is ever
removed, so no two events conflict: this is a general event structure without conflict
(Winskel).

The two kinds of arrow, over `G1` to `G4` of the always-origin history, with rows at the times
of section 2: [the causal graph](../figures/causes.svg).

Within one graph, the links `(u, d−1) → (v, d)` are exactly the
edges of `G_{k+1}`, pointing down. So **each graph is the Hasse diagram of its own causal
order**, and the causal arrow is the depth direction. The sets of nodes of one graph that
can be built, each with a parent in the set, form an antimatroid
([`literature.md`](literature.md), "Or-causality and antimatroids"). The clock below is what
that statement leaves open: the order between graphs.

## 2. The clock

**The timing.** The vertex of `G1` is built at tick 0. Every other node is built one tick
after the last of its causes (section 1), and any number of nodes can be built in the same
tick. So each walk grows by one step per tick, and `(r, 0)` comes one tick after `r`.

**Theorem.** The earliest tick at which node `x` of `G_{k+1}` exists is

```
t(x) = depth(x) + c_{k+1},      c_1 = 0,  c_{k+1} = c_k + δ_k + 1
```

*Proof.* **No earlier.** `(v, d)` needs a walk of length `d − 1`, which needs one of length
`d − 2`, down to `(r, 0)`, which needs `r`. By induction on `k`, `r` exists at
`c_k + δ_k`, so `(v, d)` exists no earlier than `c_k + δ_k + 1 + d`.
**No later.** A path `r = p_0, …, p_{d−1}` of `G_k` has `depth(p_i) ≤ δ_k + i`, because an
edge changes depth by 1. So `p_i` exists by tick `c_k + δ_k + i`, one tick before the walk
has to take it. The last vertex `v` has `depth(v) ≤ δ_k + d` for the same reason. ∎

The inequality `depth(v) ≤ δ_k + d` is the whole content. In Lean it is `Traced.under`.

### The asynchronous property

It follows that **layer `d` of `G_{k+1}` needs nothing deeper than layer `δ_k + d` of
`G_k`**. Each graph can start `δ_k + 1` ticks after the one before and stay that far behind
for ever. This is the property described in the [repository README](../../README.md),
for any history, with the lag stated.

![History 01^w: each layer at its earliest tick](../figures/causal/schedule.svg)

A walk may turn back up, but that never delays anything: the bound is on how **deep** it
can have gone.

For the stationary history, `δ_k = 0`, this is `t = level − 1 + depth`, with the vertex of
`G1` at tick 0. In every history `t(x)` is the last entry of the node's label in the
[total unfolding](total-unfolding.md). For other histories the clock still works once each step adds its `δ_k`.

### Which rules have it

Two properties should be kept apart.

1. **Order independence (confluence).** Every order of doing the work gives the same
   graphs. It holds for every variant here, because each only ever adds nodes and edges,
   and whether a walk is allowed depends on the walk alone. The history is the least fixed
   point of a monotone rule (compare the CALM theorem for distributed programs, and causal
   invariance in Wolfram's models, which is automatic when nothing is consumed).
2. **A bounded lag.** A layer of the next graph is complete after a known part of this one.
   This needs a root and edges that join neighbouring depths.

| Rule | Bounded lag? | Why |
| --- | --- | --- |
| current | yes, `δ + 1` | above |
| no stays | yes, `δ + 1` | same edges between depths |
| arrows kept | yes, `δ + 1` | and only descendants of `r` are ever read: a light cone |
| second repeat allowed, or walks filtered by edge age (section 5) | yes | walks still move one depth at a time |
| loop-closing, arrows followed forwards | yes | [`variants.md`](variants.md) |
| loop-closing, walked both ways | **no** | a shallow node gains a neighbour from a deep walk |
| rootless | **no** | layer 1 of the next graph already holds `(v, 1)` for every `v` |

## 3. Causal time grows like 2^t, not doubly exponentially

Give each node `x = (v, d)` its **gap** `g = t(x) − t(v)`, the ticks since the vertex under
it. By the theorem `g ≥ 1`. The gaps along a word add up to `t(x)`, and with the history
fixed they name the node (each gives the next letter: `d = depth(v) + g − δ − 1`).

**So a node built at tick `t` is a composition of `t`. In every history, at most `2^(t−1)`
nodes are built at tick `t ≥ 1`, over all the graphs `G_1, G_2, …` together.** ∎

The graphs are doubly exponential in their number `k`
([`rooted-growth.md`](rooted-growth.md)), but in causal time the universe only doubles.
The two agree because `G_k` is doubly exponentially deep: its lower layers are built long
after later graphs have started. At tick `t` the graphs `G_1` to `G_{t+1}` are all partly
built. Read as a causal set, the cone of the first event has exponential volume, not
polynomial as in flat spacetime.

![The nodes up to causal time 5, as compositions](../figures/causal/tree.svg)

Along the always-origin history the gap is 1 for the copy and 2 for a stay, and both always
exist. So the count is at least the Fibonacci numbers. A gap `g ≥ 3` needs a path `g − 1`
steps longer than the shortest. Counted by computer:

| t | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| e(t) | 1 | 1 | 2 | 3 | 6 | 10 | 18 | 31 | 61 | 119 | 232 | 464 | 924 | 1843 | 3684 | 7367 | 14732 |

`e(t) / 2^(t−1)` reads 0.4512, 0.4500, 0.4497, 0.4496, 0.4496 for `t = 12` to `16`.
**Conjecture:** it has a positive limit. That would mean a random binary string is a node
of the history, for ever, with probability about 0.45. The sequence was not looked up in
the OEIS.

These counts reach far past what can be built graph by graph: tick 16 involves the graphs
up to `G17`, each only near its origin.

## 4. Edge signatures and birth

The signature of an edge is the difference of its two words: zeros, then `±1` at every
place from the birth level on ([`working-document.md`](working-document.md), section 5).

**Meaning.** The letter at level `i` says which end of the edge's ancestor at level `i` is
deeper, so which end was caused by the other there. The signature is the edge's causal
biography.

| Arrow | Reads | As an order on words |
| --- | --- | --- |
| birth | the first non-zero letter | lexicographic |
| causal | the last letter | colexicographic (depth first) |

**Every pattern occurs, in every history.** An edge `u — v` of `G_k` has children
`(u,d) — (v,d+1)` for `d ∈ D(u)` and `(v,e) — (u,e+1)` for `e ∈ D(v)`, so each sign can
follow any pattern, and stays start new ones at every level. ∎ It also gives
`|edges of G_{k+1}| ≥ 2 |edges of G_k| + |G_k|`. Along the always-origin history, 791 of the 2115
edges of `G6` have birth and causal arrows opposed.

### Birth order has a height

Set `h = 0` on the first vertex and

```
h(v, d) = h(v) + 1   if the gap d + δ + 1 − depth(v) is even
h(v, d) = h(v)       if it is odd
```

The gap is even exactly when the walk ended by staying, so `h(x)` counts the stays in the
ancestry of `x`.

**Theorem.** Every birth arrow goes from `h` to `h + 1`.

*Proof.* A path to `u` has length `d ≡ depth(u) − δ` (mod 2). A new edge `ud — u(d+1)` is a
move for `ud` (gap odd) and a stay for `u(d+1)` (gap even). A lifted edge `ud — w(d+1)`,
`u ≠ w`, is a move at both ends, so `h` differs exactly as it did between `u` and `w`,
whose birth arrow the new edge keeps. ∎

So each graph is ranked twice on the same edges, by depth and by `h`, and `h` is at most
`k − 1`: **a walk along birth arrows has at most `k − 1` steps in `G_k`**, however deep the
graph. Both change by exactly 1 on every edge, so `((d + h)/2, (d − h)/2)`, shifted by a
constant for each graph, is a map from `G_k` to the square lattice that sends edges to
edges. Birth and causal arrows that agree become one lattice direction, opposed ones the
other.

![G4 placed by birth height and depth, and G5 folded onto the lattice](../figures/causal/diagonal.svg)

### Birth order is history, not shape

Depth is the distance from the origin, so causal arrows can be read from the bare graph and
its origin. Birth arrows cannot. In `G3` the leaves `002` (walked back) and `012` (stayed)
have the same single neighbour.

![The two leaves of G3 that only their history tells apart](../figures/causal/twins.svg)

Of the generators of the automorphisms fixing the origin that the program finds, 4 of 6 on
`G5` and 40 of 60 on `G6` of the always-origin history reverse some birth arrow.

## 5. Walking only some edges backwards

Walking with birth arrows only gives binomial trees, `2^(k−1)` nodes
([`notation.md`](notation.md)). Walking every edge both ways gives the current rule. In
between, let a walk cross an edge against its arrow only if the edge is young, or only if
it is old. Stays are always allowed, and the last step of a lasso obeys the same rule.

| Two-way edges | Nodes of G2, G3, … (computer) |
| --- | --- |
| none | 2, 4, 8, 16, 32, 64, 128, 256, 512 |
| born in the latest graph (the stays just made) | 2, 5, 10, 20, 40, 80, 160, 320, 640 |
| born in the latest two | 2, 5, 12, 34, 108, 302, 892, 2792, 9328 |
| born in the latest three | 2, 5, 12, 59, 434 |
| born in G2 | 2, 5, 12, 27, 78, 524 |
| born in G2 or G3 | 2, 5, 12, 56, 596 |
| all (current rule) | 2, 5, 12, 59, 1189 |

Remembering one generation backwards only doubles (observed to `G10`, not proved). Two
generations grow by about 3 per step over the range computed.

**Open:** is there a finite number of generations whose growth is doubly exponential? And
does a single old two-way edge family (born in `G2`) already give it?
