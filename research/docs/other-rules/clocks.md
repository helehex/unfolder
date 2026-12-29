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

## Open

- Which clocks with unboundedly many readings give doubly exponential growth? It is proved
  for U ([`rooted-growth.md`](../growth/rooted-growth.md)) and for none of the others here.
- With m ≥ 3 readings, does |G_(k+1)| / |G_k| approach m?
- "Steps left" gives the next root one edge at every step computed (to G5). Always?

## Reproduce

[`timed.mojo`](../../mojo/unfolding/timed.mojo) builds every rule.
[`test_timed.mojo`](../../mojo/test_timed.mojo) checks them to G5 against a second version that
lists every walk until its first repeat. The G6 and G7 counts come from `timed.mojo` alone.
To redraw, from `research/`: `mojo run -I mojo mojo/draw_clocks.mojo`.
