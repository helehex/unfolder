# Causal order, birth order and edge signatures

2026-12-26. From Max's questions about the causal structure of rules, asynchronous
properties, and what edge signatures and birth rules mean.

Throughout, `G_{k+1} = U(G_k, r_k)`, a node is a depth word, and `δ_k` is the depth of the
root `r_k` in `G_k`.

| Result | How known |
| --- | --- |
| An event is caused by the walk to its tip and, unless it is a stay, the edge walked; every cause is earlier, and `G_{k+1}` may lag `G_k` by at most `δ_k` layers (section 1) | by hand; checked to `G4`, always-origin to `G5` |
| Events picked one at a time, evenly among the open ones, do not have a uniform walker's odds: the first move out of `[1,2]` is 4/9, 4/9, 1/9, not 1/3 each ("One event at a time") | by hand; computed |
| Merging events by label invents causal chains; merging by bisimulation invents and loses none | computed, every history to `G4` |
| The earliest time a node can be built is `depth + Σ (δ_j + 1)`, for every history | proof below; the inequality in Lean (`Traced.later`); times checked |
| At causal time `t ≥ 1` at most `2^(t−1)` nodes are built, counting all graphs together, in every history | Lean (`labels_at_time`, over all histories merged) |
| Birth arrows are graded: each raises an integer height `h` by exactly 1 | Lean (`Traced.diagonal`) |
| So every `G_k` maps edge to edge into the square lattice, by `(h, depth)` | follows |
| Birth order is not determined by the graph | the two leaves of `G3` |
| Always-origin history: `e(t) / 2^(t−1)` tends to about 0.4496 | **conjectured**, computed to `t = 16` |

Lean: [`../lean/Unfolding/Causal.lean`](../../lean/Unfolding/Causal.lean). Checks:
[`../experiments/causal.mojo`](../../experiments/causal.mojo).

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
  node. (A walk of the total unfolding standing on a lasso node can likewise only jump.)

The causes of the tip are ordinary causality when one walk reaches `x`. When several do,
any one of them is enough: **or-causality**. Nothing is ever removed, so no two events
conflict: a general event structure without conflict (Winskel). Over boxes this splits the
order in two, which differ from `G5` on (computed, always-origin history): `f` **must**
precede `e` if it does under every choice of walks, and **may** if it does under some.
"Spacetime" below makes each way of causing a box its own event, so there is one order.

Every choice of roots, over the walks and with events merged, is drawn by
[`draw_events.mojo`](../../mojo/draw_events.mojo) into `build/`. Library:
[`../mojo/unfolding/causal.mojo`](../../mojo/unfolding/causal.mojo), checks
[`test_causal.mojo`](../../mojo/test_causal.mojo), figures
[`draw_events.mojo`](../../mojo/draw_events.mojo).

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
antimatroid ([`literature.md`](../literature.md), "Or-causality and antimatroids").

## One event at a time

Max (2026-12-29): make choices across the whole rule, with no single walker. Start with `[]`
alone. An event is **open** once its causes exist (above). Pick one; that may open others.

The only open event at first is the jump `[][1]`. Then `[1][2]` and the jump `[1][1,2]` are
open. Take the jump:

![Events made, open and waiting after the first two jumps](../../figures/causal/open.svg)

`[1,2][2,3]` is not open: it walks the edge `[1] — [2]`, which only `[1][2]` makes. A walker
standing at `[1,2]` is offered all three, `[1,3]`, `[2,3]` and `[1,2,3]`, because it walks
`G2` as already built. Here `G2` is only as built as the events picked so far have made it.

**Histories are kept apart** (Max, 2026-12-29: the tree is the source of truth). The same
`[x][y]` in two histories is two events. The only merge is the unfolder's own, within one
graph, of walks with the same end and length, which is where the first cycles come from. A
drawing by label is only a view.

In the terms of [event structures](https://en.wikipedia.org/wiki/Event_structure) (Winskel)
the events made are a **configuration** and the open events are those it **enables**. Nothing conflicts and nothing closes: an open event
stays open until picked. So any order that leaves no open event waiting for ever makes every
event, which is the order independence of section 2. Each event has finitely many causes,
all earlier, so induction on its time gives this.

**The odds differ from a walker's.** A walker at `[1,2]` picks each of its three moves with
probability 1/3. Pick events evenly among the open ones instead, from the state drawn, and
ask which of the three comes first. Three events are open, `[1][2]`, `[1,2][1,3]` and
`[1,2][1,2,3]`, so each is picked next with probability 1/3. If it is `[1][2]`, all three
moves out of `[1,2]` are then open, none ever closes, and they are alike to the choice, so
each comes first equally often. Hence

| First out of `[1,2]` | `[1,3]` | `[1,2,3]` | `[2,3]` |
| --- | --- | --- | --- |
| events picked one at a time | 1/3 + 1/9 = **4/9** | **4/9** | **1/9** |
| one walker | 1/3 | 1/3 | 1/3 |

([`test_causal.mojo`](../../mojo/test_causal.mojo) computes this and the open sets; the
figure is [`draw_open.mojo`](../../mojo/draw_open.mojo).)

Longer runs are drawn into `build/` by
[`draw_configuration.mojo`](../../mojo/draw_configuration.mojo), from
[`open.mojo`](../../mojo/unfolding/open.mojo), which builds only what is picked and offers the
same events as the built graphs (7200 open sets to `G4`, computed).

**Against sequential growth in causal sets.** In
[Rideout and Sorkin's](https://arxiv.org/abs/gr-qc/9904062) classical sequential growth, a
causal set is also built one element at a time, but which causes each new element has is
drawn at random, so the causal set itself is random. Here the rule fixes the events and their
causes, and only the order of adding them varies.

**The same process with clocks.** Give each event an independent exponential clock of rate 1,
started when it opens, and make it when the clock rings. No open event closes, and the
exponential forgets how long it has run, so the next to ring is evenly random among the open
ones: picking evenly is this process with the waiting times left out (by hand; standard). Event
`e` is then made at

```
T(e) = X_e + max( T(edge walked), min over ways of  max of T(f), f in the way )
```

with `X_e` its clock. If every event had one cause, `T` would add up clocks down a tree: the
[Eden model](https://en.wikipedia.org/wiki/Eden_growth_model), which is
[first-passage percolation](https://arxiv.org/abs/1511.03262) with exponential times
([the equivalence](https://arxiv.org/abs/1709.09613)). Here a step also **waits for both**
its walk and the edge it walks, a `max` where percolation only has sums and `min`, so this is
a generalisation, not that model.

Not checked: whether picking evenly leaves no event waiting for ever, with probability 1.
Every `T(e)` is finite, so it would follow if only finitely many events were made in any
finite time.

## The causal graph of a walk

Take one random walk, every open move equally likely, up to the jump out of `G4` (seed 233). It
makes 9 moves along one history. Drawn over the total unfolding, with what it needs besides:

![A random walk of 9 moves on the total unfolding, with its causal past in blue](../../figures/causal/walk-on-total.svg)

Its **causal graph** keeps only the events the walk cannot be made without, its 9 moves and 2
more, with causes above effects:

![The causal graph of the walk: 11 edges and jumps](../../figures/causal/walk-causal.svg)

Each move needs the move before it (the walk must be there) and, unless it stays or jumps, the
edge it walks in the graph before:

| Move | Event | What it walks | Why it is possible |
| --- | --- | --- | --- |
| 1 | `[][1]` | jump | the first jump is always open |
| 2 | `[1][2]` | a stay in `G2` | the walk is at `[1]` |
| 3 | `[2][2,3]` | jump | the walk repeated a vertex to reach `[2]`, so it can only jump |
| 4 | `[2,3][2,4]` | a stay in `G3` | the walk is at `[2,3]` |
| 5 | `[2,4][2,4,5]` | jump | again only a jump is open |
| 6 | `[2,3,6][2,4,5]` | `[2,3][2,4]` | the edge move 4 made |
| 7 | `[1,4,7][2,3,6]` | `[1,4][2,3]` | **an edge the walk never took**, made by a walk that crosses `[1][2]` |
| 8 | `[1,4,7][1,5,8]` | `[1,4][1,5]` | **an edge the walk never took**, made by a stay |
| 9 | `[1,4,9][1,5,8]` | `[1,4][1,5]` | the same edge, walked the other way |

The two edges of `G3` in moves 7 to 9 are the rest of its past. So a walker's options come from
events elsewhere, which it never visited.

The same walk inside every event to `G4` (the total causal graph, described below):

![The walk straight down the total causal graph to G4, its causal past in blue](../../figures/causal/walk-in-total.svg)

**Birth direction.** Compare the labels at the two ends of an edge entry by entry: the arrow
goes from the smaller to the larger at the first entry where they differ. Equivalently, an edge
made by a stay points from the node to its stay, and every other edge points the way the edge
it walked does. It is not the order in time: on the always-origin history, 29 of the 79 edges
of `G5` point from a later label to an earlier one, such as `[2,4,5,12] → [2,4,6,11]`
(`Causal.forwards`; checked in [`test_causal.mojo`](../../mojo/test_causal.mojo)). An event's
`[x][y]` is written along it.

**Direct causes** (Max). A box has two: the edge its step walked, drawn as a coloured arrow,
and the node the step was taken from. Another edge can be needed and still not be direct: the
making walk crosses its edges one after another, so each acts on the box through the ones after
it, ending with the edge walked. Figures draw no arrow for it.

**Minimal enablings** (the term is Winskel's). Ask how short every walk of every history can
be cut with a given walk still possible. Removing walks never makes a walk invalid, since a
repeat is a matter of the walk alone, so there are smallest sets of edges that will do. An
enabling of a walk is:

- the walk's own steps and jumps, move `n` at time `n`;
- for each edge of G it walks along, either way, what makes it: a walk on the graph before, to
  one end and then on to the other, so **every** edge that walk crosses, and in turn what makes
  each of those.

The steps of the making walk on the edge's own graph come with the lower edges, so an
enabling does not list them. They are causes all the same: a node is made before a step is
taken from it (Max: cause above effect, always). The causal graph of a walk is therefore an
enabling **and, for each node a step is taken from, the event that makes it**
(`Causal.grounded`). This adds no edge of a lower graph, so what is said of enablings below
holds as it stands, but the causal graph may hold events off the birth lines. To `G5`, 2780
of the 11 404 walks need such an event (computed, `test_enabling.mojo`); the walks of the
figures here need none.

Where several paths make a node, any one will do, so there can be **more minimal causal
graphs than minimal enablings**. To `G5` every walk has exactly one. The shortest walks to `G6`
with two have 9 moves, against 10 for two enablings; one is
`[] [1] [1,2] [1,2,3] [1,2,3,4] [2,3,4,5] [1,4,5,6] [2,3,4,7] [2,3,4,7,8] [1,2,5,6,9]`, with
graphs of 18 and 22 events. Nothing can be removed from either, though one is
larger: minimal, not smallest (every walk to `G6` of at most 10 moves, computed by
[`check_pasts.mojo`](../../mojo/check_pasts.mojo), which builds the causal past from the
definition alone and agrees with the library on every walk to `G5`).

**The shadows of a walk.** Dropping the last entry of both ends of an edge of `G_{k+1}` gives
the edge of `G_k` it walks, or a single node for a stay. Call all these edges, down to the
stays, and the walk's own steps and jumps, its **birth lines**. Is that the causal past?

| Statement | How known |
| --- | --- |
| Every enabling of every walk holds the birth lines | proof below; the local step in Lean (`unfold_needs`) |
| So where the birth lines are enough, they are the one minimal enabling | follows |
| For a walk that never passes `G5` they are enough | proof below |
| For walks to `G6` they need not be: the shortest such walks have 8 moves, and need an edge of `G4` off every birth line | every walk to `G6` of at most 10 moves, computed |
| A walk can have **two** minimal enablings: the shortest such walks have 10 moves | the same |

Program: [`check_birth_lines.mojo`](../../mojo/check_birth_lines.mojo); one walk of each kind is
also checked by unfolding only what is kept
([`test_enabling.mojo`](../../mojo/test_enabling.mojo)).

*Proof that the birth lines are needed.* The edge `(u, d) — (v, d+1)` of `G_{k+1}` is made only
by a path of length `d` to `u` in `G_k`, followed by the step to `v`. So if `u ≠ v` every
enabling holds `uv`, the edge's shadow, and then by induction its shadow. ∎

*Proof that they are enough to `G5`.* What the shadow does not give is the path of length `d`
to `u`. The walk's own steps have it: the walk itself went along one. Every other edge of
the birth lines is in some `G_k` with `k ≤ 4` when the walk stops by `G5`, and needs its path
in `G_{k−1}`, at most `G3`. Let `B_k` be the birth lines in `G_k`: the walk's steps there
and the shadows of `B_{k+1}`. Then `B_k` is connected and contains the root of `G_k`, by
induction from the last graph down: the walk's steps in `G_k` are a path from the root to
the node it jumps from, which is the root of `G_{k+1}`, so `B_{k+1}` contains it at depth 0
and its shadow joins on there. `G1`, `G2` and `G3` are trees, so a connected part that holds
the root and `u` holds the only path between them. That path has length `d`, since the edge
exists. ∎ (In Lean: `hasPath_of_unique`.)

**Why it fails.** `G4` has a square `r — a — b — c`, with `r` its root. A walk goes
`r → a → b` on it, jumps into `G5` there, and steps down to the node over `c` at depth 1.
The shadows of its moves are three sides of the square. But the edge of `G5` it walks last
was born at depth 1 over `c`, so it needs a path of length 1 to `c`: the fourth side.
Three sides give only the long way round (Lean: `square_edge`, `threeSides_no_path` in
[`Past.lean`](../../lean/Unfolding/Past.lean)). In the causal graph the fourth side is what
the event that makes the node over `c` walks.

![A square of G4: the walk's shadows are three sides, and its past needs the fourth](../../figures/causal/detour.svg)

The walk is `[] [1] [1,2] [1,2,3] [1,2,3,4] [2,3,4,5] [1,2,5,6] [1,2,5,6,7] [1,3,4,5,8]`.
**The shadows show how a walk reached a node, not how far off the node is.** The second is a
fact about other walks, and where several paths of the right length exist, any one will do:
hence several minimal pasts (or-causality, one level down). The birth lines are the part of
the past that every way of causing the walk shares; whether they are all of the shared part
is not checked.

The minimal enabling is not the causal graph of section 1, whose events are the edges as first
made. Its figures show a walk. Arrows keep the edges' birth direction and may be walked either
way; causes and effects run from top to bottom. A dashed circle is where the walk drawn could
only jump. [`draw_enabling.mojo`](../../mojo/draw_enabling.mojo) draws it for any random walk
(`Causal.enabling`, `past`, `smallest`; checked against the rule in
[`test_enabling.mojo`](../../mojo/test_enabling.mojo), every walk to `G4` against every choice
of edges to keep).

A single step can have two smallest sets, because it may be reached in two ways:

![One step with two smallest sets of events](../../figures/causal/trim.svg)

### Proofs of a walk

Read each edge crossed as a rule for building the next graph, and a causal past is a proof
of the walk in a Horn program: [proofs](proofs.md). It finds one past, the events in every
past and all of them, far beyond the graphs that can be built whole.

**Open:** the two directions of an edge as independent causes. A walk going back along an edge
of G is here allowed by the edge alone; giving each direction its own cause is another causal
structure, worth exploring (Max).

**Every edge has one parent: what its step crossed**, an edge of the graph before, or for a
stay a node. So the edges form trees, one under each node, and the node atop a tree is the
longest prefix shared by the ends of every edge in it (checked on every history to `G4`).
[`draw_tree.mojo`](../../mojo/draw_tree.mojo) draws them, unmerged and merged by label.
Merged, a label still gives its parent (drop
the last entry at each end), and what is lost is which shapes share a history.

**The total causal graph.** All nodes and edges together, merged by label (`draw_tree.mojo`,
plain and with one walk and its causal past picked out). It holds every walk that never passes `G4`: the longest
has 10 moves (computed, 152 walks counting every shorter one). Read it as: a box (edge) needs every arrow into it,
the edge it walked and the node it grows from; a circle (node) needs any one. Within one history
this gives exactly the minimal enablings of every edge to `G4`. In `G5` it does so for 4866 of
7690 edges (computed, `test_enabling.mojo`): elsewhere it allows too little to be needed. A
node merges several walks, and picking any arrow into it can stitch a walk that repeats a
vertex, which the rule does not let continue. It never misses a real way. Merging histories by
label adds more choices that no one history has.

Two walks side by side, on their own graphs, on the causal graph and on the multiway causal
graph, are drawn into `build/` by [`draw_pair.mojo`](../../mojo/draw_pair.mojo) (seeds 1 and 2). The
**past cone** of a walk after `n` moves is what those moves need. It only grows, every cause is
earlier, and it holds edges of the graphs before that the walk never crosses.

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
for ever. This is the property described in the [repository README](../../../README.md),
for any history, with the lag stated. So `G_{k+1}` can be built layer by layer while `G_k` is
still being built (also checked on every history to `G4` and the always-origin history to `G5`).

![History 01^w: each layer at its earliest tick](../../figures/causal/schedule.svg)

For the always-origin history, `δ_k = 0`, this is `t = level − 1 + depth`, with the vertex of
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
| loop-closing, arrows followed forwards | yes | [`variants.md`](../other-rules/variants.md) |
| loop-closing, walked both ways | **no** | a shallow node gains a neighbour from a deep walk |
| rootless | **no** | layer 1 of the next graph already holds `(v, 1)` for every `v` |

### What a jump costs

Let a step take one tick and a jump `c ≥ 0` (the rest of these notes take `c = 1`).

**Invariant: c changes none of the walks, nodes, edges or causal order.** A node's label
entry `i` is the steps taken by then plus `c·i`, so changing `c` renames the nodes one to
one (proved: [`JumpCost.lean`](../../lean/Unfolding/JumpCost.lean), `relabel_injective`; that
the entries have this form, by induction on the walk, by hand).

| Quantity | With a jump costing c |
| --- | --- |
| a path of moves from p to q | takes `τ₀ + c·Δk` ticks, `Δk` the levels gained (proved: `ticks_eq`) |
| shortest path in the merge, any direction | `σ₀ + c·|Δk|` (checked to `G5`, `test_causal.mojo`) |
| which nodes are at the same time | **changes**: `t = steps + c·level`. At `c = 0` every graph starts at `t = 0` |

Restarting the clock at each jump is different: it does change which walks share a node,
and there the σ row no longer holds between `c = 0` and `c > 0` (computed to `G5`, not in a test).

## Spacetime

Max: two walks at the same label and the same time are at the **same point of spacetime**; their
causes differ, their place does not (2026-12-28). The definitions below separate events by
their pasts instead, so they keep such walks apart. They are a proposal of ours that Max has
not accepted; which to keep is open.

Here an **event** is a move together with its **past**: the events it cannot be made without.
One event **comes before** another when it is in the other's past (the causal order). Two
events p and q are exactly one of:

| Separation | When | Interval |
| --- | --- | --- |
| **timelike** | one comes before the other | τ, the links in the longest causal chain between them |
| **spacelike** | neither does, and some history has both | σ = a(p, q) + a(q, p) |
| **branchlike** | their pasts jump from different roots at some level, so no history has both | none within a spacetime; a + b is their distance across histories |

Here **a(p, q)** is the longest chain of events in p's past (p included) that are not in
q's: how far p has gone on its own since the two parted. The words are the usual ones:
causality and conflict in an event structure (Winskel), timelike, spacelike and branchlike
in [Wolfram's multiway causal graphs](https://www.wolframphysics.org/technical-introduction/),
proper time as the longest chain in [causal sets](https://en.wikipedia.org/wiki/Causal_sets).

- **a alone gives everything.** a(p, q) = 0 exactly when p is q or comes before it, and
  a(p, start) = t. It obeys the triangle inequality, so it makes the events a
  [Lawvere metric space](https://en.wikipedia.org/wiki/Metric_space#Lawvere_metric_spaces)
  whose zero-distance order is the causal order, and a + b is an ordinary metric (proved:
  [`Interval.lean`](../../lean/Unfolding/Interval.lean); checked on the 154 events to t = 6).
- **The choice of σ.** Order theory does not single out a spacelike distance, even for causal
  sets ([Rideout and Wallden](https://arxiv.org/abs/0810.1768)). We take a + b, the way back
  to the shared past and out again, which is the distance between two simultaneous points on
  a flat 1 + 1 lattice. max(a, b) is a metric too. √(ab), the light-cone formula, is not
  (triangle inequality fails on sampled triples). Nor is this a quadratic form: no Lorentz
  invariance is claimed.
- **Most pairs are branchlike**: of the pairs to t = 6, 1038 are timelike, 1825 spacelike and
  8918 branchlike (computed).
- **From the start, τ = t**, the moves made (by hand: every cause is earlier, and the walk is
  itself a chain of t links). So time runs down exactly as in the total unfolding.
- **Between other events τ can be less than the difference in t**: the earlier one may be
  only an edge walked, far below. To `G4`, 69 of 1175 related pairs (checked,
  `test_causal.mojo`).
- τ obeys the reverse triangle inequality, as a longest chain must. For q before p,
  a(p, q) is at least the difference in t, so at least τ(q, p).
- **Not a flat spacetime.** Birth lines are thin: each move brings at most one event from each
  graph, so it holds at most 1 + t(k + 1) events for k jumps. The events up to t are
  many: 19, 51, 154, 513, 1902, 8000 for t = 4 to 9 (computed), growing faster than any
  power so far, where flat spacetime of any dimension grows as a power.

![Every event to t = 6 about one event p: its past red, its future green, spacelike blue, branchlike grey.](../../figures/causal/spacetime.svg)

The diagram ([`draw_spacetime.mojo`](../../mojo/draw_spacetime.mojo)) is the causal order
itself: down is t, and across has no meaning. The order and both intervals are in
[`spacetime.mojo`](../../mojo/unfolding/spacetime.mojo).

**Pasts from labels.** The birth lines can be read off the walk's labels with no graph built
([`pasts.mojo`](../../mojo/unfolding/pasts.mojo)): its own moves, and under each step the edge
between the two labels with the last entry dropped, and so on down to a stay. To `G5` these
are the minimal enablings; from `G6` some walks need more (section 1, "Minimal enablings").
The events, counts and intervals of this section are those of birth lines. A walk needs 8
moves to differ, on any graph (every walk of at most 8 moves, computed by a second program,
2026-12-29), so to `t = 7` they are pasts in full.

**Labels do not decide the order.** Give an event s steps and k jumps (its graph's number
less one; s + k = t). No cause has more of either than its effect, but the converse fails: of
the pairs in one history with neither s nor k lower, 64% are related to `G4` and 40% to `G5`
(computed, every history, in at least one way of causing).

### Observations not yet checked

Reported on 2026-12-28 while exploring the walks of the total unfolding. The programs were not
added to the repository and nothing here has been re-run, so none of it is a result yet. Scopes are as reported.
The first two use the pasts definition above.

| Observation | Reported scope |
| --- | --- |
| The largest spacelike σ at time t is 2t − 3 | t = 4 to 7 |
| At rest (only jumps), the node `[1, …, t]` has t + 1 options ("leave out at most one time i"), t − 1 of them live; after taking the one leaving out i there are 2(t − 1 − i) live moves | t ≤ 10 |
| Causes never come from a higher graph, so influence flows from fewer jumps to more | a short argument, not written down |
| Without the stopping rule (no walk ever has to jump), any finitely many walks can meet on one merged label: match jumps, let the graphs overlap, stay | by hand |
| Under the stopping rule not all walks can meet: the `G4` graphs of `…[2,5][2,5,6]` and `[1][1,2][1,2,3]` are disjoint | exhaustive on `G4` |
| Restarting the clock at each jump dilates time. Mean σ fits `a·n + b`: clock kept, jump cost 1: 0.44 n + 0.87; kept, cost 0: 0.40 n + 0.35; restarted, cost 1: 0.24 n + 1.43; restarted, cost 0: 0.21 n + 0.61 | fit, n = 4 to 10 |
| "Leave out i" is the stay at time i, walked again at each jump since (a birth line of t − i + 1 events). Sibling options are spacelike, σ = a + b | σ checked, t ≤ 6 |
| The past of a walk at rest is a chain of t + 1 events; a moving walk's past is two-dimensional, up to 22 events at t = 9 | computed |
| Of live options, 28% need nothing new; dead ones almost always need nothing new. "Live = 2(a − 2)" holds only for the first step from rest | 20,000 random walks |
| Histories are not causally invariant. Given the labels, an interval of birth lines is cheap with no graphs built | |
| Without the stopping rule, one history's event seen from another: influence b→a peaks, then falls as a jumps more (it needs steps too) | random pairs, T = 8 |

**A second proposal, also open.** Following Max's "same label and time, same point": take t the
last entry of a label and d the distance in the merge; a pair is timelike if d = |Δt|, else
spacelike with σ = d, and nothing is branchlike. It would replace the definitions above.
It waits for Max.

## 3. Causal time grows like 2^t, not doubly exponentially

Give each node `x = (v, d)` its **gap** `g = t(x) − t(v)`, the ticks since the vertex under
it. By the theorem `g ≥ 1`. The gaps along a word add up to `t(x)`, and with the history
fixed they name the node (each gives the next letter: `d = depth(v) + g − δ − 1`).

**So a node built at tick `t` is a composition of `t`. In every history, at most `2^(t−1)`
nodes are built at tick `t ≥ 1`, over all the graphs `G_1, G_2, …` together.** ∎

The graphs are doubly exponential in their number `k`
([`rooted-growth.md`](../growth/rooted-growth.md)), but in causal time the universe only doubles.
The two agree because `G_k` is doubly exponentially deep: its lower layers are built long
after later graphs have started. At tick `t` the graphs `G_1` to `G_{t+1}` are all partly
built. Read as a causal set, the cone of the first event has exponential volume, not
polynomial as in flat spacetime.

![The nodes up to causal time 5, as compositions](../../figures/causal/tree.svg)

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
place from the birth level on ([`basics.md`](basics.md), section 5).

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

![G4 placed by birth height and depth, and G5 folded onto the lattice](../../figures/causal/diagonal.svg)

### Birth order is history, not shape

Depth is the distance from the origin, so causal arrows can be read from the bare graph and
its origin. Birth arrows cannot. In `G3` the leaves `002` (walked back) and `012` (stayed)
have the same single neighbour.

![The two leaves of G3 that only their history tells apart](../../figures/causal/twins.svg)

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


## 6. With no stopping rule

2026-12-29. Max: explore causal structures in the full set of unconstrained walks. Events are
those of section 1, but no walk ever has to stop ([`lattice.md`](lattice.md)). "Causal graph",
"minimal" and "birth lines" mean what they mean under "Minimal enablings".

**A step has two causes and a jump one** (by hand).

| Event | Needs |
| --- | --- |
| step (u, d) → (v, d+1) | **any one** event into (u, d), and the step it walks, u → v a graph before (none for a stay) |
| jump from y | any one event into y |

A walk can go on from any node, however it got there, so a cause is local. With the lasso rule
the tip needs one whole path. Or-causality now comes only from the tip.

**One history holds every step** (by hand). Every step of every history, and every link between
two steps, is in the always-origin history, since that already fills the chamber. So merging
all walks by label invents no order among steps. With the lasso rule it does (section 1,
"Merging histories"). A jump is a cause only in the histories that make it; the orders below
are over all walks, merged by label.

### What may cause what is what can walk to what

For a label y with j entries and x with k, let ŷ be y after k − j jumps made at once:
t+1, t+2, … appended, where t is its time.

> **y may cause x exactly when j ≤ k and d(ŷ, x) ≤ t(x) − t(ŷ)**, with d the
> [lattice distance](lattice.md): x can be walked to from ŷ.

*Proof.* If: jump to ŷ, which needs only y, and walk to x. Only if: each direct cause has
this property. It is plain for the tip and for a jump. A step walked has its two ends one graph
down, at positions the walker leaves and enters, and after one jump either can stay in place
until the walker's time and then step. It passes along chains because a jump commutes with a
step: append to each node of a walk its time plus one, and it is a walk one graph up. ∎

So the edges walked never add an order relation: the causal order of all walks together is the
order in which walks visit labels. Within one level it is a light cone in the lattice, and d is
near max |Δ_i|, so the cones are square: flat spacetime with one time and k − 1 directions of
space. **Each jump turns the walk's time into one more direction of space.** (Checked on every
pair of the 4096 labels to time 12, 474 496 of them related:
[`free_order.mojo`](../../experiments/free_order.mojo), run to time 9 as committed.)

### What must cause what is almost nothing

What **every** way of causing a node uses is only the walk up to its first pause. A label that
starts 1, 2, …, m needs [1], [1,2], …, [1, …, m]; it also needs [1, …, m+1] and
[1, …, m, m+2] if its next entry is m + 2; if m = 0 it needs [1], [2], …, up to its first
entry. Everything else can be swapped for another way. (Exact on every label to time 12, not
proved.)

### The causal graph of one walk

Every causal graph of a walk holds its birth lines. Are they one?

| Walk ends on | Birth lines enough? | How known |
| --- | --- | --- |
| G2 or G3 | always, and they are the one minimal causal graph | by hand: the lower graph is the line G2, where the shadows are connected to the root |
| G4 | no, first at 6 moves (3 jumps, 3 steps) | every walk to 8 moves |
| G4, G5 | from 7 moves some walks have 2 minimal causal graphs, at 8 moves up to 5 | the same |

The counts of all three rows were found twice, by
[`free_causal.mojo`](../../experiments/free_causal.mojo) and by the circuit of
[`proofs.md`](proofs.md), "The unconstrained lattice", and agree on every walk to 8 moves
(2026-12-29). Further out, on random walks in the lattice, the birth lines were not enough for
36 of 100 walks of 10 moves and 66 of 99 of 14 moves (those with at most 3000 events in the
circuit; a sample, not a rate).

![a walk whose birth lines do not cause it](../../figures/lattice/free-past.svg)

The missing event here is a step that makes a node stepped from, the kind a causal graph has
and an enabling does not list. Under the lasso rule birth lines can lack such events too, but
to G5 there is one way to add them. Without the rule the choice starts at G4, so the lasso
rule is much of what keeps causality definite. For a single node the choice is as wide as the
[walk counts](lattice.md): each of the M walks into it gives its own causal graph, so it has at
least M minimal ones, exactly M up to G3 (by hand). The walk counts count the ways to be caused.
