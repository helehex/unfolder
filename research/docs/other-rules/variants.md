# The four variants

A lasting reference for the variants of the unfolding rule. Plans and open tasks are in
[`plan.md`](../plan.md).

Max explored these exact variants before this note was written, and does not think they
were ever added to the repository (Max, 2026-12-26). The theorems in the table further
down were written and checked on 2026-12-26; this note does not say whether any were known
from the earlier work. Related things the repository does hold are listed in
[Earlier work](#earlier-work-in-legacy).

## Definitions

A walk steps to a neighbour or stays. It may continue while it has not repeated a vertex;
D(v) is the set of lengths of such paths ending at v. U(G) has a node (w, d+1) and an edge
(u,d) → (w,d+1) for every d in D(u) and every w equal or adjacent to u. The history is
G₁ = one vertex, G_{k+1} = U(G_k). Two switches:

| Switch | On | Off |
| --- | --- | --- |
| starting vertices | **rooted**: walks start at the origin, the next root each time | **rootless**: walks start at every vertex |
| arrows | **kept**: the next walk follows edges only to greater depth | **forgotten**: it goes both ways |

The current rule is rooted with arrows forgotten, on any history. The sizes below are along
the always-origin history 0^ω.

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
| no stays, from one edge | 2, 3, 5, 8, 18, 91 | doubly exponential in every history ([`no-stay.md`](no-stay.md)) |
| second visit to a vertex allowed (a walk stops at the third) | 1, 3, 18 | a stay counts as a visit |
| the same, but a stay can only end a walk | 1, 2, 9, 94 | |

All sizes are reproduced by [`../experiments/variants.mojo`](../../experiments/variants.mojo).

## Picture

![The four variants from G1 to G4](../../figures/plan/four-worlds.svg)

Each variant sits inside the next, step by step:

```mermaid
flowchart LR
  A["rooted, kept<br/>2^(k-1)"] --> B["rootless, kept<br/>Catalan"]
  A --> C["rooted, forgotten<br/>current rule"]
  B --> D["rootless, forgotten<br/>doubly exponential"]
  C --> D
```

## Theorems

All are proved in Lean, without `sorry`, in [`../lean/Unfolding/`](../../lean/Unfolding).
Lean counts from 0, so `history n` there is G_{n+1}.

| Result | Statement | Lean | Known as |
| --- | --- | --- | --- |
| Monotonicity | more arrows or more starts give a larger U(G), so the diagram above holds | `Hom.unfold` | |
| A | rooted, kept: G_k is a binomial tree, so it has 2^(k−1) nodes. Needs the next root to be the origin each time | `theorem_A`, `theorem_A_size` | classical: iterated corona with K1 |
| B | rootless, kept: \|G_k\| is the k-th Catalan number | `theorem_B`, `theorem_B_size` | same generating tree as [action graphs](https://arxiv.org/pdf/1503.00044) |
| C | rootless, forgotten: a path of length L gives one of length at least (L+1)(⌊L/2⌋+1) | `theorem_C` | elementary; no statement of it found |
| Growth | rootless, forgotten, k ≥ 3: 2^(2^(k−3)+1) < \|G_k\| < 2^(2^(k−1)) | `theorem_C_growth` | |
| D | current rule, any roots, k ≥ 519: G_k contains L(80x, 16x), x = 2^(2^(k−519)), so it is doubly exponential ([`rooted-growth.md`](../growth/rooted-growth.md), which also gives k ≥ 9 by computer) | `theorem_D`, `theorem_D_size` | |
| Lower bound | current rule: 2^(k−1) ≤ \|G_k\| | `rootedForgot_lower` | |

Depth words (the depth of a node and of each of its ancestors) for the two tame variants:

| Variant | Rule for 0 = d₁, d₂, …, d_k |
| --- | --- |
| rooted, kept | d_{i+1} is d_i or d_i + 1 |
| rootless, kept | 0 ≤ d_{i+1} ≤ d_i + 1 |

**Open:** the sharper guess ℓ_(k+1) ≥ ℓ_k²/3 about longest paths.

How far each source was read, and what was not searched: [`literature.md`](../literature.md).

## Proofs

```mermaid
flowchart LR
  A["rooted, arrows kept<br/>2^(k-1)"] -->|"more starting points"| B["rootless, arrows kept<br/>Catalan"]
  A -->|"forget arrows"| C["rooted, arrows forgotten<br/>current rule, doubly exponential"]
  B -->|"forget arrows"| D["rootless, arrows forgotten<br/>doubly exponential"]
  C -->|"more starting points"| D
```

Every arrow is an inclusion, step by step. **Monotonicity (proved):** if every arrow of G is
an arrow of H and every starting vertex of G is one of H, then U(G) is inside U(H), because
every path of G is a path of H. So along 0^ω the current rule satisfies 2^(k−1) ≤ |G_k|. The bound
holds in every history for a second reason: from any root, (v, dist) and (v, dist+1) are both
nodes, so each step at least doubles the size.

**Theorem A (rooted, arrows kept; proved).** If the next root is the origin each time, every
G_k is a binomial tree.
Proof. Suppose every directed path from the root to v has the same length e(v). Then
D(v) = {e(v)}, so U(G) is a copy of G with one new leaf (the stay) under each vertex. This
graph again has the property. Start from one vertex. ∎
Depth words are 0 = d₁, d₂, …, d_k with d_{i+1} ∈ {d_i, d_i + 1}.

**Theorem B (rootless, arrows kept; proved).** |G_k| is the k-th Catalan number.
Proof. Let h(v) be the length of the longest directed path ending at v. Suffixes of paths
are paths, so D(v) = {0, …, h(v)}. Over v, U(G) has the nodes (v,0), …, (v, h(v)+1), and
h(v,d) = d. So a node of height h has children of heights 0, 1, …, h+1. This is the
[generating tree of the Catalan numbers](https://fpsac-archive.github.io/FPSAC94/ARTICLES/51West.pdf). ∎
Depth words are 0 = d₁ and 0 ≤ d_{i+1} ≤ d_i + 1. Edge counts 0, 1, 4, 14, 48, 165
match OEIS A002057 as far as computed (checked to G9, not proved).

**Theorem C (rootless, arrows forgotten; proved).** Let G have a path of length L. Then U(G)
has a path of length at least (L+1)(⌊L/2⌋+1) ≥ L²/2.
Proof. Write the path v₀ … v_L. Vertex v_i ends paths of every length up to max(i, L−i),
which is at least ⌊L/2⌋. So U(G) contains all the edges in the strip below, and the strip
holds a snake. ∎

![The snake that proves Theorem C](../../figures/plan/snake.svg)

**Corollary.** G₃ has a path of length 4, so by induction L_k ≥ 2^(2^(k−3)+1) for k ≥ 3,
and |G_k| > L_k. In the other direction |G_{k+1}| ≤ |G_k| (|G_k| + 1). So log log |G_k|
grows linearly in k: doubly exponential growth.

**What it means.** With arrows kept, D(v) is found by a linear-time sweep and the words
follow a fixed succession rule. With arrows forgotten, paths may go back in depth, D(v)
becomes a longest-path problem, and no such rule is known.

## Earlier work in `legacy/`

Read on 2026-12-26. The code is outdated and was not run.

| Trace | Where | Which variant |
| --- | --- | --- |
| "Unfolder-Loop Rule": directed edges, and an edge back from each repeat | described since [2024-02-15](https://github.com/helehex/unfolder/commit/016eef9), code commented out at the end of [`rules.mojo`](../../../legacy/mojo/nova/rules.mojo) | arrows kept, rooted, with loops closed (below) |
| a `self_edge` switch | `unfold_fast_breadth_lg` in `rules.mojo`, marked "this does not work" | no stays |
| `multiway` | `rules.mojo` | every choice of root in turn (not the rootless rule) |
| rules stored by parity, both directions followed | [`unfolder.gd`](../../../legacy/godot/unfolder/unfolder/unfolder.gd) | arrows forgotten |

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

[`../experiments/loop_rule.mojo`](../../experiments/loop_rule.mojo), a fresh reimplementation,
gives these sizes for every history up to G6 (4420 of them).

### Is it still asynchronous?

**Yes, as long as arrows are followed forwards** (proof by hand). The
[asynchronous property](../../../README.md) says that step k+2 can start once step k+1 has
built the next root r, say at depth d₀, and can then run one substep behind it.

Substep t of a step extends the walks to length t. So it builds the arrows (w,t−1) → (u,t),
and for a lasso the return arrow from (u,t) back down.

1. Every arrow (v,d) → (u,e) has e ≤ d+1: a walk arrow goes one deeper, and a return arrow
   goes shallower.
2. So a walk of s steps from r is at depth at most d₀+s.
3. All arrows leaving a node of depth d are built by substep d+1.
4. So at its substep s+1, step k+2 only follows arrows built by substep d₀+s+1 of step
   k+1, which has happened by then. ∎

This holds for any input graph and any choice of root. It also holds if the return arrow
goes to the **copy node** (the node whose depth is the distance from the root) instead of
the first visit: the copy node is the shallowest node over its vertex, so it is built no
later. In a history the two are the same node, because there is only one path to each
vertex.

**It fails if arrows are walked both ways.** A shallow node then gains a neighbour only
when the deeper repeat is reached. This already happens in G3, at its origin:

![G3 with the substep that builds each arrow](../../figures/loop-substeps.svg)

Arrows are curved where two join the same pair of nodes.

**What the rule does give up**, compared with the current one:

| Current rule | Loop-closing rule |
| --- | --- |
| every edge joins neighbouring depths | a return arrow can jump up many levels |
| two-colourable by the parity of depth | not so: G3 has a directed 3-cycle |
| arrows by depth have no cycles, so they can be read as time | every arrow lies on a cycle |

[`../experiments/loop_async.mojo`](../../experiments/loop_async.mojo) checks, for every root of
the next step, that no arrow is needed before it is built. Scope: every history's G2 to G6
(4563 unfoldings) and U of 20,000 random directed graphs with up to 6 vertices, returning
to the first visit and to the copy node. There are no late arrows when followed forwards,
and many when walked both ways.
