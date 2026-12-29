# Is the unfolding already known?

Literature check, 2026-12-26 (plan task 6), with a second pass on 2026-12-27 on
[connections to other areas](#connections-to-other-areas).

## Verdict

- **U itself** (paths and lassos, merged by (end, depth), then iterated): **not found**.
  Each ingredient is known. This is a web search, not proof of novelty.
- **Theorem A** is classical in substance. **Theorem B** has the same generating tree as
  action graphs. **Theorem C** is elementary; we found no statement of it.
- **Gap-free** was not found, as a theorem or as a conjecture. It has since been
  disproved for our graphs too ([`findings.md`](findings.md)).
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
| [Denisov, Wachtel, *Random walks in cones*](https://arxiv.org/abs/1110.1254) | extract (Theorem 6) | return exponent of walks in a cone | a general theorem, which [`lattice.md`](rule/lattice.md) applies |
| [Bostan, Raschel, Salvy, *Non-D-finite excursions in the quarter plane*](https://arxiv.org/abs/1205.3300) | extract | an irrational exponent rules out a D-finite series | small steps in the quarter plane; ours is a wedge |
| [OEIS A005043](https://oeis.org/A005043), [A102847](https://oeis.org/A102847) | extract | the edge of the no-reset count triangle; the bases of the reset counts | no graphs |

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

## Connections to other areas

Second pass, 2026-12-27. "Read" means the same as above. Each entry says what the
published statement gives us and where it stops.

```mermaid
flowchart LR
  L["paths and lassos"] --> RT["reachability tree<br/>(Petri nets)"]
  L --> RM["orbits of random<br/>choice functions"]
  L --> PT["path trees<br/>(Godsil)"]
  U["U(G, r): fused"] --> AM["or-causality<br/>(antimatroids)"]
  U --> CS["causal sets"]
  K["sizes |G_k|"] --> AS["x → x², growth constant"]
```

### 1. The reachability tree of a Petri net: the closest match

Make G° a Petri net with one place per vertex, one transition per step, and one token.
A marking is then a vertex, and a firing sequence is a walk.

- **Published** (read: extract of [course notes](https://users.cs.fiu.edu/~hex/CEN6075/PetriNets/Reachability.pdf)
  giving the reachability tree algorithm, step 2.2): "If M is identical to a marking on the
  path from the root to M, then tag M \"old\"", and do not extend it.
- **So** the tree of paths and lassos **is** the reachability tree of this net. The lasso
  rule is the textbook stopping rule.
- **Published** ([Esparza, Römer, Vogler](https://link.springer.com/content/pdf/10.1007/3-540-61042-1_40.pdf),
  Def. 3.5; extract): an event e is a cut-off if **some** local configuration [e'],
  on any branch, has Mark([e]) = Mark([e']) and [e'] ≺ [e]. With a total order, at most one
  non-cut-off event per reachable marking is left
  ([restated here](https://arxiv.org/pdf/2311.11443), extract).
- **So** moving the cut from the walk's own branch to anywhere turns an exponential tree
  into one with 1 + n + 2m nodes on a graph with n vertices and m edges.

![The square with stays, cut on the own branch and cut anywhere](../figures/connections/cutoffs.svg)

**What it gives.** Our growth comes from the cut being local. **Proved:** iterate the
global cut, fusing as before, and nodes and edges go to at most 1 + n + 2m and n + 2m, so
sizes grow at most singly exponentially. It also places the rule in a
studied family of unfoldings and names the alternative.

**Where it stops.** Model checkers want the small prefix, which keeps *which* vertices are
reachable and forgets the set D(v) of path lengths, the thing U is built from. A one-token
net has no concurrency, which is what unfolding theory is mostly about. We found nobody
who iterates either tree.

### 2. Lassos are orbits of random choice functions

Choose f(v) in N[v] for every v, uniformly and independently. Follow r, f(r), f(f(r)), …
up to the first repeat.

**Proved (two lines).** The result is the lasso v₀ … vₙ with probability
∏_(i<n) 1/(deg(vᵢ) + 1). Until the first repeat every vertex asked is new, so its choice
is still unused: the orbit has the law of the walk that stays or steps at random until it
revisits. Every such walk ends, so **these weights sum to 1 over all lassos**.

That is a natural measure on U(G, r): the chance that the walk is at v at time d is
positive exactly on the nodes (v, d).

- **Published** ([Flajolet, Odlyzko, *Random mapping statistics*](https://scispace.com/pdf/random-mapping-statistics-yjuqfvoh87.pdf),
  Theorem 3; extract): for a random point of a random mapping on n points, the expected
  tail and cycle are each ~ √(πn/8), so the rho length is ~ √(πn/2).
- **What it gives.** That is our lasso when G is the complete graph.
- **Where it stops.** G_k is sparse, and the theorem uses the complete graph. We found no
  statement for a general graph.
- **Next door:** [Wilson's cycle popping](https://sites.math.rutgers.edu/~zeilberg/akherim/WilsonSpanningTree.pdf)
  (Theorem 4, extract) follows the same stacks of random choices. It removes each cycle and
  goes on, and the order of removal does not matter. Our walk stops at the first cycle. So
  the loop-erased walk is a second rule worth trying on the same choices.

### 3. Or-causality and antimatroids

In U(G, r) a node is born from **any one** of its earlier neighbours. A prime event
structure cannot say that: an event there depends on one fixed set of earlier events.
Winskel's *general* event structures can
([de Visme, Winskel](https://www.cl.cam.ac.uk/~gw104/csl2017.pdf), extract).

Call a set of non-origin nodes **buildable** if each has an earlier neighbour in the set,
or the origin as one.

**Proved (two lines).** A union of buildable sets is buildable. A nonempty one stays
buildable after removing a deepest node. These two properties are the definition of an
**antimatroid** ([Cardinal, Doignon, Merckx](https://arxiv.org/pdf/1512.06073), extract).

**What it gives.** An answer about asynchrony inside one step: bear the nodes one at a
time in any order that respects "some parent first", and no choice ever blocks another.
Gunawardena ties confluence to AND and OR causality
([report](https://shiftleft.com/mirrors//www.hpl.hp.com/techreports/91/HPL-91-119.pdf),
extract).

**Where it stops.** It says nothing about the order of **macro** steps, where roots do not
commute. Also, each edge is the last step of a real walk, but a chain of edges need not be
one walk.

**Picking open events one at a time** ([`causal.md`](rule/causal.md), "One event at a time").
The names: **configuration** and **enabled** events
([event structures](https://en.wikipedia.org/wiki/Event_structure), Winskel; the article read
as an extract). The process: with an exponential clock on each open event it is a growth
process of the [Eden model](https://en.wikipedia.org/wiki/Eden_growth_model) and
[first-passage percolation](https://arxiv.org/abs/1511.03262) kind (Auffinger, Damron,
Hanson, survey; abstract read). [Damron, Hanson, Lam](https://arxiv.org/abs/1709.09613)
(extract) state that the Eden model is percolation with exponential times. **Analogy, not a
match:** our events also wait on the edge walked, which percolation has no counterpart of.

### 4. Sequences that nearly square

- **Published** ([Aho, Sloane, *Some doubly exponential sequences*](https://www.mathstat.dal.ca/FQ/Scanned/11-4/aho-a.pdf),
  1973; extract of a poor scan, so the bound on g is our reading): if
  x_(n+1) = x_n² + g_n with x_n ≥ 1 and |g_n| < x_n/4, and the errors shrink, then x_n is
  the nearest integer to k^(2^n) for large n.
- **What it gives.** The method: take logarithms and telescope. That is how
  [`growth-constant.md`](growth/growth-constant.md) gets c = lim log₂|G_k| / 2^k, and 2^c is
  their k.
- **Where it stops.** Our error is nowhere near small: 59² = 3481 against |G_6| = 1189.
  So there is c, but no integer formula to expect.

### 5. Path trees and the matching polynomial

Stays never occur in a path, so our tree of paths is Godsil's path tree T_r(G).

- **Published** (Godsil, in [Spielman's notes](https://www.cs.yale.edu/homes/spielman/561/lect25-15.pdf),
  Theorems 25.4.1 and 25.4.2; extract): μ[G − r] / μ[G] = μ[T_r − r] / μ[T_r], and μ[G]
  divides μ[T_r], where μ is the matching polynomial.
- **What it gives.** For a tree μ is the characteristic polynomial. So the matching
  polynomial of G_k divides the characteristic polynomial of its path tree, the tree of
  paths behind G_(k+1). This is an algebraic handle not yet tried.
- **Where it stops.** It is about the tree. Fusing changes the spectrum.

### 6. Walks with finite memory

The repeat rules have a classical ladder. A memory-τ walk forbids
ω(i) = ω(j) for 0 < |i − j| ≤ τ ([Liu](https://arxiv.org/pdf/0911.5163), extract).
τ = 2 gives non-backtracking walks, so the universal cover; unbounded τ gives
self-avoiding walks.

- **Published:** the growth rate μ_τ decreases as τ grows, and tends to that of
  self-avoiding walks on Z^d ([via this paper](https://arxiv.org/html/2306.13936), extract,
  citing Madras and Slade, Lemma 1.2.3).
- **What it gives.** A family between "universal cover" and ours, with a finite automaton
  for each τ.
- **Where it stops.** It is about one lattice, not an iterated graph. A bounded τ does not
  admit every path of an ever larger G_k, so Theorem E does not apply to it.
- **Windows as a shift register** (memory; [de Bruijn graphs](https://en.wikipedia.org/wiki/De_Bruijn_graph)):
  a law from the last m vertices is a feedback shift register, and its longest walk on a
  complete graph a de Bruijn sequence. [Moreno](https://arxiv.org/pdf/0711.1695) (extract) does
  subshifts of finite type over words whose periodic repetition is allowed. Ours counts every
  window: [`memory-ladder.md`](other-rules/memory-ladder.md).
- **Edges instead of vertices** (memory, one line): in a *directed* graph, walks that
  repeat no arc are exactly the paths of the line digraph, so that rule is ours on another
  graph. Undirected it fails: the line graph of a star with three edges has a path through
  all three, but no trail of the star uses all three.

### 7. Causal sets and rewriting: mostly limits

- **Published** ([Rideout, Sorkin](https://arxiv.org/abs/gr-qc/9904062), abstract only):
  classical sequential growth builds a causal set one element at a time, stochastically. Ours
  differs: events and causes are fixed by the rule and only the order varies
  ([`causal.md`](rule/causal.md), "One event at a time").
- **Published** ([Bombelli, Henson, Sorkin](https://arxiv.org/pdf/gr-qc/0605006), extract):
  "no finite valency graph can be associated to a sprinkling of Minkowski space
  consistently with Lorentz invariance."
  So the locally finite limit G∞ cannot be read as a Lorentz-invariant discretisation in
  that sense.
- **Published** (Kleitman and Rothschild, as in
  [this review](https://arxiv.org/html/2405.14059v3), extract): almost all large finite
  orders have three layers. A rule that generates deep orders is therefore very special,
  which is not by itself evidence of geometry. Shells of G∞ roughly double, so its balls
  do not grow like any fixed power of the radius.
- **Published critique** ([Aaronson's review of *A New Kind of
  Science*](https://arxiv.org/pdf/quant-ph/0206089), extract): argues that causal
  invariance, relativity, Bell violation and a definite evolving graph cannot all hold.
  It concerns local rewriting. U is not local (a birth depends on a whole path), so it
  neither applies nor gets us out.

### Looked at, weak for now

| Topic | Why |
| --- | --- |
| Growing and "true" self-avoiding walks ([Slade's survey](https://personal.math.ubc.ca/~slade/spa_proceedings.pdf), extract) | other measures on walks; no iteration. Our walk is the lazy walk stopped at its first repeat |
| Time-expanded networks (memory) | U is the part of G° × N reachable along paths; flow theory does not use that restriction |
| Pósa rotations (memory, not searched) | needs expansion of end sets; our graphs keep many low-degree nodes |
| Kenyon's cycle-rooted spanning forests (search) | counts all choice functions at once by a determinant; a possible route from section 2 to algebra |

## Proofs, provenance and compiled families

Added 2026-12-29 for [causal pasts as proofs](rule/proofs.md). Read as fetched extracts, not
in full.

| Work | What it says | Where it bears |
| --- | --- | --- |
| [Green, Karvounarakis, Tannen](https://dl.acm.org/doi/10.1145/1265530.1265535), provenance semirings (cited from memory, not fetched) | a query's answer annotated with how it was derived, in a semiring | a causal past is a minimal witness; all of them are the why-provenance |
| [Deutch, Milo, Roy, Tannen](https://www.math.tau.ac.il/~milo/projects/bpq/papers/icdt14b.pdf), circuits for Datalog provenance | over absorptive semirings, a circuit of size polynomial in the data holds all minimal proofs | the walk's and/or graph. Here the data is the graphs, which are not small |
| [Circuits and formulas for Datalog over semirings](https://arxiv.org/html/2504.08914) | formulas (no sharing) can be super-polynomially larger than circuits under unbounded recursion | why shared parts must be stored once |
| [Calautti and others](https://arxiv.org/abs/2303.12773), why-provenance for Datalog | membership is NP-complete for some queries, even with linear recursion | listing pasts is not cheap in general |
| [Peñaloza and Sertkaya](https://iccl.inf.tu-dresden.de/w/images/4/4f/PeSe09.pdf), minimal axiom sets for Horn formulas | counting them is #P-complete | the same |
| Minato's ZDDs, Knuth TAOCP 4A 7.1.4 ([overview](https://en.wikipedia.org/wiki/Zero-suppressed_decision_diagram)) | families of sets with shared structure, counted without listing | [`zdd.mojo`](../mojo/unfolding/zdd.mojo) |

## Names to adopt

| Ours | Established name |
| --- | --- |
| l, the longest path length from the root to v | **detour distance** D(r, v) (Chartrand et al.; search) |
| longest path (a path realising it) | **detour** |
| tree of paths and lassos | **self-avoiding walk tree** (with cycle-closing leaves) |
| merging (vertex, depth) | **fusion** or merging, as in merged processes |
| arrows kept, rooted | **iterated corona with K1** |
| gap-free | no standard name; "path lengths form a parity interval" says it |
| tree of paths and lassos, as a construction | **reachability tree** |
| the lasso cut against the branch | ancestor **cut-off** |
| birth from any parent | **or-causality** (disjunctive causality) |

Detour literature usually writes D(u, v) for the longest path, which clashes with our D(v)
for the *set* of lengths.

## Could anything help the open proofs?

- **Admissible paths** (Liu and Ma, above; later work by Gao, Huo, Liu, Ma): the only tool
  found that produces runs of lengths in steps of 2. It needs degrees that our graphs have
  only on parts.
- **Nothing found** that bounds the longest path of the rooted unfolding. The growth
  theorem was since proved directly ([`rooted-growth.md`](growth/rooted-growth.md)).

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
- Parameterized pattern matching (Baker), the sameness used in [once per pattern](other-rules/repeat-rules.md)
  (section 8). Only a search result was seen: https://doi.org/10.1007/978-1-4939-2864-4_282
