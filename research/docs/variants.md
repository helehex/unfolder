# The four variants

A lasting reference for the variants of the unfolding rule. Plans and open tasks are in
[`plan.md`](plan.md).

Max explored these exact variants before this note was written (Max, 2026-12-26). One
trace in the repository: since
[2024-07-16](https://github.com/helehex/unfolder/commit/0dd428c) the root
[`README.md`](../../README.md) has said that self-edges and undirected edges are the
*default*. The theorems below were written and checked on 2026-12-26; this note does not
say whether any were known from the earlier work.

## Definitions

A walk steps to a neighbour or stays. It may continue while it has not repeated a vertex;
D(v) is the set of lengths of such paths ending at v. U(G) has a node (w, d+1) and an edge
(u,d) → (w,d+1) for every d in D(u) and every w equal or adjacent to u. The history is
G₁ = one vertex, G_{k+1} = U(G_k). Two switches:

| Switch | On | Off |
| --- | --- | --- |
| starting vertices | **rooted**: walks start at the origin, the next root each time | **rootless**: walks start at every vertex |
| arrows | **kept**: the next walk follows edges only to greater depth | **forgotten**: it goes both ways |

The current rule is rooted with arrows forgotten, on the history 0^ω.

## Sequences

| Variant | Nodes of G₁, G₂, … | Edges |
| --- | --- | --- |
| rooted, kept | 1, 2, 4, 8, 16, 32, … = 2^(k−1) | 2^(k−1) − 1 |
| rootless, kept | 1, 2, 5, 14, 42, 132, 429, 1430, 4862 (Catalan) | 0, 1, 4, 14, 48, 165, 572, 2002, 7072 |
| rooted, forgotten | 1, 2, 5, 12, 59, 1189 ([A376148](https://oeis.org/A376148)) | 0, 1, 4, 13, 79, 2115 |
| rootless, forgotten | 1, 2, 6, 36 | 0, 1, 8, 100 |

Two further switches, both with a root and arrows forgotten:

| Change | Nodes | Note |
| --- | --- | --- |
| no stays, from one vertex | 1, 1, 1, … | nothing can happen |
| no stays, from one edge | 2, 3, 5, 8, 18, 91 | |
| stop at the second repeat of a vertex | 1, 2, 9, 94 | |

All sizes are reproduced by [`../experiments/variants.mojo`](../experiments/variants.mojo).

## Picture

![The four variants from G1 to G4](../figures/plan/four-worlds.svg)

Each variant sits inside the next, step by step:

```mermaid
flowchart LR
  A["rooted, kept<br/>2^(k-1)"] --> B["rootless, kept<br/>Catalan"]
  A --> C["rooted, forgotten<br/>current rule"]
  B --> D["rootless, forgotten<br/>doubly exponential"]
  C --> D
```

## Theorems

All are proved in Lean, without `sorry`, in [`../lean/Unfolding/`](../lean/Unfolding/).
Lean counts from 0, so `history n` there is G_{n+1}.

| Result | Statement | Lean | Known as |
| --- | --- | --- | --- |
| Monotonicity | more arrows or more starts give a larger U(G), so the diagram above holds | `Hom.unfold` | |
| A | rooted, kept: G_k is a binomial tree, so it has 2^(k−1) nodes. Needs the next root to be the origin each time | `theorem_A`, `theorem_A_size` | classical: iterated corona with K1 |
| B | rootless, kept: \|G_k\| is the k-th Catalan number | `theorem_B`, `theorem_B_size` | same generating tree as [action graphs](https://arxiv.org/pdf/1503.00044) |
| C | rootless, forgotten: a path of length L gives one of length at least (L+1)(⌊L/2⌋+1) | `theorem_C` | elementary; no statement of it found |
| Growth | rootless, forgotten, k ≥ 3: 2^(2^(k−3)+1) < \|G_k\| < 2^(2^(k−1)) | `theorem_C_growth` | |
| Lower bound | current rule: 2^(k−1) ≤ \|G_k\| | `rootedForgot_lower` | |

Depth words (the depth of a node and of each of its ancestors) for the two tame variants:

| Variant | Rule for 0 = d₁, d₂, …, d_k |
| --- | --- |
| rooted, kept | d_{i+1} is d_i or d_i + 1 |
| rootless, kept | 0 ≤ d_{i+1} ≤ d_i + 1 |

**Open:** the current rule is conjectured to be doubly exponential too.

How far each source was read, and what was not searched: [`literature.md`](literature.md).
