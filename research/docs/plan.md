# Living plan: how complexity emerges from a single vertex

Started 2026-12-26. Edit freely: add possibilities, strike dead ones, move items between
the status levels. Nothing here restricts what may be tried.

Status words: **proved** (argument written, by hand unless it says Lean), **checked**
(computer, in the stated scope), **conjectured**, **idea**.

## 0. The picture

*Written 2026-12-26. Parts 0.1 to 0.3 are results. Part 0.4 is interpretation.*

**A stay starts the growth. A memory, a meeting and a way back sustain it: remove any one
of these three, keep everything else, and the growth becomes completely understood.**

| Role | Ingredient | In the rule | Without it | Known |
| --- | --- | --- | --- | --- |
| starts | a **stay** | a walk may stay | from one vertex nothing ever happens; from one edge, still doubly exponential | proved; computer-checked start |
| sustains | a **memory** | a walk stops at its first repeat | G_k is infinite, but its nodes are 0 = d₁ ≤ d₂ ≤ … ≤ d_k, a lattice of polynomial growth | proved; ball bound in Lean |
| sustains | a **meeting** | equal (end, length) are one node | every G_k is a tree with (3^(k−1)+1)/2 nodes | proved, Lean |
| sustains | a **way back** | arrows are forgotten | binomial trees, 2^(k−1) along 0^ω, never more | proved, Lean |
| | all four | the current rule | doubly exponential, in every history | proved, Lean |

![G4 of the current rule, beside the graphs with one ingredient removed](../figures/plan/ingredients.svg)

"Nothing" is one vertex with no edge and the empty history. The stay is what gets off that
point. It is not needed afterwards: without it, every history from a single edge is still
doubly exponential ([`no-stay.md`](no-stay.md)). Choosing a root is **not** an ingredient: walks that start
everywhere also give doubly exponential growth.

This shows memory, meeting and way back are each needed *given the others and the stay*. It does not
show that no other set of ingredients gives the same. [`ingredients.md`](ingredients.md)
gives a wider sufficient condition: any memory that admits all self-avoiding paths, and
arrows forgotten on any positive fraction of the steps, already give doubly exponential
growth.

### 0.1 Two new proofs

**No meeting.** Let G be a tree. The paths from r are the branches, so a walk can end only
by staying at a vertex or by stepping back to its parent. Unmerged, U(G) is G with a new
leaf for each stay (n of them) and each step back (n−1). So |G_(k+1)| = 3|G_k| − 1. ∎

**No memory.** If walks never stop, then with stays v is reached at every length d ≥ dist(v).
So (v, d) is a node exactly when d ≥ dist(v), and its distance from the new origin is d.
By induction the nodes of G_k are the non-decreasing words 0 = d₁ ≤ … ≤ d_k. There are
C(R+k−1, k−1) within R steps of the origin: each generation adds one dimension. With other
roots the words differ, but a ball of radius R in U(G, r) has at most 2R+1 nodes over each
vertex of the ball in G, so it is at most (2R+1)^(k−1). ∎

Counts checked by [`../mojo/draw_picture.mojo`](../mojo/draw_picture.mojo).

### 0.2 The engine

```mermaid
flowchart LR
  M["walks meet:<br/>nodes merge"] --> C["cycles"]
  C -->|"walked either way"| L["many path lengths<br/>to one vertex"]
  L --> D["one vertex, many depths:<br/>lattices"]
  D --> M
```

In every tame case above, the set D(v) of path lengths is read straight from the name of v:
one number (arrows kept, trees) or an interval (rootless with arrows kept, no memory). In the
current rule it is a question about long paths. The loop above is what
[Theorem D](rooted-growth.md) proves: a lattice in G_k gives a lattice with sides about
squared in G_(k+1), from any root.

### 0.3 Doubly exponential in time, exponential in space

Along 01^ω the graphs sit inside one fixed graph G∞ = U(G∞, ℓ), whose shells grow like 2ⁿ
([`limit.md`](limit.md)). Yet |G_k| is doubly exponential in k. Both hold because a ball of
radius R in G∞ has at most 2^(R+1) nodes, so G_k, which lies inside G∞ with its root on ℓ,
reaches a distance of at least log₂|G_k| − 1 from that root, itself doubly exponential in k.

```mermaid
flowchart LR
  F["G∞: fixed by one line,<br/>shells about 2ⁿ"] --- S["G_k lies inside it"]
  S --- R["how far G_k reaches =<br/>1 + a longest path in G_(k−1)"]
```

So the object can be simple to define and perhaps simple to count (a linear recursion is
conjectured), while *which part of it exists at step k* is a longest-path question.

**What the root controls.** Not the growth class: every history is doubly exponential. It
controls the shape: 01^ω settles to a locally finite limit, under 0^ω the origin's degree
grows without bound, the sizes differ (1189 against 365 at G6), and gaps in D(v) appear from
some roots.

### 0.4 Interpretation

- "A spark, and three things that keep it going" is a reading of the table, not a theorem
  beyond it.
- "Forgetting the arrow of time" is a name for letting paths use an edge in either
  direction. Calling that direction *time* is interpretation. The loop-closing rule keeps
  directions, adds arrows back, and is still tame (Fibonacci).
- The information in G_k is tiny: the rule and k. So any complexity here is not information.
  It can only be the work needed to unpack it, which is Bennett's *logical depth*. We have
  not proved that the work is needed.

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
| stop at the first repeat | second visit allowed | 1, 3, 18, or 1, 2, 9, 94 if a stay can only end a walk (checked). At least doubly exponential either way (proved, Lean) |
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
  [detour and U-turn lemmas](limit.md), [forgetting the seed](structure.md) and the
  [gap-free counterexample](gap-free.md). The last one uses
  `native_decide`, so it also trusts the Lean compiler.
- **Checked only:** gap-free for all (graph, root) pairs with graph G1…G5, longest paths
  0, 1, 2, 7, 24, 493 (G6 now certified), the two symmetry conjectures, recovery of (G, r).
- **Assumed:** no proved result rests on gap-freeness. Only the three-number description of
  a node's children needs it, and that now holds root by root: false for some roots, open
  from the origin. It matters for *describing and computing* the rooted world, not for its
  foundations.

## 4. What "complexity" we can claim

**Growth alone is not complexity.** Iterated clique graphs of octahedra grow as a tower and
are completely regular ([`literature.md`](literature.md)).

| Meaning | Status | What it is worth |
| --- | --- | --- |
| doubly exponential size | proved, Lean | rules out succession rules in which a node at level j has at most c^j children (then level k has at most c^(k²) nodes) |
| unbounded treewidth: G_k contains L(80x, 16x), hence a large square grid | proved (Theorem D) | **no hyperedge replacement grammar** generates the G_k, since those give bounded treewidth; by [Seese's theorem](https://en.wikipedia.org/wiki/Courcelle%27s_theorem) the MSO₂ theory of {G_k} is undecidable. A plain grid has both properties, so this is not yet complexity |
| D(v) has gaps, and no three-number rule holds at every root | false conjecture, Lean (`native_decide`) | the first proof of irregularity, but a local one |
| no shortcut: "is this word a node of G_k?" needs more than time polynomial in the word's length | **words only** | this is the claim that would matter (computational irreducibility, logical depth) |
| some history computes | **words only** | nothing yet |

**The honest summary:** we have proved explosive growth and that no context-free graph
grammar, hyperedge replacement or confluent vertex replacement, generates them
([`structure.md`](structure.md), section 5). We have not proved that the graphs are unpredictable.

## 5. Possibilities

Task numbers are kept from the first version of this list.

### In progress

| Task | Done when |
| --- | --- |
| 4. **Fast path-length engine in Mojo.** D(v) on G6 of 0^w settled or its open lengths listed; matches the Python oracle | **done** (2026-12-26, [`path-lengths.md`](path-lengths.md)): longest path 493, no gaps, 9 lengths open, G7 to within 16 nodes |
| 7. **Gap-free from the origin** (0^ω and 01^ω) | **open, reduced** (2026-12-26, [`gap-origin.md`](gap-origin.md)): prove `Missing`, one unfolding step, tested without a counterexample |

### Ready now, in order of what they would unlock

| # | Task | Done when | Unlocks |
| --- | --- | --- | --- |
| A | **Is there a shortcut?** Partly done ([`shortcut.md`](shortcut.md)): computing U(G, r) from G is NP-hard (Theorem 1, proved, checked n ≤ 6); G_k has unbounded treewidth. Part 2 ([`shortcut-histories.md`](shortcut-histories.md)): exact blocks for roots as input and explicit unfoldings, window question W; [`window.md`](window.md): W holds in G6 (core, pendants, flat columns), unproved. Open: both routes, polynomial in the word for one history | NP-hardness of longest path in U(G) as an explicit graph, or a polynomial algorithm using the structure of unfoldings | the first real theorem about complexity, not size |
| B | **A grammar with memory.** Turn the squaring lemma into an exact rewriting of pieces (lattice, teeth, entry path). HR grammars are ruled out, so the rule must see more than one edge | a finite set of pieces and a substitution that occurs in every step and settles ℓ_(k+1) ≥ ℓ_k²/3 | a description of G_k at coarse scale; Max's grammar |
| D | **Write the short note**: one vertex, a spark, three sustaining ingredients, the tame worlds and the wild one | a draft where every claim is proved and cites Lean or a proof | something to show |
| E | **Exact recursion of the 01^ω limit**, a(n) = 2a(n−1) + (−1)ⁿ ([`limit.md`](limit.md), section 8). Shares its method with task 7 | the blind-alley vertices are reached | the first exact count in a rooted history |
| F | **Where does tame end?** Done for whole steps: forgetting on any positive fraction of them is doubly exponential ([`ingredients.md`](ingredients.md), 1.2). Cuts by length are settled ([`cuts.md`](cuts.md): any power b of the size is enough with a large constant, at rate log2(1+min(b,1)), by hand; audited for b <= 0.618). Open: a fraction of the arrows within a step, and other memories that forbid paths | growth class as a function of the cut | a transition, if there is one |

Also open and independent: symmetry conjectures 1 and 2; is (G, r) recoverable from
U(G, r); replay and settling criteria; whether a gap survives in later graphs
([`gap-free.md`](gap-free.md), section 7); the counterexample without `native_decide`.

### Waiting on something

| Task | Waits for | Unlocks |
| --- | --- | --- |
| Exact grammar: how (e, ℓ, M) pass from a word to its children | 4, 7 | G7 counts without building G7; task B is the coarse version that need not wait |
| Statistics over random histories: size, depth, cycle rank against root kind | 4 | how the constants of growth depend on the history |
| Stored results (Max): a format with quick lookup, see below. Not to be built yet | the same choice | diagrams and larger steps without recomputing |

### Done (2026-12-26)

| Task | Result |
| --- | --- |
| 1. Rooted growth | every history is doubly exponential ([`rooted-growth.md`](rooted-growth.md)): in Lean from k = 519, and from k = 9 with a computer-checked start. The sharper ℓ_{k+1} ≥ ℓ_k²/3 is still open |
| 2. Lean core | U, monotonicity, Theorems A to C, no `sorry` ([`../lean/Unfolding/`](../lean/Unfolding/)). A needs the history 0^ω |
| 3. Gap-free | **false**, first in G6; U does not preserve it ([`gap-free.md`](gap-free.md)). The origin version is task 7 |
| 5. The 01^ω limit | growth rate exactly 2, terms to depth 16 ([`limit.md`](limit.md)) |
| Categorical and functional forms | history as a fold of H₀, H₁; unfolding forgets its seed (Lean); [`structure.md`](structure.md) |
| 6. Literature | U not found; A classical, B matches action graphs ([`literature.md`](literature.md)) |
| C. The four ingredients | sharpened and generalised, tame cases in Lean ([`ingredients.md`](ingredients.md)) |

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

- **History as program.** Choose the roots as input. Can a property of G_k then simulate a
  bounded computation? First define what would count.
- **Rootless as a model system.** h(v) is one number per vertex. Its distribution under
  iteration may have a limit law.
- **Parked**, with nothing behind them yet: spacetime dimension and causal sets (shells of
  G∞ grow like 2ⁿ, so it has no finite dimension), complex or probabilistic weights,
  graphon limits.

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

**Which connections carry weight**

| Keep, because a proof uses it or would | Drop or park |
| --- | --- |
| time-expanded (tensor) product: Lemma 0 | comonad (proved not to be one; [`structure.md`](structure.md)) |
| longest path and detour distance: task A | Scott's D∞ |
| fixed point of a contraction, as for substitutions: G∞ | physical space: G∞ has no finite dimension |
| treewidth, Seese, HR grammars: section 4 | causal sets and Wolfram models as more than analogy |
| generating trees: the tame worlds | |
| self-reproducing gadgets, as in cellular automata: Theorem D | |

A search on 2026-12-26 found no earlier treatment of the merged, iterated unfolding, and no
gap-free theorem or conjecture. Not finding them does not show they are new.

## 7. What would be worth showing the world

1. **"A spark and three ingredients."** The table and picture of section 0: one vertex, a
   stay to start, then a memory, a meeting and a way back; tame without any one of those
   three, doubly exponential with them. Task D.
2. An interactive page: choose a root, watch G_k grow, flip the two switches.
3. The Lean library as the companion: every picture backed by a checked statement.
