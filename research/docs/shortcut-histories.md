# Shortcut, part 2: roots as input, explicit unfoldings, easy vertices

2026-12-26. Follows [`shortcut.md`](shortcut.md) (Theorem 1: computing U(G, r) from an
arbitrary G is NP-hard; G_k has unbounded treewidth). That result is mostly "longest path is
hard". This note goes at the rule itself. **Result: no theorem about histories in either
direction. Exact blocks for each route, three small proved facts, and one lead worth a proof.**

Status words as in [findings](findings.md).

## 0. Fixing the question

**History.** A list r_1 = 0, r_2, …, r_(k−1), with r_i a node of G_i; G_(i+1) = U(G_i, r_i)
with arrows forgotten. A node of G_i is its depth word, i letters. **Query**: a word x.
**MEMBER-H**: is x a node of G_k?

**Input size.** Two honest measures, which differ a lot.

| Encoding | Size n | Contains |
| --- | --- | --- |
| anchored words in {0,1}\*: root = origin (letter 0) or stay leaf (letter 1), as in [`structure.md`](structure.md) | k | histories of the form H₀/H₁ only |
| arbitrary roots: each r_i written as i letters, each letter in binary | Σ i·⌈log₂(ℓ_i+2)⌉, at least k and up to about k·2^k | every history |

The second is exponential in k for the deep roots that matter, and a history then carries
up to Σ log₂|G_i| bits, which is ≥ 2^(k−519) by Theorem D. Counts so far (checked): root
sequences reaching G6 number 5948, against 1412 different G6.

**Upper bound (proved, standard).** |G_k| ≤ 2^(2^k). Deciding MEMBER-H by listing paths takes
time 2^(2^(2^(O(k)))), and a depth-first search needs space |G_k| bits, so 2^(2^(O(k))). In
terms of n this is the same or worse. **Lower bound: none.** "Hard" would mean a reduction,
for instance NP-hardness in n; that would still leave a gap to the upper bound of one or two
exponentials, so even the best realistic theorem leaves a lot open.

## 1. Route 1: the roots as input

**Fact 1 (proved, checked).** For two-coloured connected G and any root r, the nodes
(v, dist(r, v)) induce a copy of G in U(G, r). Also D_G(v) ⊆ D_U((v, dist v)): paths of the
copy are paths of U.

Proof. Two copy nodes (u, e(u)), (w, e(w)) are joined iff their depths differ by 1 and
w ∈ N[u] (the edge needs e(u) ∈ D(u), which holds). In a two-coloured graph, w ~ u gives
e(w) = e(u) ± 1, so the joined pairs are exactly the edges of G. ∎
Checked: 19,248 (graph, root) pairs on at most 6 vertices, `mojo/check_roots.mojo`.

**What this blocks.** An instance cannot be isolated. Whatever a root choice builds, all
later graphs contain it as an induced subgraph, and the sets D only **grow** along the
copy. A gadget that depends on a *missing* length (is d ∉ D(v)?) is the first thing later
steps can destroy. Hardness would have to live in the other end: **long** paths, near the
maximum length, which no later step makes shorter, only longer.

![G5 of 0^ω: almost every node has a longest path near the global one](../figures/shortcut/zones.svg)

**What else blocks it.**

1. *Forgetting.* For anchored histories, the radius-R ball about the root after R letters 1
   does not depend on what came before ([`forgets_seed`](structure.md), Lean). Roots near the
   origin carry no information beyond the recent letters. Whether a deep root (a node far from
   the origin) forgets in the same way is open.
2. *No free choice of shape.* G_(j+1) is the unfolding of G_j, so the only freedom is one
   node per step. 1412 different G6 arise from 5948 root sequences; the shape is almost forced.
3. *Mismatch of sizes.* A history with n bits has |G_k| = 2^(2^(Ω(k))) nodes, with k at
   most n. A reduction from an NP-hard problem of size m needs a gadget of m vertices after
   about log log m steps, built by roots whose choices are only one node each.

**What would count as progress.** A family of histories whose G_k contains, for every
instance K of size m, a region whose Hamiltonian-type question equals K's, with k and
the roots polynomial in m. Nothing in the data points to this, and nothing rules it out.
This is the "history as program" row of the plan, still unattempted beyond this analysis.

## 2. Route 2: longest path on explicit unfoldings

Question: is longest path NP-hard on {U(G, r)} when the graph U is the input? Fact 1 says
every instance G is inside U(G, r), but the longest path lives in all of U, not in the copy.

**Blocks.**

- U(G, r) is layered: edges join depth d to d+1 only, with (v, d) present iff d ∈ D(u) for
  some u ∈ N[v]. If every D(v) is a full interval (parity step 2), U is a union of
  columns that are intervals in the product G° × ℕ. That is a *solid* shape. In grid
  graphs, Hamiltonicity is NP-complete in general (Itai, Papadimitriou, Szwarcfiter 1982)
  but polynomial for **solid** grid graphs, those without holes (Umans and Lenhart 1997).
  Whether the analogue holds for column-convex layered graphs is not known to me, and not
  proved here. If it does, hardness needs holes, which are gaps in D, and gaps are rare:
  none in G2 to G5, first at G6 ([`gap-free.md`](gap-free.md)).
- To realise a hard K inside U one needs D(v) both easy to know and thin, and a thin
  D(v) means G is nearly a tree. A cycle gives some vertices on it at least two
  lengths, and a graph rich enough to hold a hard K gives intervals.

So I found neither a reduction nor an algorithm. **Open**, with the lead that a polynomial
algorithm for gap-free unfoldings is plausible.

## 3. Route 3: when D(v) is easy

What is proved: for every vertex v of G∞ with t = dist ≥ 5, D(v) holds every length t, t+2, … up to at least 2t−6
([`limit.md`](limit.md), section 4, Detour lemma in Lean); and the U-turn lemma gives every
length d+1+2k at (u, d) whenever u lies at index d ≥ 8 on a path of length ≥ d+k+1.

**Observation (checked, 0^ω, root = origin).** Write e(v) for the distance, which is the last
letter of the word, and ℓ(v) for the longest path from the origin. In G5, with ℓ_max = 24
and e ≤ 8:

| ℓ(v) | 0 | 1 | 20 | 21 | 22 | 23 | 24 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| nodes | 1 | 1 | 3 | 9 | 17 | 19 | 9 |

So all but the two nodes nearest the origin have ℓ(v) within 4 of the maximum. D has no
gaps there. In G4 there is no such concentration (ℓ from 0 to 7, ℓ_max = 7), so this is a
fact about G5 only here. G6 was settled later, and it agrees ([`window.md`](window.md)).

**Question W (window), not an expectation.** The evidence here is one graph (G5) of one history (0^ω; G6 was checked later, [`window.md`](window.md)), and G4 of the same history does not show it. It also relies on D having no gaps from the origin, which is open ([`gap-free.md`](gap-free.md), section 7). Does it hold that, from some k on, for every node v of G_k with e(v) ≥ 2 in 0^ω,
ℓ(v) ≥ ℓ_max − c for a constant c, and D(v) is gap-free.

**Consequence of W with gap-freeness, by hand.** The children of x are
C(x) = 1 + ⋃_(u ∈ N[x]) D(u) ([`notation.md`](notation.md)). Then C(x) contains every value of
the right parity between 1 + min e(N[x]) and ℓ_max − c + 1, and none above ℓ_max + 1. So
whether (x, d) is a node of G_(k+1) is decided from the word, e and the single number
ℓ_max(G_k), for all d outside a window of about c/2 values below ℓ_max + 1. The whole
difficulty moves to **one number per level** and a constant window. That number is what the
plan calls the exact recursion: 0, 1, 2, 7, 24, 493. In G6 every node but the origin and one leaf is within 7 of the
maximum ([`path-lengths.md`](path-lengths.md)).

This does not make a shortcut: ℓ_max(G_k) is the longest path of a graph of doubly
exponential size and is not known to be computable fast. It does say where to look.

## 4. Summary

| Route | Result |
| --- | --- |
| roots as input | formalised (section 0); upper bound proved; hardness **not** shown. Blocks: the induced copy (Fact 1), D only grows along it, forgetting, and size mismatch |
| explicit unfoldings | no reduction, no algorithm. Lead: gap-free unfoldings are solid, and solid grid graphs are easy |
| easy vertices | observation in G5 (and G6, [`window.md`](window.md)), Question W, and what follows from it |

Next, in order of value (ℓ_max of G6 is done, 493): a polynomial longest-path algorithm for solid layered graphs (section 2) or
hardness for them; a history gadget that survives growth.

Code: [`../mojo/check_roots.mojo`](../mojo/check_roots.mojo), figure code
[`../mojo/draw_shortcut.mojo`](../mojo/draw_shortcut.mojo).
