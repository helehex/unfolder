# The growth constant of a history

2026-12-26. Every history has a number

> **c = lim log₂|G_k| / 2^k**, so |G_k| = 2^((c + o(1)) 2^k).

It is half the constant e of [`rooted-growth.md`](rooted-growth.md). This note asks how c
depends on the history.

| Statement | How it is known |
| --- | --- |
| c exists: log₂(\|G_k\|+1)/2^k never increases, and stays above 2^−518 | proved, Lean (`Rate.lean`, `theorem_D`) |
| A lattice L(M, H) in G gives L(≈MH/2, ≈MH/2) in U(G, r), for every root | by hand; the paths are checked by `check_squaring.mojo` |
| **c depends on the history.** Some histories have c ≥ 0.1219, others c ≤ 0.1157 | by hand, with computed lattices and bounds |
| c ≥ 0.0195 for every history | by hand, from the computer start of Theorem D |
| Along the always-origin history **without stays**, c′ < c, and c′ > c/2 | by hand, with computed lattices |
| In every history, G_k has paths of \|G_k\|^(1−o(1)) edges from every node | by hand, from the Lean rate theorem |
| c is upper semicontinuous on histories | proved |
| Is c continuous? Which history has the largest c? | **open** |

![Bounds on c](../../figures/growth-constant/bounds.svg)

## 1. Why c exists

U(G, r) has at most |G| (|G| + 1) nodes, so |G_(k+1)| + 1 ≤ (|G_k| + 1)². Hence
c_k = log₂(|G_k| + 1) / 2^k never increases, and every c_k is an upper bound on its limit.
Theorem D keeps it positive.

c_k depends only on the first k − 1 roots. So c = inf c_k is an infimum of locally constant
functions of the history: **upper semicontinuous**.

```mermaid
flowchart LR
  U["upper bound:<br/>one graph G_k, or a bound on its size"] --> C["c"]
  L["lower bound:<br/>a lattice inside G_k"] --> C
```

## 2. Squaring a lattice, without waste

L(M, H) is the lattice of [`rooted-growth.md`](rooted-growth.md): nodes (x, y), x + y even,
0 ≤ x ≤ M, 0 ≤ y ≤ H, edges between diagonal neighbours. It has about MH/2 nodes.

**Lemma.** Let M ≥ 64 be a multiple of 4, H ≥ 32 even, and let the connected graph G
contain L(M, H). Then for **every** root r, U(G, r) contains L(M′, H′) with

> M′ = (M − 52)(H − 17)/2 and H′ = (M − 28)(H − 7)/2 − M − 3H − 16.

Both are about MH/2, the number of nodes of the lattice we started from. Lemma 2 of
Theorem D keeps only a constant fraction of each side. This one keeps everything up to
the margins.

**Proof.** Take a shortest path from r to the lattice, of length t₀. It meets the lattice
only at its end z = (s, w). Reflect so that w ≤ H/2 and s ≥ M/2. Two kinds of move are
used: **sideways** inside two rows, and **up or down** inside two columns, both zigzags.

**The path q** of end nodes. A comb with its base on row H − 10, in blocks of four columns
from column 8 to column M − 8. Each block has a tooth of depth H − 17, reaching down to
row 6, except that the blocks within 12 columns of s are left flat. At least M/4 − 13
blocks are full, so q has at least M′ edges.

![The path of end nodes](../../figures/growth-constant/target.svg)

**A path from z to v = (t, u) on q**, in seven moves:

1. down from z to row 1, in two columns;
2. west to column 1, in rows 0 and 1;
3. north to row H − 4, in columns 0 and 1;
4. east along a comb with its base on row H − 4, in blocks of four columns, up to column M − 4;
5. north to row H, in columns M − 4 and M − 3;
6. west to column t, in rows H − 1 and H;
7. south to v, in columns t − 1 and t.

In move 4 the blocks around column t are replaced by one **under-pass**: down to the left
of v, across in rows u − 4 and u − 3, and up again to the right. That leaves the way down
to v free. The blocks next to column s are flat, so that teeth miss move 1. Of the other
blocks, F = M/4 − 7 carry a tooth of any depth d from 0 to H − 7, each chosen separately.

![One path from z to v](../../figures/growth-constant/spend.svg)

These seven pieces are disjoint. The only close call is an under-pass over column s. It
happens only when |t − s| ≤ 8, where q is flat and high (u ≥ H − 11), so the under-pass
stays above row H/2 and above move 1.

**Lengths.** The teeth add 2d each, so from z to v there is every length
ℓ₀(v), ℓ₀(v) + 2, …, ℓ₀(v) + 2F(H − 7). As v moves along q, ℓ₀(v) changes by at most
M + 3H + 16 (the under-pass, move 6 and move 7). So all of q shares a window of lengths of
height at least 2F(H − 7) − M − 3H − 16 = H′. Lemma 0 of Theorem D turns q and its window
into L(M′, H′). ∎

**Margins.**

| Claim | Because |
| --- | --- |
| q has at least M′ edges | M/4 − 4 blocks, at most 8 flat, 2H − 30 edges in a full one |
| at least F = M/4 − 7 free blocks | M/4 − 2 blocks in move 4; the under-pass takes at most 3 and column s at most 2 |
| the under-pass leaves columns t − 1, t free above | it goes down in columns at most t − 3 and up in columns at least t + 2 |
| it stays above move 2 | its lowest row is u − 4 ≥ 2 |
| it misses move 1 | for \|t − s\| ≥ 9 its columns miss s − 1, s + 1; else its rows are at least H − 15 > H/2, as H ≥ 32 |
| ℓ₀ varies by at most M + 3H + 16 | it is (M − t) + 3(H − u) up to a few steps, with t ≥ 8 and u ≥ 6 |

`mojo run -I mojo mojo/check_squaring.mojo` writes these paths out and checks that they are
self-avoiding, that the teeth add what is stated and that the window is that wide: every z
and every v on L(64, 32) and L(80, 40), a sample on larger ones up to L(488, 460). About a
minute.

**From a lattice to c.** Write A = MH. The lemma gives A′ ≥ (A²/4)(1 − ε), with ε of order
1/M + 1/H, which shrinks doubly exponentially. So A/4 squares at each step, and

> **c ≥ log₂(M H / 4) / 2^k**, up to the small ε terms, when G_k contains a large L(M, H).

The programs apply the lemma step by step until the ε terms no longer show. Exactly: with
M rounded down to a multiple of 4 and H to an even number, one step gives
M′H′/4 ≥ (MH/4)² (1 − ε) with ε = 87/M + 26/H. ε only falls and the later steps weigh
1/2 + 1/4 + … = 1, so c ≥ log₂(MH(1 − ε)/4) / 2^k at any step k with ε < 1. The audit
repeated every bound of this note in integers this way.

The lemma uses no stay, so it holds word for word for the rule without stays
([`no-stay.md`](../other-rules/no-stay.md)).

## 3. c depends on the history

Two choices of the first few roots. Every later root is free in both.

| First roots | Lattice or size | So |
| --- | --- | --- |
| the origin, 6 times | G₇ contains L(492, 460) | c ≥ 0.1219 |
| 0, 0.0, 0.0.1, 0.0.0.1, 0.1.1.2.2, 0.0.1.1.2.6, origin of G₇ | \|G₈\| ≤ 816,164,141 | c ≤ 0.1157 |

**The lattice.** In G₆ of the always-origin history, take the saved longest path without the
origin. Every vertex on it has all lengths of its parity from at most 25 to at least 486
([`path-lengths.md`](../paths/path-lengths.md)). Lemma 0 gives L(492, 460) in G₇.

**The bound.** A path crosses the blocks of G in order, and inside a block it alternates
between the two colours. So its length is at most the sum, over the blocks, of twice the
smaller colour class. That bounds every D(v), hence |U(G, r)|
(checked against the true size on every step up to G₆). For G₈ it is applied to a
graph that contains G₇, built from the same bounds on G₆.

So the two sets of histories stay apart for ever: their sizes differ by a factor that is
itself doubly exponential. **The first seven roots are never forgotten**, whatever follows.
Near the root it is the opposite: unfolding forgets its seed ([`structure.md`](../rule/structure.md)).
Continue both with leaf steps: their balls of every radius come to agree, while their sizes
stay this far apart.

**A sharper upper bound after six origin roots (by hand, with checked numbers).** Every
length d ∈ D(u) gives the next graph the leaf (u, d+1) ([`window.md`](../paths/window.md), Lifting). A
path uses at most two leaves. The table of D on G₆ gives G₇ at least 282,669 leaves, so with
|G₇| ≤ 566,198 the longest path of G₇ has at most 283,530 edges, whatever r₇ is. Then
|G₈| ≤ |G₇| · 283,531 + 1, and **c ≤ 0.1455** instead of the 0.1494 that |G₇| alone gives
([`check_leaf_bound.mojo`](../../mojo/check_leaf_bound.mojo)). The leaf step is in Lean
(`stay_leaf`).

**The range.** c ≤ c₆ ≤ log₂(1285)/64 < 0.1614 for every history, since no sixth graph has
more than 1284 nodes. Below, every G₉ contains L(128, 64)
([`rooted-growth.md`](rooted-growth.md), computer start), so c ≥ 0.0195. With only the
start that is in Lean, c ≥ 2^−518.

**The always-origin history is not special at small sizes.** Over all 5948 histories:

| Graph | Fewest nodes | Always-origin history | Most nodes |
| --- | --- | --- | --- |
| G₄ | 12 | 12 | 13 |
| G₅ | 41 | 59 | 60 |
| G₆ | 319 | 1189 | 1284 |

Whether some history has a larger c than the always-origin history is open.

## 4. Without stays

Along the always-origin history without stays (G′₁ one edge), write c′ for its constant.

| Bound | From |
| --- | --- |
| c′ ≤ 0.0928 | \|G′₇\| ≤ 3751 |
| c′ ≥ 0.0816 | G′₈ contains L(3080, 2599): a long path found in G′₇ whose vertices share a window of lengths |
| 0.1219 ≤ c ≤ 0.1455 | the lattice above, and the bound of section 3 |

Hence c/2 < c′ < c, and for all large k

> **|G_(k−1)| < |G′_k| < |G_k|.**

Dropping the stays costs less than one step, but more than nothing. This sharpens
|G_(k−9)| ≤ |G′_k| for this history, and settles that the two constants differ.

## 5. Longest paths almost square

**In every history, every node of G_k starts a path of |G_k|^(1−o(1)) edges.**

Let ℓ be the longest path from the next root r_k. Each vertex of U(G_k, r_k) has at most
ℓ + 1 depths, so |G_(k+1)| ≤ |G_k| (ℓ + 1) + 1. Since |G_(k+1)| = |G_k|^(2−o(1))
(`eventually_almost_square`), ℓ = |G_k|^(1−o(1)). From any other node, walk to that path
and follow its longer half. ∎

So the longest path L_k of G_k satisfies log L_(k+1) / log L_k → 2. The conjecture
L_(k+1) ≥ L_k²/3 is true up to a factor L_k^(o(1)).

## 6. Is c continuous?

c is upper semicontinuous (section 1). Lattices give the other side. Let

> a = sup of log₂(M H / 8) / 2^k over the lattices L(M, H) in G_k with M, H ≥ 1000.

From M, H ≥ 1000 the lemma gives M′H′/8 ≥ (MH/8)², so each term is a lower bound on c.

It is a supremum of functions of finitely many roots, so **lower semicontinuous**, and
a ≤ c. So c is continuous at every history with a = c: where lattices account for the whole
size. We do not know that they do. The lemma keeps the exponent of a lattice exactly; what
is missing is that all but a factor |G_k|^(o(1)) of G_k is lattice-like.

```mermaid
flowchart LR
  a["a: from lattices<br/>lower semicontinuous"] -->|"a ≤ c"| c["c: from sizes<br/>upper semicontinuous"]
  c -.->|"a = c ?"| a
```

## Reproduce

From `research/`:

```
mojo run -I mojo mojo/check_squaring.mojo                # section 2
mojo run -I mojo mojo/growth_constants.mojo              # section 3
mojo run -I mojo mojo/growth_constants.mojo --no-stay    # and section 4, about 3 minutes
mojo run -I mojo mojo/draw_growth_constant.mojo          # figures
```

In the no-stay search a length is recorded only when a path was walked, and the graph it
searches is built from such lengths, so the lattice it reports is inside G′₈.
