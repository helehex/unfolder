# What should "complexity" mean here?

2026-12-27. Max's question is how complexity emerges from a single vertex, so this note
says what could count, measures the cheap candidates, and sets the rule beside other ways of
starting from nothing. The argument it serves is in [`plan.md`](plan.md).

## 1. Candidate measures

A good measure should be **low on what is regular and low on noise**, and high in between
(the aim of [effective complexity](https://en.wikipedia.org/wiki/Effective_complexity),
sophistication and [statistical complexity](https://en.wikipedia.org/wiki/Epsilon_machine)).
So every measure needs two controls: a tame structure and a random graph.

| Meaning | Status | Verdict |
| --- | --- | --- |
| size | doubly exponential (proved, Lean) | not enough: iterated clique graphs of octahedra grow as fast and are regular ([`literature.md`](literature.md)) |
| no context-free graph grammar | proved | a plain grid also has unbounded treewidth |
| kinds of neighbourhood, and their entropy | checked to G6, section 2 | between the controls; six steps show no asymptotics |
| symmetry: orbits over nodes | checked to G6, section 2 | weak: a binomial tree already keeps half |
| entropy of a uniform walk | checked to G6, section 3 | blind to the size of the space |
| compressibility (Kolmogorov) | trivial | the rule and k take O(log k) bits, so it must be bounded by time |
| hardness: "is this word a node?" needs more than polynomial time in the word | **open** for the current rule; false for the repeated directed edge rule ([`memories.md`](memories.md)) | the one that would settle it (logical depth, irreducibility) |
| some history computes | **open**, not yet defined | |

## 2. Neighbourhoods and symmetry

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

## 3. A walk sees little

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
