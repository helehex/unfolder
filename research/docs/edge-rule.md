# The repeated edge rule

2026-12-27. A walk ends on its first repeated edge, taken in either direction. A stay is a loop,
so it can be used once at each vertex. Question 2 of the [plan](plan.md): is there a quick
check for "is this word a node?", as there is for the
[repeated directed edge](memories.md)?

**Half an answer. Away from the two ends of a graph, the longest walk is Z − dist or Z + dist,
with one number Z for the whole graph. The sign is the parity of the previous graph's size.
So the directed rule's shape survives. What is lost is the formula for Z: it is now the size
of the graph minus the cost of a global pairing problem. Whether Z can be computed quickly is
open.**

![The removed edges for two ends](../figures/edge-rule/band.svg)

## 1. Longest walk = everything but J

Let X be connected, with E edges (stays not counted) and V vertices. A walk from r to x ≠ r
uses a connected set of edges H with odd degree exactly at r and x, plus the stay of every
vertex it visits. Let J be the edges left out. Then J has odd degree exactly at
T = (odd vertices of X) Δ {r} Δ {x}, a [T-join](https://en.wikipedia.org/wiki/T-join), and
the longest walk has

**L(x) = E + V − κ(x), κ(x) = min (|J| + vertices J isolates)**

over the T-joins J whose removal leaves one component with edges (Euler's theorem).

**Every length from 2V − 2 to L(x) occurs** (proved). A connected H gives every length from
|H| to |H| + |V(H)|, by leaving out stays. Take a spanning tree of H. While H has a cycle
among its other edges, remove it: H stays connected on the same vertices, the parities are
kept, and |H| drops by at most |V(H)|, so the ranges overlap. This ends with |H| ≤ 2V − 2. ∎

## 2. The band theorem

The next graph has a node (v, h) for each vertex v of G and many lengths h, and an edge
(v, h) — (w, h+1) for w = v or a neighbour of v, whenever a walk of h edges ends at v. Call h the
**level**. Along the always-origin history the level is the depth, the last letter.

Let G be connected with n ≥ 2 vertices and diameter D. Let X have edges only between
neighbouring levels, of the form above, and let it hold **every** such node and edge on the
levels h0 to h1 (the **band**). Below and above the band X may be anything, with r at or below
h0.

**Theorem** (by hand). Let n be even. Suppose one node x0 at level e0, with
h0 + M + D + 1 ≤ e0 ≤ h1 − M/2 − 1, has κ(x0) ≤ e0 − h0 + M. Then for **every** node x on the
levels h0 + M + D + 1 to h1 − M/2 − 1,

**κ(x) − level(x) = κ(x0) − e0.**

For n odd the same holds upside down: if κ(x0) ≤ h1 − e0 + M, then κ(x) + level(x) is constant
on the levels h0 + M/2 + 1 to h1 − M − D − 1.

*Proof.* Every node inside the band has degree 2 · |N[v]|, which is even. So T has nothing
there but x. Between levels j and j+1 of the band there are 2|E(G)| + n edges. By counting
degrees below that cut, the number of vertices of T − {x} below it has the parity of n + 1.
So J crosses every cut below x an odd number of times, and every cut above x an even number
(n even).

Take a smallest J for x0. It has at most e0 − h0 + M edges and crosses each of the e0 − h0
cuts below x0, so at most M edges are extra. Hence some cut j ∈ [h0, h0 + M] is crossed by
exactly one edge f, and some cut j2 ∈ [h1 − 1 − M/2, h1 − 1] by none. Between levels j+1 and
j2, J joins the upper end of f to x0. Replace that part by any path that goes up one level at a
time, from the upper end of f to a node x with level in [j+1+D, j2]. Such a path exists,
because a walk on G with stays gets anywhere in D or more steps.

The result J′ is a T-join for x. It still leaves X connected: between two neighbouring levels
of the band, the edges stay connected after one is removed, so the slab from j+1 to j2 minus
the path is connected, and it touches the rest as before (all but f across cut j, everything
across cut j2). So κ(x) ≤ κ(x0) + level(x) − e0. That puts x under the same hypothesis, and
exchanging x and x0 gives the reverse inequality. ∎

Checked by an exact dynamic program over the levels, on ragged prisms over an edge, a path of
three and a triangle: all 136 ends in range agree
([`edge_band.mojo`](../experiments/edge_band.mojo)).

## 3. What it says about the histories

For a node x of G_(k+1) in the band, along the always-origin history:

| Rule | Longest walk to x | The number |
| --- | --- | --- |
| repeated directed edge, every x | A − dist(x) | A = 2E + V, counted |
| repeated edge, \|G_k\| even | Z − dist(x) | Z = E + V − (a smallest connected join) |
| repeated edge, \|G_k\| odd | Z + dist(x) | the same |

The hypothesis holds when the extra cost M is small beside the height of the band. The height
is about |E(G_k)|. That M stays of order |G_k| is **observed, not proved**.

**On G5 = U(G4)** (computer). |G4| = 369 is odd. Walks found on G4 give a graph inside G5 with
562,269 nodes and 4,295,638 edges, equal to G5 if those walks are longest, which is not
proved. Its band is levels 27 to 1520. Independent searches for J at levels 400, 624 and 848
give κ(x) + level between 2255 and 2262, while κ(x) − level varies by about 900. The theorem
says the first is constant; the spread of 7 is the error of the search, which only bounds κ
from above. M is at most 742, so the theorem covers levels 400 to 720 or so.

**Growth** (by the computed G4). |E_(k+1)| = Σ_u |N[u]| · (number of lengths at u) ≤
(2E_k + V_k)(E_k + V_k + 1) and V_k ≤ E_k + 1 give c = lim log₂|G_k| / 2^k **≤ 0.78**
(proved). If |E_(k+1)| ≈ 2 |E_k|², as the band suggests, then **c ≈ 0.72** (not proved).
The current rule has c < 0.15, the directed rule c ≈ 0.973.

## 4. What this leaves

- **Membership.** A word is a node when each letter is at most one more than the longest walk
  at the neighbours of the node before. In the band that needs exactly Z_k. So a quick check
  along this history needs Z_k from about 2^k steps, and the walks near the two ends.
- **Where the directed argument breaks.** With directions, J is one shortest way back, of size
  dist. Without them, J must also pair up the odd vertices at both ends of the graph. That part
  does not depend on x. The part that does is a single path, of length the distance.
- **No hardness here.** One fixed history has one Z_k per level. Showing that no quick method
  exists for that one sequence would need much more than a reduction.

## Reproduce

From `research/`: `mojo run -I mojo -I experiments experiments/edge_band.mojo` (about two
minutes) and `mojo run -I mojo -I experiments mojo/draw_edge_rule.mojo`.
