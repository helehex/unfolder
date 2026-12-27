# Why every node of G6 has nearly the longest path: core, pendants, flat columns

2026-12-26. Follows [`shortcut-histories.md`](shortcut-histories.md), Question W, and uses the
exact table of [`path-lengths.md`](path-lengths.md). The script is
[`../mojo/core_pendant.mojo`](../mojo/core_pendant.mojo) (seconds).
Status words as in [findings](findings.md). Table values are the stored lower bounds; they are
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

![The longest path to (u, d) for three columns u of G5](../figures/shortcut/columns.svg)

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

- ℓ(u, d) takes **one value for even d and one for odd d** over the whole middle of the
  column, and the two values differ by exactly 1 (checked: all 58 columns that have both
  parities; the origin column is the odd one out).
- 1066 of the 1189 nodes equal their column's value for their parity. The other 123 are within
  1 step of the bottom of the column (d = min D(u)) or within 3 steps of its top
  (d = ℓ5(u)+1), except 12 nodes that are within 5 of the bottom of their column.
- So ℓ(u, d) = L(u) or L(u) − 1, the largest number of the parity of d that is at most the column
  level L(u), apart from ramps at the two ends.

The ramp at the top is the one that makes the maximum: the column of the end of a longest path
of G5 (ℓ5 = 24, e = 8) climbs by 1 per step over the last four depths, to 493 at d = 25 = ℓ5 + 1.

The column levels L(u) are 487 to 490 on the core and show **no simple dependence**
on the distance e5(u), the parity, ℓ5(u), or whether u is in the G5 core: for ℓ5(u) = 24 the
levels are 488, 489, 491 and 493, for ℓ5(u) = 21, 488 to 490.

So the offset ℓ_max − ℓ(v) is **(top-of-window pendant bonus) + (core spread) + (parity)**:
7 = 3 + 4 in G6, 4 = 1 + 3 in G5, and the core spread is the part without a rule.

## Why a proof is not here

The window says the core behaves like a Hamiltonian-connected graph with a small deficiency:
the best path misses 16% of the core, but for every other end node the same loss, give or take
four, is enough. Routes I see, none finished:

1. **Pósa rotations.** From a longest path P ending at x, rotating at a neighbour of x gives
   another path of the same length with another end. If the ends so reached cover every column,
   ℓ(v) = ℓ_core_max for the ends and ℓ_core_max − O(1) after a detour for the rest.
   Needs an expansion property of the core that I have no argument for. The search that found
   the 493 used exactly these moves.
2. **Flat boxes** ([`rooted-growth.md`](rooted-growth.md), [`cuts.md`](cuts.md)). A box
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
that [`storage.md`](storage.md) was after, and it would let G7's size be computed from G6's
table with no path search (done, up to 16 nodes of uncertainty, in `path-lengths.md`).

It is **not** a shortcut in the sense of the plan, for two reasons. The table L(u) for the
next level is the longest-path table of G_(k+1), which the assumptions do not give. And even
the size of the next graph is only bounded above by the range formula
N_(k+1) ≤ 1 + Σ_u (max ℓ(N[u]) − min e(N[u]) + 1) (proved: C(x) lies in that range). It is
sharp at G4 (12) but overshoots at G5 (61 against 59) and G6 (1201 against 1189), because some
depths of the right range are skipped. So the exact count needs more than ℓ and e.

## What bounds the core: an independent set (proved bound, checked sets)

2026-12-27. R1 says the longest path leaves the core only at its very end, so the longest
path has at most (core nodes on a path) + 3 nodes beyond the core. The loss inside the
core, 584 nodes against at most 491 on a path, has a plain cause.

**Lemma (proved).** If I is an independent set of a graph on m nodes, a path has at most
|N(I)| + 1 nodes of I, so at most m − |I| + |N(I)| + 1 nodes.
*Proof.* After each node of I on the path, except the last, the path steps to a neighbour of
it; these steps are different nodes of N(I). ∎

The best I is a Hall violator of a maximum matching in the bipartite double cover of the core
(Kőnig). [`check_core_obstruction.mojo`](../mojo/check_core_obstruction.mojo) finds it, and
then checks directly, without the matching code, that I is independent and counts N(I).

| | core | classes | I | N(I) | path nodes in the core, at most | known |
| --- | --- | --- | --- | --- | --- | --- |
| G5 | 28 | 14, 14 | 15 | 11 | 25 | 24 |
| G6 | 584 | 303, 281 | 335 | 249 | 499 | 491 |

**Checked, G5 and G6 of 0^ω.** So at least 85 of the 584 core nodes of G6 are missed by every
path, and the bound is within 8 of the best path found, from a certificate that one reads in
a few lines. The longest path of G6 is then at most 498 + 3 = 501 edges (it is 493).

I is not an accident of the search: by depth d = last letter, |I| is 18, 16, 18, 16, … and
|N(I)| is 10, 14, 10, 14, … for **every** depth from 7 to 21, so each layer loses about 5
nodes, and the loss is the depth range times a fixed number. Nodes of I are mostly alive
(only 13 of 335 are dead), so this is not the leaf-like behaviour of dead nodes alone.

**Obstructions that do not work** (checked, G2 to G6, the same program set):

- *Parity.* The two-colouring is almost balanced: classes 1/1, 3/2, 6/6, 30/29, 600/589, so
  2 min + 1 is no bound near ℓ. In the core it is 303/281, bound 563.
- *Independent sets of the whole graph, and the dead nodes.* Dead nodes are independent (an
  edge (x, e)—(y, e+1) needs e ∈ D(x), so a dead node has edges only to alive nodes below), but
  their bound is 1150 for G6, and any independent set of the whole graph is no better
  (greedy: 1151). The 586 leaves cost almost nothing in this count, because a path may use
  only two of them, which is the leaf rule, n − (leaves) + 2 = 605.
  [`check_dead.mojo`](../mojo/check_dead.mojo).

What is still open: why I has this shape in every depth (a statement about columns of
G_(k−1), where the same columns would recur at each depth), and whether the bound stays
within a constant of the longest path for k ≥ 7. If the loss per layer is a fixed
number s_k of the columns, then ℓ_k + 1 ≥ (core) − s_k · (depth range) − c is the thing to
prove from below, and the Hall bound is the matching upper side.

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
- **Open:** a proof of W; why L(u) is what it is; whether (P) and (G) persist; a recursion for
  ℓ_max. If W holds the rule is explosive **and** predictable at this scale: one number per
  column. If it fails at some k, that k is where a shortcut would first be impossible.
