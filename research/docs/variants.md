# The four variants

A lasting reference for the variants of the unfolding rule. Plans and open tasks are in
[`plan.md`](plan.md).

Max explored these exact variants before this note was written (Max, 2026-12-26). The
theorems in the table further down were written and checked on 2026-12-26; this note does
not say whether any were known from the earlier work. What the repository shows of that
work is in [Earlier work](#earlier-work-in-legacy) at the end.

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

## Earlier work in `legacy/`

Read on 2026-12-26. The code is outdated and was not run.

| Trace | Where | Which variant |
| --- | --- | --- |
| "Unfolder-Loop Rule": directed edges, and an edge back from each repeat | described since [2024-02-15](https://github.com/helehex/unfolder/commit/016eef9), code commented out at the end of [`rules.mojo`](../../legacy/mojo/nova/rules.mojo) | arrows kept, rooted, with loops closed (below) |
| a `self_edge` switch | `unfold_fast_breadth_lg` in `rules.mojo`, marked "this does not work" | no stays |
| `multiway` | `rules.mojo` | every choice of root in turn (not the rootless rule) |
| rules stored by parity, both directions followed | [`unfolder.gd`](../../legacy/godot/unfolder/unfolder/unfolder.gd) | arrows forgotten |

No trace of walks starting at every vertex at once, or of the binomial or Catalan counts,
was found.

## The loop-closing variant

This one is not in the table of four. It keeps the arrows, but when a walk repeats a
vertex it also adds an arrow from the repeat node back to the node of the first visit.
The note in `rules.mojo` says it extends every directed loop by one, and that the choice
of origin does not seem to change the node count. Both are right.

**Sizes: |G_k| = F(2k−1) nodes and F(2k) − 1 arrows, for every choice of roots**
(F the Fibonacci numbers): 1, 2, 5, 13, 34, 89, 233, 610, …

**Proof** (by hand, not in Lean). Count a stay as a loop of length 1. Claim: every G_k is a
directed cactus (strongly connected, each arrow on exactly one simple cycle) in which the
cycles through any one vertex have different lengths. From the root r there is then one
path to each v, of length d(v). A walk ends by closing a cycle C at the vertex w of C
nearest r, at depth d(w) + |C|. Different cycles at w give different depths, so no two
closings merge. Hence U(G) is G with every cycle lengthened by one (each stay becomes a
cycle of length 2), plus a new stay at every node. The lengths at a node stay different,
so the claim holds again. With n nodes and c cycles of length at least 2, one step gives
n′ = 2n + c and c′ = n + c, starting from n = 1, c = 0. So n = F(2k−1), c = F(2k−2), and
there are n − 1 + c arrows. ∎

The root never enters the count.

```mermaid
flowchart LR
  subgraph G2["G2: 2 nodes"]
    a((a)) --> b((b))
    b --> a
  end
  subgraph G3["G3: 5 nodes"]
    c((a)) --> d((b))
    d --> e((a+))
    e --> c
    c --> s((s))
    s --> c
    d --> t((t))
    t --> d
  end
  G2 -->|"unfold about a: lengthen each cycle"| G3
```

[`../experiments/loop_rule.mojo`](../experiments/loop_rule.mojo), a fresh reimplementation,
gives these sizes for every history up to G6 (4420 of them).
