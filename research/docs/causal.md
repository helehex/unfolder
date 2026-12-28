# Causal order, birth order and edge signatures

2026-12-26. From Max's questions about the causal structure of rules, asynchronous
properties, and what edge signatures and birth rules mean.

Throughout, `G_{k+1} = U(G_k, r_k)`, a node is a depth word, and `δ_k` is the depth of the
root `r_k` in `G_k`.

| Result | How known |
| --- | --- |
| An event is caused by the walk to its tip and, unless it is a stay, the edge walked; every cause is earlier, and `G_{k+1}` may lag `G_k` by at most `δ_k` layers (section 1) | by hand; checked to `G4`, always-origin to `G5` |
| Merging events by label invents causal chains; merging by bisimulation invents and loses none | computed, every history to `G4` |
| The earliest time a node can be built is `depth + Σ (δ_j + 1)`, for every history | proof below; the inequality in Lean (`Traced.later`); times checked |
| At causal time `t ≥ 1` at most `2^(t−1)` nodes are built, counting all graphs together, in every history | Lean (`labels_at_time`, over all histories merged) |
| Birth arrows are graded: each raises an integer height `h` by exactly 1 | Lean (`Traced.diagonal`) |
| So every `G_k` maps edge to edge into the square lattice, by `(h, depth)` | follows |
| Birth order is not determined by the graph | the two leaves of `G3` |
| Always-origin history: `e(t) / 2^(t−1)` tends to about 0.4496 | **conjectured**, computed to `t = 16` |

Lean: [`../lean/Unfolding/Causal.lean`](../lean/Unfolding/Causal.lean). Checks:
[`../experiments/causal.mojo`](../experiments/causal.mojo).

## 1. Events and what causes them

An **event** is one thing happening: an edge `[x][y]` of a graph, made by one step of a walk
on the graph before, or a **jump** `[x][y]`, the empty walk that starts the next graph at
`x`. The causal graph has the events as its nodes and answers, for each, "why could this
step be taken?" It is not the graphs' own edges with a direction added.

A step from `x` to `y` in `G_{k+1}` needs two things:

| Cause | What it is |
| --- | --- |
| the walk at its tip | every step of one walk from the root to `x`, and the jump before it |
| the thing walked | the edge of `G_k` between the vertices under `x` and `y`, so an event of the graph before |

- A **stay** walks no edge. The vertex it stays on is already needed by the walk that
  reached `x`, so the tip is its only direct cause.
- A **jump** from `x` needs any one of the events that made `x`. The first event, the jump
  from nothing to the vertex of `G1`, needs nothing.
- A lasso can take no further step, so only a jump can follow it, and nothing grows from its
  node. A walker on the new graph standing on that node is a different walk: it can still
  step to a neighbour one depth earlier.

The causes of the tip are ordinary causality when one walk reaches `x`. When several do,
any one of them is enough: **or-causality**. Nothing is ever removed, so no two events
conflict: a general event structure without conflict (Winskel). This splits the order in
two, which differ from `G5` on (computed, always-origin history): `f` **must** precede `e`
if it does under every choice of walks, and **may** if it does under some. Which of the two
should define time-like separation is open.

The causal graph of `G1` to `G4` of the always-origin history, one box per event:

![Events of G1 to G4 of the always-origin history, coloured by graph; solid arrows are the walk's tip, dotted arrows the edge walked.](../figures/causal/events-history.svg)

The [same causes drawn over the walks](../figures/causal/walks-history.svg), where the node
is a circle and the event an edge, and both figures for every choice of roots:
[over the walks](../figures/causal/walks-all.svg),
[events merged](../figures/causal/events-merged.svg). Library:
[`../mojo/unfolding/causal.mojo`](../mojo/unfolding/causal.mojo), checks
[`test_causal.mojo`](../mojo/test_causal.mojo), figures
[`draw_events.mojo`](../mojo/draw_events.mojo).

**The asynchronous property.** Each step to depth `d` of `G_{k+1}` needs its tip, one tick
earlier, and an edge of `G_k` no deeper than `δ_k + d`, strictly earlier. So `G_{k+1}` can
be built layer by layer while `G_k` is still being built, never more than `δ_k` layers
behind (by hand: a walk of length `d` moves at most `d` from the root; checked on every
history to `G4` and the always-origin history to `G5`).

**Merging histories.** Labels do not identify events. `[2,3][1,4]` ends the walk in the
history rooted at `[1]` of `G2` and continues it in the history rooted at `[2]`. Merging by
label therefore makes chains of events that no walk takes: 518 of 671 to `G4`. Merging
instead the events with the same label, open or ended alike, the same classes following and
the same class walked (**bisimulation**) keeps the chains exactly: 97 events with the 153
chains of the walks (computed to `G4`).

**Nodes.** A node is there once one event has made it, so the node `(v, d)` of `G_{k+1}`
needs the vertex `v` and, for `d > 0`, one walk of length `d − 1` to grow from. The clock
below counts in these terms. Within one graph the steps `(u, d−1) → (v, d)` are exactly the
edges of `G_{k+1}`, so **each graph is the Hasse diagram of its own causal order of nodes**.
The sets of nodes of one graph that can be built, each with a parent in the set, form an
antimatroid ([`literature.md`](literature.md), "Or-causality and antimatroids").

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

## Two walks on the three structures

Two walks with every open move equally likely, up to `G4`, on their own graphs, unmerged:
[the graphs](../figures/causal/pair-graphs.svg), [the causal graph](../figures/causal/pair-causal.svg)
and [the multiway causal graph](../figures/causal/pair-multiway.svg)
([`draw_pair.mojo`](../mojo/draw_pair.mojo)). The first is the walk of seed 1; the second the
first later seed whose walk steps back in time. Its step back moves between two events that
make the same node, so neither is a cause of the other (computed).

**The past cone.** The causal past of a walk after `n` steps is what its `n` steps need: the
walker's own steps so far, and each edge crossed with all that made it. It only grows. A step
back up the page is the walker's own step along an edge, so it needs that edge and what it
walks, not the step that first made the edge, which went the other way (Max's point). Every
cause is earlier, and the past holds edges of the graphs below that the walk never crosses:
[walk 1](../figures/causal/pair-cone-1.svg), [walk 2](../figures/causal/pair-cone-2.svg).

**Birth direction.** Compare the labels at the two ends of an edge entry by entry: the arrow
goes from the smaller to the larger at the first entry where they differ. Equivalently, an edge
made by a stay points from the node to its stay, and every other edge points the way the edge
it walked does. It is not the order in time: on the always-origin history, 29 of the 79 edges
of `G5` point from a later label to an earlier one, such as `[2,4,5,12] → [2,4,6,11]`
(`Causal.forwards`; checked in [`test_causal.mojo`](../mojo/test_causal.mojo)). An event's
`[x][y]` is written along it.

**Direct causes** (Max). A box has two: the edge its step walked, drawn as a coloured arrow,
and the node the step was taken from. Another edge can be needed and still not be direct: the
making walk crosses its edges one after another, so each acts on the box through the ones after
it, ending with the edge walked. Figures draw no arrow for it.

**Minimal enablings** (the term is Winskel's). Ask how short every walk of every history can
be cut with a given walk still possible. Removing walks never makes a walk invalid, since a
repeat is a matter of the walk alone, so there are smallest sets of edges that will do. An
enabling of a walk is:

- the walker's own steps and jumps, step `n` at time `n`;
- for each edge walked along, what makes it: a walk on the graph below, to one end and then on
  to the other, so **every** edge that walk crosses, and in turn what makes each of those.

The steps of the making walk on the edge's own graph come with it and are not needed. So **a
step back is its own event**, from the node left to the node reached, later than the step
before it; it needs the edge, not the step that first made it, which went the other way (Max's
point). Causes and effects then always run forward.

| | How known |
| --- | --- |
| To `G4` every walk has exactly one minimal enabling, and it lies on the birth lines of its steps | computed: all 260 walks to `G4`, against every choice of edges to keep |
| From `G5` an edge off every birth line can be needed: a birth line keeps only the last edge each walk crossed (2 of 100 random walks to `G5`) | computed: every set given is enough, and each of its edges needed |
| A single step, by any walker going down to it, can have several (up to 25; 4220 of the 7816 `G5` steps) | computed, every history to `G5` |
| A whole walk to `G5` can have two: either way round a loop of `G4` makes the edge its last step walks back along (walk 18758, 37 of 20000) | computed: both enough, each edge needed |

The minimal enabling is not the causal graph of section 1, whose events are the edges as first
made. Its figures show a walk. Arrows keep the edges' birth direction and may be walked either
way; causes and effects run from top to bottom. A dashed circle is where the walk drawn could
only jump: every neighbour in its graph was used, so any move would close a lasso. [seed 1](../figures/causal/enabling-1.svg), [27](../figures/causal/enabling-27.svg),
[36](../figures/causal/enabling-36.svg), [233](../figures/causal/enabling-233.svg), and to `G5`
[327](../figures/causal/enabling-g5-327.svg), with an edge off the birth lines, and two smallest
causal graphs for 18758, [one](../figures/causal/enabling-g5-18758-1.svg) and
[the other](../figures/causal/enabling-g5-18758-2.svg)
([`draw_enabling.mojo`](../mojo/draw_enabling.mojo); `Causal.enabling`, `past`, `smallest`;
checked against the rule in [`test_enabling.mojo`](../mojo/test_enabling.mojo)). One step, two
walkers, [two enablings](../figures/causal/trim.svg) ([`draw_trim.mojo`](../mojo/draw_trim.mojo)).

**Open:** the two directions of an edge as independent causes. A walker going back along an
edge is here allowed by the edge alone; giving each direction its own cause is another causal
structure, worth exploring (Max). The other causal figures here still draw a step back as the
edge first made, and need redrawing once this is settled.

**Every edge has one parent: what its step crossed**, an edge of the graph before, or for a
stay a node. So the edges form trees, one under each node, and the node atop a tree is the
longest prefix shared by the ends of every edge in it (checked on every history to `G4`).
[Nodes to `G3`, edges to `G4`](../figures/causal/birth-tree.svg), and the same
[merged by label](../figures/causal/birth-tree-merged.svg)
([`draw_tree.mojo`](../mojo/draw_tree.mojo)). Merged, a label still gives its parent (drop
the last entry at each end), and what is lost is which shapes share a history.

**The total causal graph.** All nodes and edges together, merged by label:
[to `G4`](../figures/causal/total-g4.svg), and [with one walk and its causal past picked
out](../figures/causal/total-walk.svg) ([the same walk over the total
unfolding](../figures/total/walk-causal.svg)). It holds 14 of the 274936 walks of 11 steps, those
that never pass `G4` (computed). In the first figure a row is a walk's step count: after a step back
in time, a walk's nodes and edges are drawn again lower down, so every walk runs downward. Read it as: a box (edge) needs every arrow into it,
the edge it walked and the node it grows from; a circle (node) needs any one. Within one history
this gives exactly the minimal enablings of every edge to `G4`. In `G5` it does so for 4866 of
7690 edges (computed, `test_enabling.mojo`): elsewhere it allows too little to be needed. A
node merges several walks, and picking any arrow into it can stitch a walk that repeats a
vertex, which the rule does not let continue. It never misses a real way. Merging histories by
label adds more choices that no one history has.

