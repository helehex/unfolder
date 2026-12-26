# Living plan: how complexity emerges from a single vertex

Started 2026-12-26. Edit freely: add possibilities, strike dead ones, move items between
the status levels. Nothing here restricts what may be tried.

Status words: **proved** (argument written, by hand unless it says Lean), **checked**
(computer, in the stated scope), **conjectured**, **idea**.

## 0. The picture in five sentences

1. With no edges at all, the only move is to stay, so the stay is the seed of everything.
2. Unfold one vertex again and again, keep the arrows of time, and you get binomial trees
   or Catalan numbers: growth that is completely understood.
3. Forget the arrows between generations and the same rule gives 1, 2, 5, 12, 59, 1189.
4. In the rootless version this jump is a theorem: exponential becomes doubly exponential.
5. The rooted rule is doubly exponential too, in every history (proved, Lean).

## 1. Four worlds

Reference notes, kept apart from this plan: [`variants.md`](variants.md). Max explored
these variants before 2026-12-26.

Two choices in the rule give four histories. **Arrows kept**: the next walk may only go
deeper. **Rootless**: walks may start at every vertex, so D(v) is the set of lengths of all
paths ending at v.

![The four variants from G1 to G4](../figures/plan/four-worlds.svg)

| | arrows kept | arrows forgotten |
| --- | --- | --- |
| **rooted** | 1, 2, 4, 8, 16, … = 2^(k−1) (proved) | 1, 2, 5, 12, 59, 1189 (checked); doubly exponential (proved) |
| **rootless** | 1, 2, 5, 14, 42, … = Catalan (proved) | 1, 2, 6, 36 (checked); doubly exponential (proved) |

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
Proof. Suppose every directed path from the root to v has the same length δ(v). Then
D(v) = {δ(v)}, so U(G) is a copy of G with one new leaf (the stay) under each vertex. This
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

![The snake that proves Theorem C](../figures/plan/snake.svg)

**Corollary.** G₃ has a path of length 4, so by induction L_k ≥ 2^(2^(k−3)+1) for k ≥ 3,
and |G_k| > L_k. In the other direction |G_{k+1}| ≤ |G_k| (|G_k| + 1). So log log |G_k|
grows linearly in k: doubly exponential growth.

**What it means.** With arrows kept, D(v) is found by a linear-time sweep and the words
follow a fixed succession rule. With arrows forgotten, paths may go back in depth, D(v)
becomes a longest-path problem, and no such rule is known.

Sizes reproduced by [`../experiments/variants.mojo`](../experiments/variants.mojo).

## 2. Choices in the framework

| Choice now | Alternative | What the alternative gives |
| --- | --- | --- |
| steps may stay put | neighbours only | nothing ever happens from a point (proved). From one edge: 2, 3, 5, 8, 18, 91 (checked) |
| forget arrows between generations | keep them | binomial trees (Theorem A) |
| one root per step | every vertex starts | no choice of history, so one canonical sequence; no gaps, ever (proved) |
| next root is the origin | any node | 1, 1, 4, 39, 1412 distinct G2…G6 (checked) |
| stop at the first repeat | second visit allowed | 1, 2, 9, 94: faster still (checked to G4) |
| merge equal (vertex, depth) | no merging | a tree; iterating never creates a cycle |
| | merge by (vertex, depth parity) | idea: finite quotient, tame |
| | merge walks with equal futures (bisimulation) | idea: states (visited set, end) |
| graphs | hypergraphs, simplicial complexes, matrices | idea: unfold over a semiring |

**Simplest statement found so far.** Let S_d be the vertices reached by a path of length d.
Then U(G, r) is the part of the time-expanded graph G° × ℕ whose edges leave S_d at time d.
Everything interesting is in the sets S_d.

**For Max to decide** (none blocks work): is the rooted rule still the main object, with the
other three as controls? This plan assumes yes.

## 3. What rests on what

```mermaid
flowchart TD
  Def["rule: paths and lassos, merged by (end, depth)"]
  Def --> P1["parity, copy, doubling<br/>proved"]
  Def --> P2["birth node, projection<br/>proved"]
  Def --> P3["limit of 01^w<br/>proved"]
  Def --> P4["lifts of symmetries<br/>proved, Lean"]
  Def --> P5["doubly exponential growth<br/>proved, Lean"]
  Def --> K["gap-free at every root<br/>false in G6, Lean (native_decide)"]
  Def --> C["children of x = 1 + lengths at its neighbours<br/>proved (letter rule, set form)"]
  Def --> O["gap-free from the origin<br/>open"]
  C --> LR["children from (e, l, M)<br/>only where lengths have no gaps"]
  O -.->|"if true"| LR
  LR --> Gr["grammar: recursion for l<br/>idea"]
  LR --> C7["G7 from longest paths alone<br/>idea"]
  P2 --> S["symmetry generators<br/>conjectured 1 and 2"]
  P4 --> S
```

- **Proved:** everything in `findings.md` marked so, and Theorems A to D. Formalised in Lean:
  monotonicity, Theorems A to C with the growth corollary, Theorem D, the symmetry lifts, the
  [U-turn lemma](limit.md) and the [gap-free counterexample](gap-free.md). The last one uses
  `native_decide`, so it also trusts the Lean compiler.
- **Checked only:** gap-free for all (graph, root) pairs with graph G1…G5, longest paths
  0, 1, 2, 7, 24, ≥352, the two symmetry conjectures, recovery of (G, r).
- **Assumed:** no proved result rests on gap-freeness. Only the three-number description of
  a node's children needs it, and that now holds root by root: false for some roots, open
  from the origin. It matters for *describing and computing* the rooted world, not for its
  foundations.

## 4. What could "complexity emerges" mean?

Candidates, from most to least within reach.

1. **Growth.** log log |G_k| = Θ(k). **Proved**, rootless and rooted ([Theorem D](rooted-growth.md)).
2. **No simple succession rule.** In a generating tree where a node at level j has at most
   c^j children, level k has at most c^(k²) nodes. Doubly exponential growth rules all such
   trees out: a precise sense in which that history is beyond the binomial and Catalan world.
3. **Language.** Depth words: binary-step words (regular), Dyck-like words (context-free),
   then the current rule's words (no grammar known). Make the third step a theorem.
4. **Computation.** How hard is "is this word a node?" as a function of the word's length?
   Longest path is NP-hard in general, but these graphs are special. Idea: hardness, or a
   surprising polynomial algorithm. Either is worth having.
5. **Universality.** Can some history simulate computation? Far off; keep in mind.
6. **Geometry.** Treewidth, expansion, cycle rank (0, 0, 0, 2, 21, 927), and the growth of
   balls in the 01^w limit (1, 2, 3, 5, 9, 15, 27, 55, 108, 210, 421; ratio near 2).

## 5. Possibilities

Task numbers are kept from the first version of this list.

### In progress

| Task | Done when |
| --- | --- |
| 4. **Fast path-length engine in Mojo.** D(v) by bitmask search with orbit pruning; witness search | exact D(v) wherever enumeration is feasible, G6 of 0^w settled or its open lengths listed; matches the Python oracle |
| 7. **Gap-free from the origin** (0^ω and 01^ω) | a proof, a counterexample or the exact missing statement |

### Ready now, each independent

| Task | Unlocks |
| --- | --- |
| Exact recursion of the 01^ω limit, a(n) = 2a(n−1) + (−1)ⁿ: reach the blind-alley vertices ([`limit.md`](limit.md), section 8). Shares its method with task 7 | the first exact count in a rooted history |
| Write the short note "forget the arrow of time and order becomes complexity" (section 7) | something to show |
| Between the worlds: keep a fraction of arrows, or arrows for j generations. Where does tame end? | a phase transition, if there is one |
| Symmetry conjectures 1 and 2 | structure of Aut U; quotients that speed up 4 |
| Is (G, r) recoverable from U(G, r)? | histories form a tree, never merge |
| Replay and settling criteria | classification of histories |
| Does a gap survive in later graphs? Which edges lie on a square? ([`gap-free.md`](gap-free.md), section 7) | where gaps can occur |
| Prove the counterexample in Lean without `native_decide` ([`gap-free.md`](gap-free.md), section 6) | a proof that trusts only the kernel |

### Waiting on something

| Task | Waits for | Unlocks |
| --- | --- | --- |
| Grammar: how (e, ℓ, M) pass from a word to its children | 4, 7 | a description of G_k without building it; G7 counts |
| Statistics over random histories: size, depth, cycle rank against root kind | 4 | which histories are tame; does any rooted one stay exponential |
| Categorical form: U as image of an unravelling; initial algebra G∞ | Max's choice of notation ([`notation.md`](notation.md), section 6) | the cleanest notation |
| Stored results (Max): a format with quick lookup, see below. Not to be built yet | the same choice | diagrams and larger steps without recomputing |

### Done (2026-12-26)

| Task | Result |
| --- | --- |
| 1. Rooted growth | every history is doubly exponential ([`rooted-growth.md`](rooted-growth.md)): in Lean from k = 519, and from k = 9 with a computer-checked start. The sharper ℓ_{k+1} ≥ ℓ_k²/3 is still open |
| 2. Lean core | U, monotonicity, Theorems A to C, no `sorry` ([`../lean/Unfolding/`](../lean/Unfolding/)). A needs the history 0^ω |
| 3. Gap-free | **false**, first in G6; U does not preserve it ([`gap-free.md`](gap-free.md)). The origin version is task 7 |
| 5. The 01^ω limit | growth rate exactly 2, terms to depth 16 ([`limit.md`](limit.md)) |
| 6. Literature | U not found; A classical, B matches action graphs ([`literature.md`](literature.md)) |

**Stored results** (idea, from Max):

- Look up by rule and origin history.
- What to store and what to recompute trades memory against compute. Bound both, so that
  nothing explodes.
- G and the set D(v) of path lengths at each vertex determine U(G, r): its edges are
  (u,d) – (w,d+1) with d in D(u) and w in N[u]. So the sets D, one step after another from
  the single vertex, may be all that needs storing. They are far smaller than the edges.
- Where D(v) has no gaps, two numbers replace it: the shortest and longest path length. The
  shortest is the distance, which is cheap to recompute. This fails at some roots and is open
  from the origin, so a format has to allow full sets.
- Mark each stored value as exact or only a lower bound.

### Wilder

- **Physics.** Each G_k is a causal structure with or-causality. Estimate dimension from ball
  growth; compare with causal sets and with multiway systems. Doubling per radius suggests
  tree-like (hyperbolic) space, not a manifold.
- **Other arithmetic.** P + L = δ_r + z (I + A) P over complex weights (interference?) or
  probabilities (random unfolding).
- **Continuum.** A limit object for G_k as a graphon or metric space after rescaling.
- **Rootless as a model system.** h(v) is one number per vertex. Its distribution under
  iteration may have a limit law.

## 6. Connections

Sources, exact overlaps and reading depth: [`literature.md`](literature.md).

```mermaid
flowchart LR
  T["self-avoiding walk tree<br/>(known)"] --> M["fuse equal (end, depth)<br/>(cf. merged processes)"]
  M --> I["iterate<br/>(graph dynamics)"]
  I --> R["this rule and sequence<br/>(not found elsewhere)"]
```

| Ours | Known as |
| --- | --- |
| tree of paths and lassos | [self-avoiding walk tree](https://arxiv.org/pdf/1306.0431) (Weitz, with cycle-closing leaves); Godsil's path tree (paths only) |
| merging (vertex, depth) | close to [merged processes](https://link.springer.com/chapter/10.1007/11539452_27) of Petri net unfoldings |
| rooted, arrows kept (Theorem A) | iterated corona with K1: binomial trees |
| rootless, arrows kept (Theorem B) | same generating tree as [action graphs](https://arxiv.org/pdf/1503.00044): G_k matches the label-k vertices |
| iterating a graph operator | [graph dynamics](https://arxiv.org/pdf/1601.01041) (Prisner); faster-growing operators exist |
| longest path length l | detour distance |
| gap-free | a rooted cousin of [bipanconnectivity](https://ir.lib.nycu.edu.tw/bitstream/11536/7599/1/000263945000014.pdf); false for general bipartite graphs |
| succession rules | [generating trees](https://fpsac-archive.github.io/FPSAC94/ARTICLES/51West.pdf) (West) |
| the sequence | [OEIS A376148](https://oeis.org/A376148), this project's own entry |

A search on 2026-12-26 found no earlier treatment of the merged, iterated unfolding, and no
gap-free theorem or conjecture. Not finding them does not show they are new.

## 7. What would be worth showing the world

1. **"Forget the arrow of time and order becomes complexity."** One picture (the four
   worlds) and short proofs anyone can follow, including doubly exponential growth of the
   current rule (Theorem D). Tasks 1 and 2 have landed, so a short note can be written.
2. An interactive page: choose a root, watch G_k grow, flip the two switches.
3. The Lean library as the companion: every picture backed by a checked statement.
