# One lattice under every rule

2026-12-29. Max: the rules of [`repeat-rules.md`](../other-rules/repeat-rules.md) are different stopping rules over one
lattice, whose dimension goes up by one at each jump.

![G3 under three rules as cuts of one lattice](../../figures/lattice/cuts.svg)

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
| any [stopping rule](lattice.md), or one memory shared by all walks | in L_k: it only shortens walks |
| arrows kept (walks follow [birth arrows](../other-rules/variants.md) only) | in L_k |
| [no stays](../other-rules/no-stay.md), from one edge | in L_(k+1), on the edges with **every** entry changing |
| [loops closed](../other-rules/variants.md#the-loop-closing-variant) | **outside**: its return arrows join depths more than 1 apart |
| [other clocks](../other-rules/clocks.md): merge by (vertex, reading) | **outside** in general: they merge other pairs, so a node need not have one word of depths |

Walks that step between two graphs ([`higher-order.md`](../walks/higher-order.md)) have nodes with words of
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

![one step from a vertex, an edge and a triangle](../../figures/lattice/seeds.svg)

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

![the merges under three clocks as cuts of one lattice](../../figures/lattice/clocks.svg)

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

## Walks with no stopping rule

2026-12-29. Max: explore the walks through the total unconstrained lattices, clock reset and no
reset, and the merge counts, like Pascal's triangle.

Drop the stopping rule from the [total unfolding](total-unfolding.md). A walk makes two moves: a
**step**, any step or stay on G recorded one row down in H, or a **jump** to the next graph, at
any time. A label of **level k** has k entries.

| Clock | The labels of level k | A jump appends |
| --- | --- | --- |
| no reset (times) | every increasing list of k times (jumps cost 1), or 0 ≤ x₁ ≤ … ≤ x_k (free) | the time |
| reset (depths) | every word in ℕᵏ, as in "The two clocks" | 0 |

With no reset the nodes are already Pascal's triangle: the labels that end at time t are the
subsets of {1, …, t−1}, C(t−1, k−1) of them at level k, 2^(t−1) in all, the bound of
`labels_at_time`. (By hand: jump at the times listed and stay otherwise.)

### Merge counts

Count the walks into each label. Let A be the adjacency of level k−1 and **P = I + A**: stay or
step. A walk enters level k by a jump and then only steps, so (by hand):

| Clock | Count | Sum of |
| --- | --- | --- |
| reset | M(v, 0) = M(v) | the jump |
| reset | M(v, d) = Σ M(w, d−1) | w equal or next to v |
| free jumps | N(v, t) = [t = last(v)] N(v) + Σ N(w, t−1) | the jump made now, and w equal or next to v |

So M(·, d) = P^d M, one level up, and N adds the same powers of P over the time of the jump.
The reset count forgets when the walk jumped, the other keeps it. Jumps costing 1 only rename the
labels, so they give the same N.

![walks into each node of level 2 under the two clocks](../../figures/lattice/counts.svg)

At level 2:

- **Reset** has [1, 2, 5, 13, 35](https://oeis.org/A005773) along the wall (Motzkin path prefixes), and 3^d once
  v ≥ d, where the wall cannot be reached.
- **No reset** has t + 1 on its diagonal, and **N(0, t) is the
  [Riordan number](https://oeis.org/A005043) R_(t+2)**: 1, 1, 3, 6, 15, 36, 91. *Proof.* Jump
  at time j, then walk from position j down to 0 in the other t − j steps. With M(z) the Motzkin
  series, those walks have series (zM)^j M, so the sum over j is M / (1 − z²M) = (R(z) − 1) / z²,
  since R = 1 / (1 − z²M). ∎ The whole triangle is algebraic: its series F(x, z) satisfies
  F (1 − z(1 + x + 1/x)) = 1 / (1 − xz) − (z/x) F(0, z).

### Deep inside, the counts multiply: 1, 3, 11, 123, 15131

With the clock reset, let B₁ = 1 and **B_(j+1) = B_j² + 2**. Then wherever
x_i ≥ x_(i+1) + 2x_(i+2) + 4x_(i+3) + … (so that no walk into x can meet a wall),

> **M(x₁, …, x_k) = B₁^x₁ · B₂^x₂ ⋯ B_k^x_k.**

*Proof.* Induction on k. P on level m sends f(x) = ∏ B_i^x_i to λ_m f. Its terms are the stay,
and for each prefix the sum over signs of all later entries, so with c_i = B_i + 1/B_i,
λ_m = 1 + c_m λ_(m−1) and λ₀ = 1. If λ_(m−1) = B_m, then λ_m = 1 + (B_m + 1/B_m) B_m
= B_m² + 2 = B_(m+1). So P^d M = B_(m+1)^d M. The condition keeps every jump point the walk can
come from deep enough for the level before. ∎

B_k is about 1.8249^(2^(k−1)) ([OEIS A102847](https://oeis.org/A102847)): doubly exponential in
the level, from counting alone, though a ball of radius r holds at most (2r+1)^k nodes. The
condition is sharp at (9, 4, 3): one walk short of the product.

### Geometry of the walks

Now count all walks alike and take level k with many moves.

**Away from the walls** (by hand) a move is one of 2^(k+1) − 1 words. Entry i changes in a share
q_i = (2^(k+1) − 2^(k+1−i)) / (2^(k+1) − 1) of them, and no two entries are correlated, since
their signs are free of each other. So the walks spread as Brownian motion with a different rate
in each direction: a ball in √(q_i) units, not in lattice units. The first entry is the slowest,
q₁ → 1/2, and the deep ones move nearly every step.

![where the walks of 24 moves on level 2 end](../../figures/lattice/cloud.svg)

**The walls.** From the origin history the walk stays in the chamber 0 ≤ x₁ ≤ … ≤ x_k. In units
where the rates are equal, adjacent walls meet at angle θ with cos θ = √(q₁/(q₁+q₂)) for x₁ = 0
and x₁ = x₂, and cos θ = q_(i+1) / √((q_i+q_(i+1))(q_(i+1)+q_(i+2))) further on; other pairs
are perpendicular. Far from the first entries these tend to the angles of a type B chamber, but
the slow first entries bend it. At level 2 the wedge is θ = arctan √(3/2) = 50.8°, not 45°, so
cos 2θ = −1/5.

**Coming back to the origin.** The walks of n moves that return number about (2^(k+1)−1)ⁿ n^−α.
This is the merge count of the node (origin, n) of G_(k+2) on the always-origin history.

| k | Counts in | α | How known |
| --- | --- | --- | --- |
| 1 | G3: the Motzkin numbers | 3/2 | classical; 1.499999 computed |
| 2 | G4 | 1 + 2π / arccos(−1/5) = 4.54551 | theorem cited below; 4.5456 computed |
| 3 | G5 | about 9.33 | computed, n ≤ 512 |

**The return counts at level 2 satisfy no linear recurrence with polynomial coefficients** (their
series is not [D-finite](https://en.wikipedia.org/wiki/Holonomic_function)), unlike Pascal's
and Motzkin's. *Proof,* from two cited results. For a walk in a plane wedge of angle θ with no
drift and uncorrelated unit steps,
[Denisov and Wachtel](https://arxiv.org/abs/1110.1254) give α = 1 + π/θ. Here π/θ =
2π / arccos(−1/5), and arccos(−1/5)/π is irrational by
[Niven's theorem](https://en.wikipedia.org/wiki/Niven%27s_theorem). A D-finite series of
integers that grows at most exponentially has rational exponents, the argument of
[Bostan, Raschel and Salvy](https://arxiv.org/abs/1205.3300). ∎ So level 1 is solved by a
formula and level 2 already is not, at least not by one of that kind.

### How often a walk jumps

The two usual measures give very different shapes.

| Walks | Mean level after t moves | How known |
| --- | --- | --- |
| even choices at each move | close to log₂ t: 6.7, 10.1, 13.2 at t = 100, 1000, 10000 | 200 seeded walks |
| all walks of t moves alike | about 4.7, 6.0, 7.2 at t = 11, 15, 19, rising by 0.31 a move | every walk |

A step has about 2^k choices at level k and the jump is one, so a walk that chooses evenly waits
about 2^k moves for its next jump. Counting all walks alike favours jumping early, which opens
more choices later. In all, **the walks of t moves number 2^(Θ(t²))**: 1, 2, 5, 17, 72, 375,
2383, 18309, 168937.

*Proof.* At most: each move has at most 2^(j+1) choices after j jumps, and the sum of j over the
moves is at most t²/4, plus O(t). At least: stay twice and then jump with two stays between, m
times, so that the entries are 2 apart and away from 0. From there any of 2^(m+1) − 1 moves can
be made and then undone without leaving the chamber, which gives (2^(m+1) − 1)^((t−3m)/2) walks.
With m = t/6 that is 2^(t²/24 − O(t)). ∎

Code: [`counts.mojo`](../../mojo/unfolding/counts.mojo), checked by
[`test_counts.mojo`](../../mojo/test_counts.mojo) against graphs built from the definition of U
and against every walk; the exponents and measures are
[`lattice_walks.mojo`](../../experiments/lattice_walks.mojo).

## Causality with no stopping rule

2026-12-29. Max: explore causal structures in the full set of unconstrained walks. The events
are those of [`causal.md`](causal.md), section 1, but no walk ever has to stop.

**A step has two causes and a jump one** (by hand).

| Event | Needs |
| --- | --- |
| step (u, d) → (v, d+1) | **any one** event into (u, d), and the step it walks, u → v a graph before (none for a stay) |
| jump from y | any one event into y |

A walk can go on from any node, however it got there, so a cause is local. With the lasso rule
the tip needs one whole path. Or-causality now comes only from the tip.

**One history holds every step** (by hand). Every step of every history, and every link between
two steps, is in the always-origin history, since that already fills the chamber. So merging
all walks by label invents no order among steps. With the lasso rule it does (518 of 671
chains, [`causal.md`](causal.md)).

### What may cause what is what can walk to what

For a label y with j entries and x with k, let ŷ be y after k − j jumps made at once:
t+1, t+2, … appended, where t is its time.

> **y may cause x exactly when j ≤ k and x is t(x) − t(ŷ) moves from ŷ**, that is,
> d(ŷ, x) ≤ t(x) − t(ŷ), with d the lattice distance.

*Proof.* If: jump to ŷ, which needs only y, and walk to x. Only if: each direct cause has
this property. It is plain for the tip and for a jump. A step walked has its two ends one graph
down, at positions the walker leaves and enters, and after one jump either can stay in place
until the walker's time and then step. It passes along chains because a jump commutes with a
step: append to each node of a walk its time plus one, and it is a walk one graph up. ∎

So the side causes (the edges walked) never add an order relation: the causal order of all walks
together is the order in which walks visit labels. Within one level it is a light cone in the
lattice, and d is near max |Δ_i|, so the cones are square: flat spacetime with one time and
k − 1 directions of space. **Each jump turns the walk's time into one more direction of space.**
(Checked: all 15 941 related pairs among the 512 labels to time 9,
[`free_order.mojo`](../../experiments/free_order.mojo).)

### What must cause what is almost nothing

What **every** way of causing a node uses is only the walk up to its first pause. A label that
starts 1, 2, …, m needs [1], [1,2], …, [1, …, m]; it also needs [1, …, m+1] and
[1, …, m, m+2] if its next entry is m + 2; if m = 0 it needs [1], [2], …, up to its first
entry. Everything else can be swapped for another way. (Exact on every label to time 9, not proved.)

### The causal past of one walk

The birth lines of a walk are in every past of it. Are they a past?

| Walk ends on | Birth lines enough? | How known |
| --- | --- | --- |
| G2 or G3 | always, and they are the one minimal past | by hand: the lower graph is the line G2, where the shadows are connected to the root |
| G4 | no, first at 6 moves (3 jumps, 3 steps) | every walk to 8 moves |
| G4, G5 | from 7 moves some walks have 2 minimal pasts, at 8 moves up to 5 | the same |

![a walk whose birth lines do not cause it](../../figures/lattice/free-past.svg)

So the lasso rule is what keeps causality nearly definite: with it every walk to G5 has one
minimal past, and without it choices start at G4. For a single node the choice is as wide as the
counts above: each of the M walks into it gives its own past, so it has at least M minimal
pasts, exactly M up to G3 (by hand). The walk counts are the counts of ways to be caused.
Program: [`free_causal.mojo`](../../experiments/free_causal.mojo).

## The name

We have found no name for L_k in print. The pieces have names:

- L_(k+1) is the tensor product of L_k, with a loop at every node, and a line (see "Other
  seeds").
- 0 ≤ x₁ ≤ … ≤ x_k is a closed Weyl chamber of type B, a standard home for
  [lattice walks](https://arxiv.org/abs/0705.0984). The reflection formulas for such walks need a
  step set the reflections preserve, and ours is not: swapping two entries breaks "0 then ±1".

We call it the **unfolding lattice** until there is a better word.

## Storage

One format serves every rule ([`storage.md`](../storage.md)): D on each graph, in a folder named for
the rule. With the graph rebuilt from D, testing whether a walk is admitted takes one look-up a
step. Nothing stores walks themselves.

## Stopping rules and their combinations

2026-12-29. A rule says when a walk stops. All of them run on the
[unfolding lattice](lattice.md), and any two combine: stop when either says so (`Both`), or only
when both have (`Either`). Code: [`repeats.mojo`](../../mojo/unfolding/repeats.mojo).

### Formal definitions

A walk x₀ = r, x₁, …, xₙ on G moves at each step to a neighbour or stays (xᵢ = xᵢ₋₁). A rule
says what step i **uses**. The stopping time τ is the first i whose use has appeared earlier in
the walk. D(v) holds the lengths n of walks that end at v with τ > n, and U(G, r) has an edge
(u, d) — (w, d+1) for every d in D(u) and every w that is u or a neighbour, so the repeating step
itself is included.

A node of U(G, r) is x = (v, d), with depth(x) = d. Write b(x) = v for its birth node, a node of
the graph before, and b(xy) for the birth node of the edge x — y.

| Rule | Step i uses |
| --- | --- |
| node | xᵢ |
| edge | {xᵢ₋₁, xᵢ}, where a stay is a loop |
| run of m nodes (`Runs(m)`; m = 2 is the directed edge) | (xᵢ₋ₘ₊₁, …, xᵢ) |
| node-birth | b(xᵢ) |
| edge-birth | b(xᵢ₋₁xᵢ): the longest common label prefix, or x itself for a stay at x |
| edge-before | {b(xᵢ₋₁), b(xᵢ)}, or for a stay at x, that stay itself |
| column | b(xᵢ), only when it differs from b(xᵢ₋₁) |
| depth | depth(xᵢ) |

The node rules count from i = 0 and the edge rules from i = 1. `Both` stops at min(τ₁, τ₂) and
`Either` at max(τ₁, τ₂).

Not of this form: "arrows kept" and "no stays" restrict which steps exist, "loops closed" adds
edges to the graph, and "one shared memory" depends on other walks.

### Seven conditions

A walk ends on its first repeated …

| Name | … | Code |
| --- | --- | --- |
| node | node | `Runs(1)`, the current rule |
| edge | edge, in either direction | `Trail` |
| node-birth | birth node among its nodes: nodes born at one node count as one, so a stay repeats | `NodeBirth` |
| edge-birth | birth node among its edges: edges born at one node count as one | `EdgeBirth` |
| edge-before | edge of the graph before: edges lying over one edge count as one | `EdgeBefore` |
| column | column it had left | `Column` |
| depth | depth of the graph it walks | `Depth` |

The birth node of a node or an edge is the node of an earlier graph whose stay made it, the
prefix of its labels. Max's "each birth node exactly once" and "each birth edge exactly once" are
the node-birth rule and, on one of two readings, edge-birth or edge-before.

### Every combination

All 127 non-empty sets, along the always-origin history, give **14 different histories** (checked
by computer: `experiments/combos.mojo`). One set, column alone, never stops a walk that stays, so
G2 is infinite. "≥" marks a search that hit its budget of 10⁸ walk steps.

| A walk ends at the first of | Nodes of G1, G2, … | Sets that give it |
| --- | --- | --- |
| node | 1, 2, 5, 12, 59, 1189, ≥ 7716 | 2 |
| edge | 1, 3, 16, 369, ≥ 17787 | 1 |
| node-birth | 1, 2, 3, 6, 10, 18, 51, 226, 2185, ≥ 6398 | 16 |
| edge-birth | 1, 3, 12, 73, 776, ≥ 9600 | 8 |
| edge-before | 1, 3, 12, 83, 1465, ≥ 8908 | 2 |
| depth | 1, 2, 5, 12, 29, 70, 169, 408 (Pell) | 4 |
| node, edge-birth | 1, 2, 5, 11, 23, 47, 95, 191, 383 = 3·2^(k−2) − 1 | 24 |
| node-birth, edge-birth | 1, 2, 3, 6, 10, 17, 28, 46, 75, 122, 198, 321, 520 | 32 |
| node, edge-before | 1, 2, 5, 11, 24, 97, 957, ≥ 9673 | 2 |
| node, column | 1, 2, 5, 11, 24, 89, 524, ≥ 6122 | 4 |
| edge, column | 1, 3, 16, 219, ≥ 2304 | 1 |
| edge-before, column | 1, 3, 12, 83, 1323, ≥ 5283 | 2 |
| node-birth, depth | 1, 2, 3, 6, 10, 18, 31, 60, 118, 234, 466, 930, 1858 | 16 |
| edge-before, depth | 1, 2, 5, 11, 24, 53, 119, 274, 644, 1533, 3675 | 12 |

- A repeated edge repeats a node, so adding "edge" to "node" changes nothing (by hand).
- node-birth with edge-birth looks like the Fibonacci numbers plus a slower term: each size is
  close to the sum of the two before it (observed, not proved).
- The sizes by themselves do not say whether two sets that agree here agree on every history.

### Not covered

Walks that step between two graphs ([`higher-order.md`](../walks/higher-order.md), section 2) read a rule
on both at once, which the search here does not do.
