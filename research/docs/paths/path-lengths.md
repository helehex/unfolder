# Path lengths in G6 of 0^ω

2026-12-26. D(v) is the set of lengths of paths from the origin r to v. Here the graph is
G6 of 0^ω (1189 nodes, 2115 edges) and r is its next root, so D is exactly what builds G7.

## Results

| Statement | How it is known |
| --- | --- |
| The longest path has length **493** | a saved path, and a certificate that nothing is longer |
| D(v) is exact at **1180** of 1189 nodes; at the other 9 one length is open | same |
| D(v) has **no gaps** at any node, so G6 is gap-free from its origin | same: each open length is the one just above the largest found |
| Every node except r and the leaf at depth 1 has longest path at least **486** (within 7 of 493) | same |
| G7 has **566,182 to 566,198** nodes and 1,288,582 to 1,288,624 edges; depth 494 | from D, without building G7 ([`storage.md`](../storage.md)) |
| 282,669 to 282,678 nodes of G7 are alive | Σ \|D(v)\| |

"Computer" means two different things here. A length that **exists** was walked as a path,
and the path is checked against the unfolding by code that does not search. A length that **does not**
is excluded by exact integer arithmetic (below). Nothing rests on gap-freeness.

The table is [`../lengths/g6-stationary.txt`](../../lengths/g6-stationary.txt). The longest
path is [`../witnesses/g6-stationary-493.txt`](../../witnesses/g6-stationary-493.txt).

```mermaid
flowchart LR
  S["local moves on a path<br/>(mojo/search_g6.mojo)"] -->|"paths: length exists"| T["lower ≤ max D(v) ≤ upper"]
  U["linear program + cuts<br/>(solver, not kept)"] -->|"integer multipliers: nothing longer"| C["unfolding/certificate.mojo"]
  C --> T
  T -->|"store record"| G7["size of G7"]
```

## Lower bounds: move one path around

Keep one path from r and change it: extend it, rotate it (Pósa: join the end to an
earlier node and reverse what followed), or replace a short stretch by a longer detour.
Every prefix of every path met is a witness. Random depth-first search, used before,
stopped near 357.

## Upper bounds: a path is a cycle

Join the end back to r through one extra vertex T. A path becomes a cycle, so with
x[e] ∈ {0,1} for "the path uses e" and y[w] for "it visits w":

| Inequality | Says |
| --- | --- |
| x(δ(w)) = 2 y[w] | a visited node has two path edges |
| x(δ(S)) ≥ 2 y[w], w ∈ S, r and T outside S | no second, separate cycle |
| x(δ(S) − F) + Σ_F (1 − x[e]) ≥ 1, F ⊆ δ(S), \|F\| odd | a cycle crosses every cut an even number of times |

```mermaid
flowchart LR
  subgraph S["a set S of nodes"]
    a((" "))
    b((" "))
  end
  a ---|"f1 (in F)"| c((" "))
  a ---|"f2 (in F)"| d((" "))
  b ---|"f3 (in F)"| e((" "))
  b -.-|"g (not in F)"| h((" "))
```

A cycle cannot use f1, f2, f3 and not g: that would cross the boundary of S three times.
So it misses one of f1, f2, f3 or uses g.

The third row is what made the bounds meet the witnesses. It is the
[blossom inequality](https://en.wikipedia.org/wiki/Blossom_algorithm) of the matching
polytope, found by [Padberg and Rao's](https://doi.org/10.1287/moor.7.1.67) method. With
the first two rows alone, many bounds stayed a step above the longest path, and on the
whole graph the program converged far more slowly.

**Why no rounding error matters.** For any integers π (one per equation) and λ ≥ 0 (one
per inequality C x ≥ d), every path satisfies
K·length ≤ π·b − λ·d + Σ_variables max(0, K c + λC − πA).
The solver only proposes π and λ. [`certificate.mojo`](../../mojo/unfolding/certificate.mojo) rebuilds every inequality from its set
S and F and adds this up in integers. Where one program does not suffice, it splits on a
variable being 0 or 1 and certifies both halves.

Lengths at v have the parity of dist(r, v), which rounds each bound down. A path leaves
the main 2-connected block (584 nodes) only at its very end, so outside it
D(v) = D(c) + the lengths from the cut vertex c.

## Open

| Nodes | Longest found | Bound |
| --- | --- | --- |
| 0.0.0.0.0.2, 0.0.0.2.2.22 | 486 | 488 |
| 0.1.1.3.3.3, 0.1.1.3.3.23 | 487 | 489 |
| five nodes hanging from these | one step short likewise | |

Longer searches did not find these paths. They account for the whole uncertainty in the
size of G7.

One further attempt, limited to an hour on 4 cores, closed none of the four. At each the
linear program converges to exactly 489. That is one step above the longest path found at
0.1.1.3.3.x, and above the next possible length (488) at the other two. An integer solve with
every cut found by then ran 10 minutes without an answer. About 30 minutes of certified case
splits, with `twin` inequalities to break symmetry, still had cases above the goal at depth
40. So a proof probably needs a new family of inequalities (combs are the natural next
one), not more splitting. The merged-state search of [`structure.md`](../rule/structure.md) was not
tried here.

## Reproduce

From `research/`:

```
mojo run tasks.mojo check-all   # check every certificate and saved path, and rebuild the table
mojo run tasks.mojo lengths     # also re-find every length from the saved paths (5 min)
```

All certificates are stored and checking them needs no solver: the global one in
[`upper-global.txt`](../../lengths/upper-global.txt), the per-node ones in
`upper-nodes.txt.gz` (128 trees, each shared by the nodes it proves). They were found with
the [HiGHS](https://highs.dev) linear-programming library. The program that called it was
removed to keep the project free of outside solvers; it is in the git history
(`research/mojo/upper.mojo`, pull request 79).
