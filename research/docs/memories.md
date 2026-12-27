# Other no-repeat rules

2026-12-27. Max asked: what if edges never repeat, what if a history can also go backwards,
and what if the graphs merge so that walks can pass between them?

**What may not repeat decides a constant, and in one case gives a closed formula. It does not
change the growth class. Who remembers does: one memory shared by all walks gives the Pell
numbers.**

![G3 under three memories](../figures/memories/worlds.svg)

| A walk stops when | Sizes of G1, G2, … | log₂\|G_k\| / 2^k | How known |
| --- | --- | --- | --- |
| any walk has already gone on from its vertex | 1, 2, 5, 12, 29, 70, 169 (Pell) | → 0 | by hand |
| it repeats a vertex (the current rule) | 1, 2, 5, 12, 59, 1189 | → c < 0.15 | [`path-lengths.md`](path-lengths.md) |
| it repeats an edge | 1, 3, 16, 369, then at least 17787 | → c, between the lines above and below | by hand |
| it repeats a directed edge | 1, 3, 23, 2331, 55004715, 6.5·10¹⁶ | → c, 0.95 < c < 1 | by hand from exact counts |
| it repeats m vertices in a row, m = 3 | 1, 4, 104, then at least 24332 | → c | by hand |
| never | 1, then infinite | | Lean |

Sizes are along the history that always roots at the origin.

## 1. The rules

A **memory** says which walks may go on. With D(u) the lengths of the walks that may go on at
u, every rule here is the same line as before: **ud — w(d+1) for d ∈ D(u), w = u or a
neighbour of u.** Only D changes.

A stay is an edge from a vertex to itself. So it can be used once at each vertex under
"no edge twice". Were stays free, a walk could wait for ever and G2 would be infinite.

| Memory | State of a walk | What may not repeat |
| --- | --- | --- |
| vertex (current) | last vertex | the state |
| edge (walks are **trails**) | last directed edge | the state, direction forgotten |
| directed edge | last two vertices | the state |
| window m | last m vertices | the state |

Each allows everything the one above allows, so the graphs sit inside each other
([`variants.md`](variants.md), monotonicity), and for every history
vertex ⊂ edge ⊂ directed edge = window 2 ⊂ window 3 ⊂ … ⊂ never stop.

**Line graphs.** A window of m is the vertex rule on the (m−1)-th
[line digraph](https://doi.org/10.1007/BF02854581) of G with a loop at each vertex: walk the
states, never repeat one. Nodes are still merged by (last vertex, length), so U does not
commute with taking line graphs. Merging by (state, length) instead would be a further rule.

## 2. Growth: the same for every fixed window

**Degrees stay small under every memory.** The neighbours of (w, d) are among the (u, d±1)
with u = w or a neighbour of w. So Δ(U(G)) ≤ 2 (Δ(G) + 1), and **Δ(G_k) ≤ 2^k − 2**: tiny
beside a size near 2^(2^k).

**Theorem.** Under a window of m, or "no edge twice", in every history,
log₂|G_k| / 2^k tends to a positive limit. So |G_(k+1)| = |G_k|^(2 ± o(1)).

*Proof.* Let n = |G_k|. A walk under a window of m never repeats a window, and there are at
most n (Δ+1)^(m−1) windows, so it has at most n·2^(k(m−1)) + m steps. Each vertex then has at
most that many lengths plus 2, so log₂|G_(k+1)| ≤ 2 log₂ n + k(m−1) + O(log m). Divided by
2^(k+1) this says that e_k = log₂|G_k| / 2^k rises by at most a summable amount at each step.
A sequence like that, bounded below, converges. Every self-avoiding path is allowed, so
Theorem E ([`ingredients.md`](ingredients.md)) gives |G_(518+j)| ≥ 2^(2^(j+1)), and the limit
is positive. Edge trails are inside window 2. ∎

The window may even grow with k, as long as Σ m_k k / 2^k is finite.

In Lean ([`Memories.lean`](../lean/Unfolding/Memories.lean)): the two trail rules are
memories (`edgeTrails`, `arcTrails`), so `Remembered.grows` and Theorem E cover them. The
upper bound is not in Lean.

## 3. No directed edge twice: solved

Let A = 2|E| + |V|, the number of directed edges, stays included.

**Theorem.** D(u) is every integer from dist(r, u) to A − dist(r, u).

*Proof.* **Short enough.** A walk used at most once each of the A edges. The unused ones have
one more way out than in at u, and one more way in than out at r. So they contain a way from
u to r, at least dist(r, u) long. So the walk has at most A − dist(r, u) edges.
**Every length occurs.** Start with a shortest path to u. At a vertex v that it visits,
splice in the unused stay (one step longer) or go to a neighbour w and back along two unused
directed edges (two steps longer). Splice the edges off the path one by one, each touching
what is there already: all can be reached because G is connected. Add one stay first and
keep it or not to fix the parity, and add the other stays at the end. This reaches every
length up to A − dist(r, u). ∎

The two splices are Lean (`trail_add_loop`, `trail_add_edge`).

```mermaid
flowchart LR
  P["shortest path r → u<br/>dist steps"] -->|"+1: splice a stay"| Q["dist + 1"]
  P -->|"+2: splice there and back"| R["dist + 2"]
  R --> S["… up to A − dist"]
  Q --> S
```

So **the longest walk needs no search**, where the longest path is NP-hard. This is
[Euler's theorem](https://en.wikipedia.org/wiki/Eulerian_path) at work: with both directions
of every edge available, the graph is Eulerian.

**The whole history follows from distances.** Along the origin history dist is the depth,
the last letter. So with a = last letter of x, and A_k the number for G_k:

| x | letters that may follow |
| --- | --- |
| all zeros (the root) | 0 … A_k + 1 |
| any other | a … A_k + 2 − a |

This is a succession rule with **one unknown number per level**, A_k = 2|E_k| + |G_k|. It
reads D from the name, like the tame variants of [`notation.md`](notation.md), and still
grows doubly exponentially, because the number does. And

- |G_(k+1)| = |G_k| (A_k + 3) − 2 Σ_u dist(u) − 1,
- |E_(k+1)| = A_k (A_k + 1) − 2 Σ_u dist(u) (deg u + 1).

**The constant.** Exact counts: |E| = 0, 2, 42, 10686, 559293766, 1377290944506497358.
From G4 on, |E_(k+1)| ≥ 2 |E_k|²: by the second formula |E_(k+1)| ≥ A_k (A_k − 2 A_(k−1) − 1),
since no dist in G_k exceeds A_(k−1) + 1, and |E_k| ≥ 2 A_(k−1) + 1 by induction. Also
|E_(k+1)| ≤ A_k² ≤ (3 |E_k| + 1)², because 2 Σ dist (deg + 1) ≥ A_k. So log₂(2|E_k|)/2^k rises and log₂(10|E_k|)/2^k falls,
which puts their common limit between 0.95 and 1. The nodes have the same limit, since
|G_(k+1)| ≥ |G_k| |E_k| from k = 4 on, and |G_(k+1)| ≤ |E_(k+1)| + 1. The current rule has
c < 0.15.

## 4. One memory for all walks: Pell numbers

Now a walk stops when **any** walk has already gone on from its vertex, as in the
[cut-offs of Petri net unfoldings](https://doi.org/10.1023/A:1014746130920). Only shortest
walks go on: D(u) = {dist(u)}. This rule forbids some paths, so Theorem E does not apply.

**Theorem.** |G_(k+1)| = 2|G_k| + |G_(k−1)| along the origin history: 1, 2, 5, 12, 29, 70,
[Pell numbers](https://oeis.org/A000129), growth (1 + √2)^k.

*Proof.* A vertex w gets the lengths 1 + dist(u) for u = w or a neighbour: dist(w) and
dist(w) + 1, and also dist(w) + 2 when w has a farther neighbour. The root gets 0, 1 and,
if it has a neighbour, 2. So |U(G)| = 2|G| + the number of vertices with a farther neighbour.
In U(G) those are the nodes (u, dist u), one for each vertex of G. ∎

It agrees with the current rule up to G4 (1, 2, 5, 12), and parts from it at G5: 29 against 59.

## 5. Going backwards

A backward step of a history needs an inverse of U. With the vertex names kept it is easy:
project. Without names the question is whether two rooted graphs can unfold to the same
graph. **None do among the 481 connected rooted graphs on at most 6 vertices** (vertex rule),
or the 74 on at most 5 (edge trails). This extends the earlier check of the two-coloured graphs
up to 7 vertices ([`findings.md`](findings.md)) to odd cycles and to trails. Checked, not proved.

If U is injective, stepping back only undoes the last root, and a history that moves both ways
is a walk on the tree of histories. Walks that go back **inside** the graphs are the next
section.

## 6. Merged steps

Keep the old graphs, join each to its unfolding, and unfold the whole tower, rooted at the
origin of the newest level. H1 is one vertex.

![Two ways to join a graph to its unfolding](../figures/memories/towers.svg)

| Join | Each old vertex v meets | Known as | Sizes H1, H2, … |
| --- | --- | --- | --- |
| glue the copy onto G | the same vertex | nothing new: the result is the newest graph, and the union is the limit | |
| edge to the copy | (v, dist v) | [mapping telescope](https://ncatlab.org/nlab/show/mapping+telescope) along the embedding | 1, 3, 10, 68 |
| edge to every node over v | the fibre of π | [mapping cylinder](https://ncatlab.org/nlab/show/mapping+cylinder) along the projection | 1, 3, 13, 173 |

**Both towers are doubly exponential** (by hand). The newest level of H_(k+1) is U(H_k, r),
which contains U(N, r) for the newest level N of H_k. So the newest levels satisfy Theorem E.
Above, |H_(k+1)| ≤ |H_k| (|H_k| + 2) as for any memory of this kind. ∎

Walking between levels already lengthens the longest path: on the third graph it is 6 (copy)
or 12 (projection), against 2 on G3.

## Open

- Is U injective on rooted graphs?
- The constant for edge trails. The longest trail is NP-hard in general (in a cubic graph a
  closed trail is a cycle), so no formula like section 3 is expected.
- Does a tower with the projection join have a larger constant than the current rule?
- A window of 3 or more has no formula yet: line digraphs of irregular graphs are not
  Eulerian.

## Reproduce

From `research/`: `mojo run -I mojo experiments/memories.mojo` (searches stop at 100,000,000
walk steps, histories at 3000 vertices) and
`mojo run -I mojo -I experiments mojo/draw_memories.mojo`.
