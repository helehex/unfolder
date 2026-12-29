# Unfolding with other clocks

Max's question (2026-12-29): what happens if every lasso takes the same time to complete?
The answer is one of a family of rules, so this note takes them together.

## The family

A lasso of L steps from r is at vertex v_i after i of them. A **clock** says what it reads
then, c(i, L). The rule U_c(G, r) merges equal (vertex, reading) pairs and keeps each step
as an edge. U is the clock that reads i. Each history takes the next root at the start of
the longest lasso.

| Clock | Reads | Meaning |
| --- | --- | --- |
| steps | i | U itself |
| fraction | i/L | every lasso takes one unit of time, evenly spaced |
| one end | i, or "end" when i = L | walks merge as in U until they finish; all finished walks read the same |
| steps left | L − i | every lasso finishes at the same moment |
| i and L | (i, L), one common start | positions merge only between lassos of one length |
| i mod m | i mod m | a clock with m readings |

![G4 under six clocks](../../figures/clocks/g4.svg)

## Sizes along 0^ω

| Clock | G1 | G2 | G3 | G4 | G5 | G6 | G7 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| i and L | 1 | 2 | 5 | 13 | 80 | 644 | 18211 |
| steps left | 1 | 2 | 5 | 16 | 98 | 1630 | |
| steps (U) | 1 | 2 | 5 | 12 | 59 | 1189 | |
| fraction | 1 | 2 | 4 | 14 | 639 | | |
| one end | 1 | 2 | 4 | 11 | 103 | | |
| i mod 4 | 1 | 2 | 5 | 12 | 44 | 173 | |
| i mod 3 | 1 | 2 | 5 | 12 | 35 | | |
| i mod 2 | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
| i mod 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |

An empty cell is not computed. The order at one step is not an order of growth rates: the
rules build different graphs, so their histories part early.

![Nodes against step, for each clock](../../figures/clocks/growth.svg)

## What is proved (by hand)

**Growth needs a clock with ever more readings.** A node is a vertex and a reading, so
|U_c(G, r)| ≤ |G| · (number of readings on G). With a fixed number m of readings,
|G_k| ≤ m^(k−1): at most exponential, where U is doubly exponential. ∎

**One reading freezes the graph:** U_1(G, r) = G. Every vertex and every edge of G is on
some lasso. ∎

**Two readings give the binomial trees.** If G is a tree, U_2(G, r) is G with one new leaf on
every vertex, whatever the root. So along any history G_k is a binomial tree on 2^(k−1) nodes.
*Proof.* Each u has one path from r, of length d(u), so the path positions are a copy of G,
with u reading d(u) mod 2. A lasso closes by a stay or by a step back. A stay at u adds
(u, d(u) + 1), a new leaf. A step back to the parent p reads d(u) + 1 = d(p) + 2, which is
p's own node, along an edge already there. ∎

**The root gains one edge each time, if the first step reads the same for every lasso.** Then
the root's neighbours are one node per neighbour of r, and one for the stay, so its degree
is deg r + 1, and k − 1 in G_k of 0^ω. This holds for steps and for one end. The fraction
clock reads 1/L after one step, so the root has one neighbour for each pair (first step,
lasso length): 75 in G5.

**One end is U with its finished walks collected.** Unfinished walks merge as in U, so their
nodes are U's alive nodes. There is one more node for each vertex v of G (walk a shortest
path to v, then stay). ∎

## Unit time

![G2 to G4 with the fraction clock](../../figures/clocks/fraction-g2-g4.svg)

Let M be the length of the longest lasso: one more than the longest path.

**The readings are exactly the [Farey sequence](https://en.wikipedia.org/wiki/Farey_sequence)
F_M**, every fraction in [0, 1] with denominator at most M. Every reading is some i/L with
L ≤ M, and there is a lasso of every length L ≤ M: walk L − 1 steps of a longest path, then
stay. ∎ So a node at time p/q, in lowest terms, is on a lasso whose length is a multiple of q.
Time 1 holds a copy of the vertices of G, time 0 the root alone, and a lasso of length L
moves 1/L of the way at each step.

![The nodes of G5 with the fraction clock](../../figures/clocks/fraction-g5.svg)

The bound above is |G| · |F_|G|| ~ (3/π²)|G|³, against about |G|² for U.

## The geometry of unit time

**A clock is a projection.** Put the position after i steps of a lasso of L steps at the point
(i, L). A clock merges the points of one level line of c. Steps merge columns, steps left
merge diagonals, and unit time merges **rays from the origin**: a projective reading, which
is why the Farey fractions appear.

![Which positions each of three clocks merges](../../figures/clocks/projections.svg)

**Each node of U, spread over time.** Lassos through v at step i of a path have every length
from i + 1 to M(v, i), one more than the longest path having v there (cut the path short
and stay). So the nodes of U_c are (v, i/L) with i < L ≤ M(v, i), and (v, 1) for every v. ∎

**G is a minor of U_c(G, r).** Forgetting the time sends U_c(G, r) onto G, edges to edges or
stays. Conversely, let the branch set of v be (v, 1) with the nodes (v, (L − 1)/L) that stay
into it. For an edge vw with dist(r, v) ≤ dist(r, w), walk a shortest path to v, step to w
and step back: this joins (w, (L − 1)/L) to (v, 1). ∎ So in every history each graph is a
minor of the next.

**Signatures are those of U.** An edge joins (v, t) to (w, t + 1/L) with w equal or next to
v, so by induction the change of a label is zeros, then nonzero entries
([`total-unfolding.md`](../rule/total-unfolding.md)). Here entry j changes by ±1/L_j, not ±1. ∎

**Every graph holds a fan.** Let p_0 … p_n be a path from r. The lassos that walk it for
L − 1 steps and stay are n + 1 spokes from the root, disjoint elsewhere. The stay at p_j and
the step back to p_j join the finished walks and the spoke ends into one rim.

![The fan over a path of four edges](../../figures/clocks/fan.svg)

Down the longest spoke and back along the rim is a path of 3n − 1 edges. So if ℓ is the
longest path from the root, then ℓ_(k+1) ≥ 3ℓ_k − 1 along 0^ω, where the next root is the
hub. In any history a connected graph with a path of 3n − 1 edges has one of at least half
that from every node, so ℓ_(k+1) ≥ (3ℓ_k − 1)/2. Either way ℓ grows exponentially, and
with it |G_k| ≥ |F_(ℓ+1)| of the graph before. ∎

## Every history

No reading depends on the root, so a label (the list of times, one per unfolding) names the
same node in every history. Unlike U's labels, it needs no offset.

Every choice of roots, to G5 (computed):

| Graph | Histories | Different shapes | Nodes, fewest to most | Union by label: nodes | edges |
| --- | --- | --- | --- | --- | --- |
| G2 | 1 | 1 | 2 | 2 | 1 |
| G3 | 2 | 1 | 4 | 6 | 8 |
| G4 | 8 | 3 | 12 to 14 | 40 | 126 |
| G5 | 108 | 32 | 239 to 735 | 2556 | 24576 |

- 0^ω has 639 nodes at G5, not the most. The smallest graphs come from the root [1, 1/2] of
  G3, the node that cuts it.
- No two histories have the same set of labels, and none contains another's.
- Every history has the labels [0, 1, …, 1] and [1, 1, …, 1] (time 1 copies the nodes, so
  this is proved). No other label is in all of them, to G5.

**The union is nearly the whole product.** Over all roots of one graph G, node v gets the
times i/L, L ≤ M, of every path that has v after i edges. So a time is missing at v only when
no long enough path puts v there. The union at G3 is all of 2 × 3; at G4 it is 6 × 7 minus 2;
at G5, 40 × 65 minus 44.

![The union of every history at G3 and G4](../../figures/clocks/totality.svg)

## The totality as walks

U's total unfolding is every walk, jumping up a graph instead of repeating
([`total-unfolding.md`](../rule/total-unfolding.md)). Its walks know where they are at each
step. Unit time does not allow that: the node after i steps is (v, i/L), and L is not known
until the lasso ends. **A walk can only be written down one whole lasso at a time.** So a
walk of the totality is a sequence of lassos, one per unit of time, the k-th in G_k, with
each next root chosen among the nodes. A walker who fixes L at the start can move step by
step, as in a sum over paths of fixed duration.

## Open

- Which clocks with unboundedly many readings give doubly exponential growth? It is proved
  for U ([`rooted-growth.md`](../growth/rooted-growth.md)) and for none of the others here.
- With m ≥ 3 readings, does |G_(k+1)| / |G_k| approach m?
- Is unit time doubly exponential? The fan gives only exponential growth.
- Does the union stay nearly the whole product?
- "Steps left" gives the next root one edge at every step computed (to G5). Always?

## Reproduce

[`timed.mojo`](../../mojo/unfolding/timed.mojo) builds every rule.
[`test_timed.mojo`](../../mojo/test_timed.mojo) checks them to G5 against a second version that
lists every walk until its first repeat. The G6 and G7 counts come from `timed.mojo` alone.
[`timed_total.mojo`](../../mojo/unfolding/timed_total.mojo) builds every history and their union;
the same test checks the counts above and the fan's bound.
To redraw, from `research/`: `mojo run -I mojo mojo/draw_clocks.mojo` and `mojo/draw_unit_time.mojo`.
