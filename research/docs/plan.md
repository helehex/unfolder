# Living plan: how complexity emerges from a single vertex

Started 2026-12-26, widened 2026-12-27. Edit freely: add possibilities, strike dead ones.
Nothing here restricts what may be tried.

Status words: **proved** (argument written, by hand unless it says Lean), **checked**
(computer, in the stated scope), **conjectured**, **idea**. Everything proved or checked is
listed by strength in [`findings.md`](findings.md).

## 0. Where we stand

**A stay starts the growth. A memory, a meeting and a way back sustain it: remove any one
of these three, keep everything else, and the growth becomes completely understood.**

| Role | Ingredient | In the rule | Without it | Known |
| --- | --- | --- | --- | --- |
| starts | a **stay** | a walk may stay | from one vertex nothing ever happens; from one edge, still doubly exponential | proved |
| sustains | a **memory** | a walk stops at its first repeat | G_k is infinite, of polynomial growth | proved; ball bound in Lean |
| sustains | a **meeting** | equal (end, length) are one node | every G_k is a tree with (3^(k−1)+1)/2 nodes | proved, Lean |
| sustains | a **way back** | arrows are forgotten | binomial trees, 2^(k−1) along 0^ω | proved, Lean |
| | all four | the current rule | doubly exponential, in every history | proved, Lean |

![G4 of the current rule, beside the graphs with one ingredient removed](../figures/plan/ingredients.svg)

This shows each is needed *given the others*, not that no other set does the same
([`ingredients.md`](ingredients.md)). The tame cases, with proofs, are there and in
[`variants.md`](variants.md). The growth lives in time: along 01^ω every G_k sits inside one
fixed graph whose shells grow only like 2ⁿ ([`limit.md`](limit.md)).

**What we have not shown: that any of this is complex rather than large.** That is the
question the rest of the plan serves.

## 1. The map

![The questions and how they feed each other](../figures/plan/map.svg)

## 2. Questions

Each row is one question, what would count as an answer, and the thread that has it.
The thread names are those of the project.

### Order and birth: *Explain causal structure and birth order*

| Question | An answer is | Start from |
| --- | --- | --- |
| **Causal structure.** Which edges must exist before which? Is the result independent of the order they are made in? | a partial order on births, with a proof that every order extending it builds U(G, r), or a counterexample | an edge is made by the stay of its longest common prefix (proved) |
| **Asynchrony.** Can parts of the graph run several steps ahead of others? | the exact data a node needs before it can unfold | loop-closing stays asynchronous walked forwards ([`variants.md`](variants.md), proved) |
| **Edge signatures.** An edge's signature is how each letter changes along it. Which signatures occur? | a rule giving the set for G_(k+1) from that for G_k, or a proof that it is as hard as G_k | arrows mean birth direction ([`notation.md`](notation.md)) |
| **Birth rules.** What is the least information that determines the edges born at a node? | a local rule, and which of D, distance and degree it needs | children of x = 1 + lengths at its neighbours |

### Walks and motion: *Study random walks and motion*

| Question | An answer is | Start from |
| --- | --- | --- |
| **One function.** A lasso is the orbit of r under one map f with f(v) in N[v]. What does that give? | an identity for a count or a distribution on G_(k+1), computed from G_k faster than listing walks | 3.2. Counting paths is [#P-complete](https://doi.org/10.1137/0208032) on general graphs, so it must use how G_k is built |
| **Chance.** Where does a uniform walk go, and how long is it? | a limit law, or a proof that the length stays bounded | 3.2: mean length at most 2^(k−1) + 1/2, and unbounded along 0^ω (proved, [`walks.md`](walks.md)); the law along 01^ω is open |
| **Pairs of walks.** When do two walks give one node? How far apart can they be? | a classification of meetings; the probability that two random walks meet | the U-turn lemma (Lean) is about a pair |
| **Motion.** Depth moves by exactly 1 each step, so speed can only be measured in G. What moves? | a definition under which something is conserved or has a speed | delay = depth − distance |

### Shape and algebra: *Find geometry, algebra and symmetries*

| Question | An answer is | Start from |
| --- | --- | --- |
| **Projection, reflection, rejection.** Do they exist as maps of U(G, r), beyond forgetting the depth? | definitions with a theorem each, or a proof that no such map exists | π (drop the depth), ι (the copy); U is a functor on root-keeping embeddings only |
| **Algebra.** Is there a ring or semiring in which one step is a formula? | an identity that gives D or the size of the next graph, or an obstruction | walk generating functions; [nilpotent variables](https://link.springer.com/10.1007/s00006-016-0742-2) enumerate paths |
| **Symmetry and asymmetry.** What generates Aut U? What breaks it? | proof of the two generator conjectures; how \|Aut G_k\| grows | twin swaps and local lifts (conjectured) |

### Other rules: *Explore new no-repeat rules*

| Question | An answer is | Start from |
| --- | --- | --- |
| **Edges never repeat** (trails) | sizes, and what differs from vertex memory | growth settled, and the directed-edge version solved exactly ([`memories.md`](memories.md)); open: the constant for undirected edges |
| **Macro steps backwards** | a left inverse of U, or two (G, r) with the same unfolding | open: is (G, r) recoverable? Yes for 481 small graphs ([`memories.md`](memories.md)) |
| **Macro steps merged**, walks crossing between G_k | the glued graph, its growth, whether it is a limit we know | both towers are doubly exponential ([`memories.md`](memories.md)); their constants and limits are open |

Other choices in the rule, and what each gives:

| Choice now | Alternative | Result |
| --- | --- | --- |
| stop at the first repeat | second visit allowed | 1, 3, 18, or 1, 2, 9, 94 if a stay can only end a walk (checked); at least doubly exponential (proved, Lean) |
| one root per step | walks start everywhere | no choice of history, no gaps (proved) |
| next root is the origin | any node | 1, 1, 4, 39, 1412 distinct G2 to G6 (checked) |
| merge equal (vertex, depth) | merge by depth parity, or by equal futures | idea |
| graphs | hypergraphs, complexes, matrices over a semiring | idea |

### Across all of them

| Thread | Question | An answer is |
| --- | --- | --- |
| *Find the cleanest notation and formalization* | Can every rule above be written by changing one symbol? | one definition (which walks run, how they merge) and each variant in a line |
| *Search the literature for unfolding* | Which established theory proves something here (causal sets, multiway systems, self-avoiding walks, random mappings, Petri net unfoldings, colour refinement)? | a named theorem with its hypotheses checked for G_k. Analogy alone goes in the parked list |

## 3. What "complexity" should mean

A good measure should be **low on what is regular and low on noise**, and high in between
(the aim of [effective complexity](https://en.wikipedia.org/wiki/Effective_complexity),
sophistication and [statistical complexity](https://en.wikipedia.org/wiki/Epsilon_machine)).
So every measure needs two controls: a tame structure and a random graph.

| Meaning | Status | Verdict |
| --- | --- | --- |
| size | doubly exponential (proved, Lean) | not enough: iterated clique graphs of octahedra grow as fast and are regular ([`literature.md`](literature.md)) |
| no context-free graph grammar | proved | a plain grid also has unbounded treewidth |
| kinds of neighbourhood, and their entropy | checked to G6, 3.1 | between the controls; six steps show no asymptotics |
| symmetry: orbits over nodes | checked to G6, 3.1 | weak: a binomial tree already keeps half |
| entropy of a uniform walk | checked to G6, 3.2 | blind to the size of the space |
| compressibility (Kolmogorov) | trivial | the rule and k take O(log k) bits, so it must be bounded by time |
| hardness: "is this word a node?" needs more than polynomial time in the word | **open** | the one that would settle it (logical depth, irreducibility) |
| some history computes | **open**, not yet defined | |

### 3.1 Neighbourhoods and symmetry

Colour refinement ([Weisfeiler–Leman](https://en.wikipedia.org/wiki/Weisfeiler_Leman_graph_isomorphism_test))
splits nodes by degree, then by neighbours' classes, and so on. R2 is the number of classes
after two rounds, with the entropy of the class of a random node.

| Graph | nodes | R2 classes | R2 bits | orbits / nodes |
| --- | --- | --- | --- | --- |
| G6 along 0^ω | 1189 | 131 | 5.06 | 0.71 |
| binomial tree (arrows kept) | 1024 | 46 | 3.96 | 0.50 |
| random connected, same nodes and edges as G6 | 1189 | 581 | 8.44 | 0.99 |

(Checked; one random graph.) In every history graph tried, to G6 of 0^ω and 01^ω, stable
refinement classes are exactly the orbits. **Next question:** does a random node's
neighbourhood in G_k converge in law ([Benjamini–Schramm](https://en.wikipedia.org/wiki/Benjamini%E2%80%93Schramm_convergence))?
A limit with infinite entropy would be a real statement of complexity.

### 3.2 A walk sees little

Walk on G_k, choosing uniformly in N[v], until the first repeat. It is the orbit of r under
a random map f with f(v) uniform in N[v], drawn only where the walk looks, so the lasso
through v₀ … vₙ has probability ∏ 1/|N[vᵢ]|, i from 0 to n (proved). The node where it
ends is a random node of G_(k+1).

![Size of G_(k+1) against the entropy of where a walk on G_k ends](../figures/plan/walk-entropy.svg)

On G6 of 0^ω the walk takes 2.8 steps on average and its end has 5.3 bits of entropy,
while G7 has 2^19.1 nodes. Along 01^ω the entropy stays at 2.33 bits (checked;
exact to G5, sampled on G6, [`../experiments/complexity.mojo`](../experiments/complexity.mojo)).
Each single walk's probability along 01^ω is eventually constant, because the ball about the
root stops changing (Lean, `forgets_seed`). That the whole law converges is **conjectured**.

The walk's mean length is at most 2^(k−1) + 1/2 = O(log |G_k|), while G_k has paths of
|G_k|^(1−o(1)) edges, each walk so long having probability exp(−|G_k|^(1−o(1))) in total
(proved, [`walks.md`](walks.md)). Along 0^ω the walk still gets arbitrarily long (proved), so
its end settles on no finite piece of G_(k+1).

So almost all of G_(k+1) lies where uniform chance does not go: it is made of long
self-avoiding paths, which are rare. Complexity here, if any, is in the atypical walks.

## 4. Other ways to start from nothing

A seed, one rule, iterate. These are textbook facts, not re-read for this note.

| System | Seed | The rule reads | Identifies | What comes out |
| --- | --- | --- | --- | --- |
| [cumulative hierarchy](https://en.wikipedia.org/wiki/Von_Neumann_universe) V_(k+1) = P(V_k) | ∅ | the whole set | equal members | sizes 0, 1, 2, 4, 16, 65536: a tower, completely regular |
| [surreal numbers](https://en.wikipedia.org/wiki/Surreal_number) by birthday | { \| } | all earlier numbers | equal order | 2^(n+1) − 1 numbers by day n, regular |
| [elementary automata](https://en.wikipedia.org/wiki/Elementary_cellular_automaton) from one cell | one cell | 3 neighbours | nothing | rule 90 is Sierpiński; rule 30 looks random, unproved |
| [sandpile](https://en.wikipedia.org/wiki/Abelian_sandpile_model) from one site | N grains | 4 neighbours | order of topplings | fractal patterns |
| [iterated line graphs](https://en.wikipedia.org/wiki/Line_graph#Iterating_the_line_graph_operator) | most graphs, not one vertex | incident edges | nothing | fast growth, regular |
| Turing machines on a blank tape | blank | one cell and a state | nothing | universal, undecidable |
| **ours** | one vertex | **the whole graph** (a path is global) | equal (end, length) | doubly exponential; predictability open |

Two lessons (interpretation):

- "Build freely, then identify equals, then repeat" is what V_k does too, and V_k is
  perfectly regular. So that shape alone is not the source. What differs is that our
  generation step is a search (avoid yourself) whose outcome cannot be read from names.
- The systems known to compute are local with a fixed alphabet. Ours is neither, so their
  gadgets do not carry over. "History as program" is the question to ask first: can a choice
  of roots make a property of G_k simulate a bounded computation?

## 5. Tasks without an owner

| # | Task | Done when |
| --- | --- | --- |
| A | **Is there a shortcut?** U(G, r) from an arbitrary G is NP-hard (proved, [`shortcut.md`](shortcut.md)). Open for G_k: [`shortcut-histories.md`](shortcut-histories.md), [`window.md`](window.md) | hardness for one history, or a polynomial algorithm |
| 7 | **Gap-free from the origin**, reduced to one statement, `Missing` ([`gap-origin.md`](gap-origin.md)) | `Missing` proved |
| B | **A grammar with memory.** Hyperedge and confluent vertex replacement are ruled out | a finite substitution that occurs in every step and gives ℓ_(k+1) ≥ ℓ_k²/3 |
| D | **The short note** | a draft where every claim is proved |
| E | **The 01^ω limit**, a(n) = 2a(n−1) + (−1)ⁿ ([`limit.md`](limit.md)) | proved |
| F | **Where does tame end?** Settled for steps and for cuts by size ([`ingredients.md`](ingredients.md), [`cuts.md`](cuts.md)) | fractions of arrows within a step |
| G | **The growth constant** depends on the history ([`growth-constant.md`](growth-constant.md)) | is it continuous; which history is largest |
| H | **Neighbourhood limit** (3.1) | existence and entropy of the limit |

Finished tasks are in [`findings.md`](findings.md). Stored results, asked for by Max, are
built ([`storage.md`](storage.md)).

**Parked**, with nothing behind them yet: causal sets and Wolfram models as more than
analogy, spacetime dimension (G∞ has none), complex weights, graphon limits.

## 6. Worth showing the world

1. **"A spark and three ingredients"**: section 0 (task D).
2. **"Large but invisible to chance"**: section 3.2; a bound on the length is proved ([`walks.md`](walks.md)), a law is not.
3. An interactive page: choose a root, watch G_k grow, flip the switches.
4. The Lean library beside it: every picture backed by a checked statement.
