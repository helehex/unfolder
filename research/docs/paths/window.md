# Why every node of G6 has nearly the longest path: core, pendants, flat columns

2026-12-26. Follows [`shortcut.md`](../hardness/shortcut.md), Question W, and uses the
exact table of [`path-lengths.md`](path-lengths.md). The script is
[`../mojo/core_pendant.mojo`](../../mojo/core_pendant.mojo) (seconds).
Status words as in [findings](../findings.md). Table values are the stored lower bounds; they are
exact at 1180 of 1189 nodes, and the other 9 are open at one length each.

## Result

**Question W is true in G6, and the offset has a structure that explains it.** Nothing here
is proved for all k. What is proved is the exact rule for the pendant part (R1); what is
checked is the rest, in G5 and G6 of 0^ω only.

| | G5 | G6 |
| --- | --- | --- |
| nodes | 59 | 1189 |
| 2-connected **core** that holds the origin | 28 | 584 |
| pendant components (all attach at one core node) | 22 leaves, 3 of size 3 | 560 leaves, 10 of size 3, 3 of size 5 |
| longest path to a core node, from … to … | 20 … 23 | 486 … 490 |
| longest path overall, ℓ_max | 24 | 493 |
| ℓ_max + 1 over core size | 25/28 = 0.89 | 494/584 = 0.85 |

![The longest path to (u, d) for three columns u of G5](../../figures/shortcut/columns.svg)

## R1: outside the core the offset is exact (proved here, checked)

Each pendant component hangs at a single core node c. A path from the origin enters it
through c and cannot come back, so D(v) = D(c) + {lengths of paths from c to v inside the
component}. This is the block argument of [`path-lengths.md`](path-lengths.md). So

ℓ(v) = ℓ(c) + p(v), p(v) the longest path from c to v inside the component.

Checked on all 605 pendant nodes of G6: l(v) − l(c) − p(v) = 0 in every case. With
components of at most 5 nodes, p(v) ≤ 3, so **ℓ_max = (largest core value) + 3 in G6**
(490 + 3) and **+1 in G5** (23 + 1). The top of the window comes from one pendant
component at the end of the best core path.

## R2: inside the core, each column is flat by parity (checked)

Write the nodes of G6 as (u, d), u a node of G5 and d the last letter, which is also the
distance from the origin. In the column of u:

- ℓ(u, d) takes one value for even d and one for odd d over the middle of the column, and the
  two differ by exactly 1. The second half of that is proved, below.
- Of the nodes with d ∈ D(u), only 53 are off their column's value, all within 4 of the bottom of
  D(u) or 2 of its top ([`check_levels.mojo`](../../mojo/check_levels.mojo)).

The ramp at the top is the one that makes the maximum: the column of the end of a longest path
of G5 (ℓ5 = 24, e = 8) climbs by 1 per step over the last four depths, to 493 at d = 25 = ℓ5 + 1.

## Column levels

2026-12-29. The **level** of the column u is the usual value of ℓ(u, d) over d ∈ D(u).

![G5 with the level of each column of G6](../../figures/core/levels.svg)

**Half of every column is free (proved).** For two-coloured G, root r, d ∈ D_G(v) and a next
root other than (v, d+1),

ℓ(v, d+1) = ℓ(v, d) + 1, and D_U(v, d+1) = D_U(v, d) + 1.

Proof. (v, d+1), made by staying, is a leaf of U(G, r) whose one neighbour is (v, d)
(Lean, `stay_leaf` in [`Cover.lean`](../../lean/Unfolding/Cover.lean)). So a path to it is a path to
(v, d) and one step, and no path to (v, d) passes through it. ∎

So the path search for the next graph only has to run on G without its stay leaves.

**The rest, in G6 (checked, [`check_levels.mojo`](../../mojo/check_levels.mojo)).**

| Column u of G5 | How many | Level |
| --- | --- | --- |
| dead (only lassos end at u), not next to the origin | 33 | 1 + the largest level of a neighbour |
| live, at odd distance e from the origin | by e | 487 |
| live, e = 2 | 5 | 486 |
| live, e = 4 | 3, and 1 | 488, and 486 at 0.0.1.2.4 |
| live, e = 6 | 2 | 488 |

Apart from its stay leaf, the neighbours of (u, d) are the nodes (w, d±1) with w next to u, so
a path enters it from one of them and over the middle depths its level is at most 1 + the largest
level next to it. A dead column attains that: some longest path to its best neighbour misses
(u, d). For a live u at even distance, level 486 = 487 − 1 says that every longest path to each
neighbour of level 487 runs through (u, d), and 488 = 487 + 1 that some such path avoids it.

**Not explained:** why 487, and why the live columns at distance 2 (and 0.0.1.2.4) are the
ones no longest path can avoid. The levels are certified in the sense that every column has a
node whose lower and upper bounds both equal its level; no shorter argument is known. G6 of
0^ω is the only graph where this can be read: the columns of G5 over G4 are not flat.

So the offset ℓ_max − ℓ(v) is **(top-of-window pendant bonus) + (core spread) + (parity)**:
7 = 3 + 4 in G6, 4 = 1 + 3 in G5.

## Other histories

2026-12-29. The same columns over every sixth graph with at most 450 nodes: 177 histories
(G5, r5) with G5 taken up to isomorphism and r5 up to symmetry, next root the copy of r5.
[`level_pattern.mojo`](../../experiments/level_pattern.mojo) finds paths by search, so every
length here is a **lower bound** and no upper bound was computed. Each graph was searched
twice for 45 s and the longer path kept at every node. A second search raises some lengths by a
few, so the exceptions below may be fewer in truth. A column whose level is under half the longest
path lies behind a cut near the root and is left out.

![Longest path against size, and the spread of the levels](../../figures/core/histories.svg)

| Statement on G6 of 0^ω | In the other 177 histories |
| --- | --- |
| all column levels are close together | holds: live columns differ by at most 5 (167 of 177 by at most 3), all columns by at most 6 |
| the longest path is about 0.41 of the nodes | found lengths are 0.378 to 0.429 of the nodes |
| live columns have one level at each parity of the distance, with few exceptions | 2340 of 2819 live columns take their parity's usual level (83%) |
| a dead column is 1 + its largest neighbour level | fails in 607 of 4130 columns |

So the flat window is not special to the always-origin history, and the exact rules of
"Column levels" are only partly general. The search has no certificate that a longer path does
not exist, so a failure of a rule here is not a proof that it fails.

## Why a proof is not here

The window says the core behaves like a Hamiltonian-connected graph with a small deficiency:
the best path misses 16% of the core, but for every other end node the same loss, give or take
four, is enough. Routes I see, none finished:

1. **Pósa rotations.** From a longest path P ending at x, rotating at a neighbour of x gives
   another path of the same length with another end. If the ends so reached cover every column,
   ℓ(v) = ℓ_core_max for the ends and ℓ_core_max − O(1) after a detour for the rest.
   Needs an expansion property of the core that I have no argument for. The search that found
   the 493 used exactly these moves.
2. **Flat boxes** ([`rooted-growth.md`](../growth/rooted-growth.md), [`cuts.md`](../growth/cuts.md)). A box
   in G_k gives every target in the next box every length of its parity in a window of width
   about the box area, which explains **flatness of a column** but not that the level is within 4
   of the global maximum: the boxes have side at most c_k, and the proof says nothing about reaching
   *all* of the core with one path.
3. **A direct extension argument.** A longest path to (u, d) can be extended to (u, d+2) through
   (w, d+1) when it has not used those two nodes. That gives ℓ(u, d+2) ≥ ℓ(u, d) + 2 in the
   unblocked case and nothing otherwise. Flatness says the blocked case is the typical one,
   because every column is already near the cap, so this argument cannot prove it.

## What shortcut would follow, and assuming what

Assume, for all k, (P) flatness by parity as above and (G) no gaps from the origin, which holds
in G5 and G6 (the table). Then each column u of G_k carries one level L(u) with ℓ(u, d) fixed by
L(u), d's parity and end ramps, and the children of x in G_(k+1) satisfy
C(x) = 1 + ⋃ D(neighbours of x) = [min e(N[x]) + 1, max ℓ(N[x]) + 1] with ℓ read from L. So
**G_(k+1) is determined by the multiset of column levels L(u) and the distances e(u) of G_k,
which is a table of about |G_k| numbers instead of |G_k|^2 depths.** This is the compression
that [`storage.md`](../storage.md) was after, and it would let G7's size be computed from G6's
table with no path search (done, up to 16 nodes of uncertainty, in `path-lengths.md`).

It is **not** a shortcut in the sense of the plan, for two reasons. The table L(u) for the
next level is the longest-path table of G_(k+1), which the assumptions do not give. And even
the size of the next graph is only bounded above by the range formula
N_(k+1) ≤ 1 + Σ_u (max ℓ(N[u]) − min e(N[u]) + 1) (proved: C(x) lies in that range). It is
sharp at G4 (12) but overshoots at G5 (61 against 59) and G6 (1201 against 1189), because some
depths of the right range are skipped. So the exact count needs more than ℓ and e.

## What bounds the core: a small matching

2026-12-27. By R1 a path from the origin leaves the core only at its very end, so it has at
most 3 nodes beyond the core. The loss inside the core, 584 nodes against at most 491 on a
path, has a plain cause.

**The bound (proved).** A path on p nodes contains ⌊p/2⌋ disjoint edges. So p ≤ 2ν + 1,
where ν is the size of a [largest matching](https://en.wikipedia.org/wiki/Matching_(graph_theory)).
Every G_k is bipartite, so by [Kőnig's theorem](https://en.wikipedia.org/wiki/K%C5%91nig%27s_theorem_(graph_theory))
ν is the size of a smallest vertex cover C, and the nodes outside C are a largest independent
set I, with every neighbour of I in C.

| | core | colour classes | ν = \|C\| | \|I\| | path nodes in the core, at most | known |
| --- | --- | --- | --- | --- | --- | --- |
| G5 | 28 | 14, 14 | 12 | 16 | 25 | 24 |
| G6 | 584 | 303, 281 | 249 | 335 | 499 | 491 |

**Checked, G5 and G6 of 0^ω**
([`check_core_obstruction.mojo`](../../mojo/check_core_obstruction.mojo), which finds a set I,
checks directly that it is independent, and counts its neighbours N(I); in G6, N(I) is the
whole of C). So every path misses at least 85 of the 584 core nodes of G6, and a path from
the origin has at most 498 + 3 = 501 edges (the longest has 493).

The same count for a set I that is not a largest one is the form used below. For any
independent I, a path has at most (nodes outside I) + |N(I)| + 1 nodes, because each node of
I on it, except the last, is followed by its own node of N(I) (Lean,
`IsPath.length_le_independent` in [`Cover.lean`](../../lean/Unfolding/Cover.lean)).

By depth d = last letter, |I| is 18, 16, 18, 16, … and |N(I)| is 10, 14, 10, 14, … for every
depth from 7 to 21, so two layers together lose 10. Only 13 of the 335 nodes of I are dead,
so this is not the leaf-like behaviour of dead nodes alone.

![The independent set I of the core of G6 and its neighbours, by depth](../../figures/core/profile.svg)

**What does not explain it** (checked, G2 to G6):

- *Colour classes.* They are almost balanced: 1/1, 3/2, 6/6, 30/29, 600/589, so twice the
  smaller class plus 1 is no bound near ℓ. In the core it gives 563 against 499.
- *The whole graph.* Its matching gives no more than the dead nodes do: from G4 to G6 the
  dead nodes are an independent set that attains 2ν + 1, which for G6 is 1150 edges. Dead
  nodes are independent because an edge (x, e)—(y, e+1) needs e ∈ D(x), so a dead node has
  edges only to live nodes one layer shallower ([`check_dead.mojo`](../../mojo/check_dead.mojo)).
- The leaves are what spoil it. A path uses at most two of the 586 leaves of G6. Removing
  them all and allowing two back, the matching gives at most 8, 26, 516 edges for G4, G5, G6,
  against 7, 24, 493 (checked, same program).

### I is a set of whole columns of G5

**Checked** (`check_core_obstruction.mojo`). I is exactly the core nodes of **34 whole
columns** of G5: a column that meets I lies in it. These 34 nodes of G5 are independent and
have 25 neighbours, so they are a largest independent set of G5 (59 − 25). It is not the only one.
The dead nodes of G5 are also 34 in
number, and agree with these columns on 39 of the 59 nodes of G5.

**Lemma (lifting).** Let G be connected, two-coloured, with at least one edge, and root r.
Let S be independent in G, and let I_S = {(u, d) : u ∈ S, d ∈ D(u)}, the live nodes of
U = U(G, r) over S.

1. I_S is independent in U. An edge (x, e)—(y, e+1) has y ∈ N[x]; with both ends over S,
   y = x since S is independent, and then e and e+1 are both in D(x), which parity forbids
   (Lean, `lift_independent`).
2. For each (u, d) ∈ I_S the node (u, d+1), made by staying, is a leaf: its one neighbour is
   (u, d). Edges from it downwards need d+1 ∈ D(u), which parity forbids. Edges from it
   upwards go to (x, d) with u ∈ N[x] and d ∈ D(x); a neighbour x of u has the other colour,
   so d ∉ D(x). So x = u (Lean, `stay_leaf`).
3. Let U° be U without its leaves, which still holds I_S, and L the neighbours of I_S in U°.
   A path of U has at most two leaves, at its ends, and the rest is a path of U°. By the
   bound above, it has at most |U°| − |I_S| + |L| + 1 nodes there, so at most that plus 2
   in U. ∎

The lemma needs D on G, but no path search on U.

**Checked** ([`check_lift.mojo`](../../mojo/check_lift.mojo)), with S the dead nodes of G_k or
the set that `hall_set` returns on G_k. Longest path (edges) of G_(k+1) of 0^ω at most:

| | dead(G_k) | hall_set(G_k) | matching on G_(k+1) | known |
| --- | --- | --- | --- | --- |
| G4 | 10 | 9 | 8 | 7 |
| G5 | 32 | 31 | 26 | 24 |
| G6 | 535 | 531 | 516 | 493 |

The matching column is the best this kind of count can do, and needs G_(k+1) itself. The
lifted bound over the known value goes 1.29, 1.29, 1.08 (hall_set column), while the
difference goes 2, 7, 38. Three points do not show a trend.

Heuristic, not proved: |I_S| = Σ_{u∈S} |D(u)|, while each w in N(S) puts about as many nodes
in L as the union of D(u) over its neighbours u in S. Where those sets have one parity and
about the same range, the loss is about |D| times |S| − |N(S)|, minus a boundary term. A
column has a node in every other layer, so **two layers together lose |S| − |N(S)|**: 9 for a
largest independent set of G5, against 10 in the middle of the core of G6.

What this does and does not say.

- **The window.** A path of U° misses at least |I_S| − |L| − 1 of the nodes of I_S (from the
  34 columns: 330 − 260 − 1 = 69 in G6). Which ones depends on the path. The core bound
  misses 85 and the longest path known misses 93. This says why a path cannot use the whole
  core, not why the ends of longest paths cover every other column: that is still W.
- **Not proved:** that |S| > |N(S)| is possible in every G_k, or that the loss stays a fixed
  fraction. Both are statements about G_k, not about the lift.
- **The growth constant.** It does improve the upper bound a little, through the leaves
  alone: c ≤ 0.1455 along the always-origin history, from 0.1494
  ([`growth-constant.md`](../growth/growth-constant.md), section 3).

Open: whether the lifted bound stays within a constant factor of the longest path for
k ≥ 7, and whether G_k has an independent set larger than its neighbourhood for every
k ≥ 5.

## A recursion for ℓ_max

| k | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- |
| N_k | 2 | 5 | 12 | 59 | 1189 |
| ℓ_k | 1 | 2 | 7 | 24 | 493 |
| ℓ_k / N_k | 0.50 | 0.40 | 0.58 | 0.41 | 0.41 |
| N_(k+1) / (N_k ℓ_k) | 2.5 | 1.2 | 0.70 | 0.84 | |
| ℓ_(k+1) / ℓ_k² | 2.0 | 1.75 | 0.49 | 0.86 | |

Two things look stable and neither is proved: ℓ_k/N_k ≈ 0.41 at k = 5 and 6, and
N_(k+1) ≈ 0.84 N_k ℓ_k (k = 4, 5 only; the ratio was 0.70 and 1.2 earlier). Together they would give ℓ_(k+1) ≈ 0.41 · 0.84 · N_k ℓ_k ≈ 0.86 ℓ_k²,
which matches 493 and agrees with the squaring in Theorem D, but with only two data points
this is a pattern to test on G7, not an expectation. The fraction 0.41 is that of a path through
the core (a bit under half of all nodes) at 85% of its nodes.

## Where this leaves the shortcut

- **Proved:** R1 and the range bound.
- **Checked, G5 and G6 only:** the core and pendants, R2, the window, the three ratios.
- **Open:** a proof of W; why the live columns have the levels they have; whether (P) and (G) persist; a recursion for
  ℓ_max. If W holds the rule is explosive **and** predictable at this scale: one number per
  column. If it fails at some k, that k is where a shortcut would first be impossible.
