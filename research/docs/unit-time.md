# Unfolding in unit time

Max's question (2026-12-29): what happens if every lasso takes the same time to complete?

## The rule

U1(G, r) takes the lassos of G from r (a walk may stay put). Each takes time 1, its steps
evenly spaced, so a lasso of L steps is at its i-th vertex at time i/L. Equal
(vertex, time) pairs are merged, and each step is an edge. A path is the start of some
lasso, so paths add nothing. A history is a choice of roots, as before, and a node's label
is its list of times, one for each unfolding, such as [1, 1/2].

Even spacing is our reading: "a lasso takes time 1" does not by itself say when its inner
steps happen.

The only change from U is the merge key. U merges walks that have taken the same number of
steps, i. U1 merges walks that have finished the same fraction of their lasso, i/L.

## The history 0^ω, to G5

![G2 to G4 in unit time](../figures/unit-time/g2-g4.svg)

| Graph | G1 | G2 | G3 | G4 | G5 |
| --- | --- | --- | --- | --- | --- |
| nodes, U1 | 1 | 2 | 4 | 14 | 639 |
| edges, U1 | 0 | 1 | 4 | 25 | 2445 |
| nodes, U | 1 | 2 | 5 | 12 | 59 |

G5 has 639 nodes at 65 times. Its edges are left out here, because they hide the pattern:

![The nodes of G5 in unit time](../figures/unit-time/g5.svg)

## What the times are

Let M be the length of the longest lasso of G from r: one more than its longest path.

**The times of U1(G, r) are exactly the [Farey sequence](https://en.wikipedia.org/wiki/Farey_sequence)
F_M**, every fraction in [0, 1] with denominator at most M.
*Proof* (by hand). Every time is some i/L with L ≤ M. There is a lasso of each length
L ≤ M: walk L − 1 steps of a longest path, then stay. It visits every time i/L. ∎

For G5, the longest lasso of G4 visits all 14 nodes, so the times are F_14, which has 65
members. A node's time now says something about the lengths of the lassos through it:
a node at time p/q (in lowest terms) lies on a lasso whose length is a multiple of q.

**Time 1 is a copy of the vertices** of G, one node each (walk a shortest path to v, then
stay), and **time 0 is the root alone**. Every edge goes forward in time, by 1/L for a
lasso of length L, so long lassos move slowly.

## Growth

A node is a vertex and a member of F_M with M ≤ |G|, so

    |U1(G, r)| ≤ |G| · |F_|G||  ~  (3/π²) |G|³,

where U allows about |G|². So U1 has room to grow faster than U, and along 0^ω it does so
at G4 to G5. **Open:** does it for good? |U1(G, r)| is at least |F_M|, about 3M²/π², so a
longest path that keeps a fixed share of the nodes would give doubly exponential growth.

G6 is not computed. U1 as implemented lists every path of G5, far too many at 639 nodes.
Its times are F_M for M one more than G5's longest path, which is not computed either.

## Reproduce

[`unit_time.mojo`](../mojo/unfolding/unit_time.mojo) builds U1.
[`test_unit_time.mojo`](../mojo/test_unit_time.mojo) checks G2 to G5 against a second
version that lists every walk until its first repeat. To redraw, from `research/`:
`mojo run -I mojo mojo/draw_unit_time.mojo`.
