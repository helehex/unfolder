# Geometry, algebra and symmetry of one step

2026-12-27. The questions (projection, reflection, rejection, algebraic methods,
symmetries) are Max's. Notation as in [`notation.md`](notation.md): U = U(G, r), e(v) the
distance from r, D(v) the set of path lengths, l = max D. G is connected and two-coloured,
as every G_k is.

| Word | What it turned out to mean |
| --- | --- |
| projection | π and depth; also a true projection ρ² = ρ: **the copy is a retract** |
| rejection | the delay of a node; for functions, what is not constant on columns |
| reflection | exact for the spectrum; **fails** for depth |
| algebra | the flat copies of G form a distributive lattice; transfer matrices fail at no-repeat |
| symmetry | no automorphism moves the origin (checked) |

## 1. Projection

A node is a pair (vertex, depth). Forgetting either gives a graph map: π(v, d) = v into G°
(G with a loop at each vertex, for the stays) and depth(v, d) = d into the path 0, 1, 2, …
Together they put U inside the product G° × path. **What is missing from the product** is
every edge whose shallower end is dead:

> U = the union, over live nodes (u, d), of the edges from (u, d) down to depth d + 1.

So dead nodes have no children, and nothing else is left out. Along a history, πᵐ sends
G_{k+m} to G_k and deletes the last m letters of a word.

![G4 over G3](../../figures/geometry/flat.svg)

## 2. The copy is a retract, and how many flat copies there are

**Retract** (Lean: `copy_retract`). ρ(v, d) = (v, e(v)) sends every edge of U to an edge or
to a single node, and fixes the copy of G. So it is a retraction of **reflexive graphs** (a loop
at every node, so that a map may send an edge to one node), not of simple graphs: ρ collapses
the stay edges. All the retracts below are meant in this sense. Proof: π sends edges to steps of G, and every
edge of G is an edge of the copy.

Hence the copy is **isometric** (no shortcut through U), and along any history **every
earlier graph G_j is an isometric retract of G_k**.

**Flat copies.** Call h a *section* if (v, h(v)) is a node for every v and every edge of G
stays an edge: h(u), h(w) differ by 1 and the shallower end is alive. Each section is
another copy of G over itself, and again an isometric retract. e is the lowest one.
Sections are *height functions*, graph homomorphisms G → ℤ
([Benjamini, Häggström, Mossel](https://repository.upenn.edu/handle/20.500.14332/47990))
that must stay on the nodes of U.

**Theorem 1** (Lean: `Section.sup`, `Section.inf`). The max and the min of two sections are
sections. So they form a **distributive lattice**, with bottom e and a highest flat copy.

Proof for max. At an edge uw let m = max(s, t), with m(w) = m(u) + 1. One of s, t has value
m(w) at w. It has m(u) at u, since it changes by 1 and is at most m(u). Its own edge says u
is alive there. Min is the same from the shallow end. ∎

**Theorem 2** (Lean: `two_sections`, `raised_section`). If some edge r — w is a bridge of G,
there are exactly two sections: e, and e with the root raised to depth 2.

Proof. If h(r) ≠ 0, then r is dead at h(r), so every neighbour x of r has h(x) = h(r) − 1
and is alive there. The only path to w has length 1, so h(r) = 2. Either way the neighbours
of r are at depth 1. Then by distance: a vertex at distance k next to one at depth k − 1 is
at depth k or k − 2, and cannot be below its distance. ∎

The origin of an unfolding always has such a bridge (its stay leaf (r, 1)), and a stay leaf
is one. So **at every step of 0^ω from G2, and every step about a leaf, G sits flat in U(G, r)
in exactly two ways.**

| Checked | Result |
| --- | --- |
| all 1457 steps (G, r) up to G6, up to symmetry | 1276 have exactly two sections; all of those but the single vertex have a bridge at r |
| the other steps | 10, 42, 82, 106, and up to about 2·10^16 sections |
| 0^ω and 01^ω to G6 | two |

**Conjecture** (checked as above): for G with an edge, there are exactly two sections if and
only if r is on a bridge.

Height functions on a square grid are usually connected by moving one vertex by 2. Here
they are not: the 4-cycle has four sections in a chain, and the middle step moves three
vertices at once.

![The four sections of a square](../../figures/geometry/ring.svg)

## 3. Rejection

**Nodes.** x = (π x, e + delay). The delay d − e(v) is what is left after projecting onto
the copy. It is even exactly on live nodes.

**Functions.** Take real functions on the nodes, with the usual inner product. Projecting P
averages over each column; the rejection 1 − P is what sums to zero on each column. Let Π
add up over columns and Δ be the diagonal matrix |D(v)|.

**Identity.** Π A_U Πᵀ = Δ(I + A) + (I + A)Δ.

So after projecting, U is G with weight |D(a)| + |D(b)| on the edge ab and 2|D(a)| on a
loop at a: the **anticommutator** of the path counts with the closed adjacency. Proof: the
edges of U over ab are one for each d in D(a) (down from a) and one for each d in D(b). ∎

With M the diagonal of column sizes, B = M^(−1/2) Π A_U Πᵀ M^(−1/2) is a compression of
A_U, so their eigenvalues interlace (Haemers). The copy is induced, so by Cauchy's theorem
the spectra of consecutive graphs interlace too: λ_i(G_{k+1}) ≥ λ_i(G_k).

A does not keep the two spaces apart, because a node's number of neighbours over a column
changes with depth (dead nodes have only parents). So the columns are not an equitable
partition, and B does not give the spectrum of U:

| Step of 0^ω | share of ‖A·(columns)‖² rejected | top eigenvalue of B | of U |
| --- | --- | --- | --- |
| G2 → G3 | 0.31 | 1.67 | 1.85 |
| G3 → G4 | 0.34 | 2.21 | 2.74 |
| G4 → G5 | 0.43 | 2.90 | 4.48 |
| G5 → G6 | 0.43 | 5.18 | 8.93 |

The top eigenvalues of G2…G6 are 1, 1.85, 2.74, 4.48, 8.93. Along 01^ω the share is 0.31,
0.39, 0.41, 0.43 from G2.

## 4. Reflection

**Exact, for the spectrum.** J = (−1)^depth anticommutes with A_U, so eigenvalues come in
pairs ±λ. This is the two-colouring, or chiral symmetry.

**A partial translation.** An edge of U depends only on whether its shallow end is alive. So
d ↦ d + 2 is an isomorphism wherever the live nodes repeat with period 2.

**No depth reversal.** Under d ↦ c − d the best c keeps only part of the edges:

| Step | 0^ω: edges kept | 01^ω: edges kept | largest jump of l across an edge (0^ω, 01^ω) |
| --- | --- | --- | --- |
| G3 → G4 | 4 of 13 | 4 of 13 | 1, 1 |
| G4 → G5 | 28 of 79 | 12 of 51 | 3, 3 |
| G5 → G6 | 1364 of 2115 | 302 of 586 | 21, 9 |

The two ends are different in kind. Where D has no gaps (all of G1…G5, and G6 of 0^ω from
the origin), the live nodes over v are e, e + 2, …, l: a region between two surfaces. The
lower one, e, is a light cone: it changes by exactly 1 across every edge. The upper one, l,
is a longest-path function and jumps.

![The two surfaces](../../figures/geometry/surfaces.svg)

## 5. Distances are not coordinates

A word is a point of ℤ^k, and every edge changes each letter by at most 1. So
d(x, y) ≥ max |x_i − y_i|, and also d(x, y) is at least the distance in G° × path. Neither
is an equality:

| G6 of 0^ω, 706,266 pairs | Count |
| --- | --- |
| distance = largest letter gap | 263,210 |
| distance = distance in the product | 419,997 |
| largest excess over the product | 6 |

So the graph is not a piece of a lattice with its own metric. Only depth from the origin,
and distances inside the copies, are read off directly.

## 6. Algebra

**Transfer matrices.** By depth, A_U is block tridiagonal, and the block from depth d to
d + 1 is diag(χ_d)(I + A), where χ_d marks the vertices with d in D. A descending walk of U
from the origin is a walk of G whose i-th vertex *has some* path of length i. Every path is
one; not conversely.

**Where algebra fails.** The no-repeat condition is not a product of fixed matrices. e is a
min-plus fixed point (e = δ ⊕ A e). l is not a max-plus fixed point: stepping back and
forth along one edge already diverges. Forbidding only repeats within the last m steps does
give finite matrices and sets D_m ⊇ D, exact at m = |G|, and on a tree already at m = 1
(non-backtracking walks). The error is all cycles. An exact algebra (nilpotent generators)
costs 2^|G|.

**What does respect it** is the order structure of Theorem 1: sections are closed under max
and min.

## 7. Symmetry

Twin swaps and local lifts were studied before. New here: how much the root matters.

| Checked | Result |
| --- | --- |
| all 1457 steps to G6 | only for U = one edge does an automorphism of U move the origin |
| 0^ω and 01^ω to G6 | Aut U is the stabiliser of the origin; G6: 842 orbits on 1189 nodes (log₂\|Aut\| ≥ 60), and 197 on 365 (≥ 31) |

So the origin seems to be **intrinsic**: it can be found from the bare graph. Proving it is
open, and is a step towards recovering (G, r) from U(G, r).

## 8. Open

- Is the origin fixed by every automorphism of U(G, r), for G with two or more edges?
- Exactly two sections if and only if the root is on a bridge?
- What is the highest flat copy, and how far does it reach? How many sections does a step
  have in general (a partition function of height functions)?
- Do the eigenvalues of G_k along 0^ω, scaled by the largest, have a limit?

## Checks

`mojo run -I mojo mojo/check_geometry.mojo` (under a minute) checks sections 1 to 5 and 7.
[`../lean/Unfolding/Flat.lean`](../../lean/Unfolding/Flat.lean) has section 2, with standard
axioms only. Figures: `mojo/draw_geometry.mojo`.
