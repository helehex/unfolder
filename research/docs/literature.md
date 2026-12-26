# Is the unfolding already known?

Literature check, 2026-12-26 (plan task 6).

## Verdict

- **U itself** (paths and lassos, merged by (end, depth), then iterated): **not found**.
  Each ingredient is known. This is a web search, not proof of novelty.
- **Theorem A** is classical in substance. **Theorem B** has the same generating tree as
  action graphs. **Theorem C** is elementary; we found no statement of it.
- **Gap-free** was not found, as a theorem or as a conjecture. It is false for general
  bipartite graphs, so any proof has to use how unfoldings are built.
- **Explosive growth of an iterated graph operator is not new.** What could be new is
  *which* rule produces it.

```mermaid
flowchart LR
  G["G with stays, G°"] --> T["tree of paths and lassos<br/>KNOWN: self-avoiding walk tree"]
  T --> M["fuse equal (end, depth)<br/>NEAR: merged processes, trellises"]
  M --> I["iterate from one vertex<br/>KNOWN idea: graph dynamics"]
  I --> R["this rule, this sequence<br/>NOT FOUND"]
```

## How far each source was read

- **extract**: the paper or page was opened and the relevant passages were returned by a
  fetch tool. It was not read cover to cover.
- **search**: only a title or search snippet was seen.
- **memory**: standard background, not opened in this search.

## Sources and overlap

| Source | Read | Same as ours | Different |
| --- | --- | --- | --- |
| Weitz's self-avoiding walk tree, as defined in [Vera, Vigoda, Yang](https://arxiv.org/pdf/1306.0431) and [Liu, Sinclair, Srivastava](https://arxiv.org/pdf/1807.06577) | extract | walks from a vertex, each cycle closure kept as a leaf | no stays; leaves are pinned to values; no merging, no iteration |
| Godsil, *Matchings and walks in graphs* (1981), path tree | memory | tree of simple paths | no lassos, merging or iteration |
| [Alvarez, Bergner, Lopez, *Action graphs and Catalan numbers*](https://arxiv.org/pdf/1503.00044) | extract | Theorem B's generating tree, see below | keeps the old graph, never merges |
| [Casu, Pinna](https://iris.unica.it/retrieve/e2f56ed6-7391-3eaf-e053-3a05fe0a5d97/Lata2017.pdf) on merged processes of Khomenko et al. ([2005](https://link.springer.com/chapter/10.1007/11539452_27), abstract only) | extract | unfold, then fuse nodes with the same label and the same depth-like index | their index counts earlier visits to the *same place*, ours counts *all* steps; about Petri nets, not iterated |
| [Dara et al., *Dynamics of the forest graph operator*](https://arxiv.org/pdf/1601.01041), citing Prisner, *Graph Dynamics* (1995, not read) | extract | iterate an operator on graphs, ask about divergence | different operators; its tower of growth is for infinite graphs |
| [West, *Generating trees and forbidden subsequences*](https://fpsac-archive.github.io/FPSAC94/ARTICLES/51West.pdf) | extract | Catalan succession rule, so the language of Theorem B | no graphs being unfolded |
| [Kung et al., bipanpositionable bipanconnectedness](https://ir.lib.nycu.edu.tw/bitstream/11536/7599/1/000263945000014.pdf) | extract | path lengths d, d+2, d+4, … between two vertices | lengths go up to n-1, for every pair; ours stop at the longest path |
| [Liu, Ma, *Cycle lengths and minimum degree of graphs*](https://arxiv.org/html/1508.07912v1) | extract | several x–y paths with lengths in steps of 2 | needs 2-connectivity and minimum degree; gives a run, not the whole range |
| [OEIS A376148](https://oeis.org/A376148) | extract | our sequence | it is this project's own entry, so not independent prior work |

### Theorem A: a known construction

With arrows kept, U adds one new leaf under each vertex. That is the **corona** with a
single vertex, G_{k+1} = G_k ∘ K1, and iterating it from one vertex is the usual recursive
construction of **binomial trees** (memory). Cite it rather than claim it.

```mermaid
flowchart LR
  subgraph B0["G1"]
    a((0))
  end
  subgraph B1["G2"]
    b((0)) --> c((1))
  end
  subgraph B2["G3 = G2 ∘ K1"]
    d((0)) --> e((1))
    d --> f((2))
    e --> g((3))
  end
  B0 --> B1 --> B2
```

### Theorem B: the action graph tree

In the action graph A_k, each path ending at a newest vertex v gets one new edge from its
*start*. A_k is a tree, so these paths start at the ancestors of v (v included). If v has
depth d ≥ 1, its children in the next layer have depths 1, 2, …, d+1. Shifting h = d − 1
gives (h) → (0)(1)…(h+1), exactly the rule in our proof of Theorem B. So the nodes of
**G_k match the vertices labelled k in A_k**, with h = depth − 1, and both number C_k.

```mermaid
flowchart LR
  subgraph ours["heights h in G_k"]
    o0["0"] --> o1["0"]
    o0 --> o2["1"]
  end
  subgraph action["depths d of new vertices in A_k"]
    a0["1"] --> a1["1"]
    a0 --> a2["2"]
  end
  ours <-->|"d = h + 1"| action
```

### Gap-free: false in general

In a hexagon, two adjacent vertices are joined by paths of lengths 1 and 5 only. So
bipartiteness and 2-connectivity are not enough.

```mermaid
flowchart LR
  u((u)) --- v((v))
  u --- a((a)) --- b((b)) --- c((c)) --- d((d)) --- v
```

### Growth: faster iterated operators exist

- **Clique graphs of octahedra** (known, memory). Let O_n be K_{2,…,2} with n parts. Its
  maximal cliques pick one vertex per part, so there are 2^n, and two are disjoint exactly
  when they are complementary choices. Hence K(O_n) = O_{2^(n−1)}: iterating from n = 3
  gives tower growth.
- **Line graphs** of a d-regular graph (d ≥ 3) have degree 2d−2 and nd/2 vertices, so they
  grow like 2^Θ(k²).

So "doubly exponential" alone will not impress. The point of Theorems C and D is that *forgetting arrows* turns a binomial or Catalan rule into such growth.

## Names to adopt

| Ours | Established name |
| --- | --- |
| l, the longest path length from the root to v | **detour distance** D(r, v) (Chartrand et al.; search) |
| longest path (a path realising it) | **detour** |
| tree of paths and lassos | **self-avoiding walk tree** (with cycle-closing leaves) |
| merging (vertex, depth) | **fusion** or merging, as in merged processes |
| arrows kept, rooted | **iterated corona with K1** |
| gap-free | no standard name; "path lengths form a parity interval" says it |

Detour literature usually writes D(u, v) for the longest path, which clashes with our D(v)
for the *set* of lengths.

## Could anything help the open proofs?

- **Admissible paths** (Liu and Ma, above; later work by Gao, Huo, Liu, Ma): the only tool
  found that produces runs of lengths in steps of 2. It needs degrees that our graphs have
  only on parts.
- **Nothing found** that bounds the longest path of the rooted unfolding.

## Searched without a hit

The sequence 1, 2, 5, 12, 59, 1189 as text; iterated self-avoiding walk trees; event
structures with or-causality; causal set growth models; Wolfram multiway systems; longest
paths in double covers and products with paths.

Not covered: books (Prisner; Godsil, *Algebraic Combinatorics*), paywalled Petri net
papers, citation chasing, non-English work. Asking a graph dynamics specialist would be
the next check.

## Further related ideas

Noted early on and not part of the check above.

- Path trees in Godsil's work: https://arxiv.org/pdf/1807.06577 ; a second source on the
  self-avoiding walk tree: https://arxiv.org/pdf/2004.09083
- Tree unravelling as a comonad (Abramsky, Shah): https://arxiv.org/pdf/1806.09031
- Nilpotent adjacency matrices / zeons (Schott, Staples):
  https://link.springer.com/10.1007/s00006-016-0742-2
- By name: event structures and or-causality, lassos in model checking, rho-shaped orbits
  (Floyd, Pollard), Scott's D-infinity, Adamek's initial chain, local (Benjamini-Schramm
  type) convergence of rooted graphs.
