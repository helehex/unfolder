# Complex behaviour, property by property

2026-12-27. Max's question is how complexity emerges from a single vertex.
[Complexity](https://en.wikipedia.org/wiki/Complexity) is used here as the general term, with
no single rigorous definition (Max). A claim about something specific, such as computational
depth, universality or information, names that property and defines it. This note tests
which properties the unfolded graphs have, and what each one can tell apart.

## 1. Properties and what they separate

It helps to know whether a property is **low on what is regular and low on noise**, so each is
read against two controls: a tame structure and a random graph.

| Property | What it tells apart | How known |
| --- | --- | --- |
| size | not tame from ours: iterated clique graphs of octahedra grow as fast and are regular ([`literature.md`](../literature.md)) | Lean |
| no context-free graph grammar | holds, but a plain grid also has unbounded treewidth | proved |
| description length: Kolmogorov, sophistication, effective complexity | not tame from ours: all bounded by O(log k) | proved, section 2 |
| Bennett depth of the infinite object | nothing here: a computable sequence is never deep ([Juedes, Lathrop, Lutz](https://arxiv.org/pdf/cs/0701123), as quoted there) | published |
| computational depth | low on tame and random; current rule open | proved, section 2 |
| local limit: a random node's neighbourhood | does not see what is hard to predict | proved under a hypothesis, section 3 |
| orbits over nodes | little: a binomial tree already keeps half | checked to G6 |
| entropy of a uniform walk | blind to the size of the space | checked, section 4 |
| computational universality: some history computes | defined by reduction ([`compute.md`](compute.md)) | no near the root (0/1 histories, first-order or monotone readings); open far out |

## 2. Computational depth: what it costs to unfold

For a time bound p, the depth of x is depth_p(x) = K^p(x) − K(x): the bits a program must add
to build x within time p
([Antunes, Fortnow, van Melkebeek, Vinodchandran](https://pages.cs.wisc.edu/~dieter/Research/depth.html),
definition as in [this paper](https://ir.cwi.nl/pub/14820/14820B.pdf); it is
[Bennett's logical depth](https://en.wikipedia.org/wiki/Logical_depth) counted in bits). Take
p polynomial in the size of the graph. A family with short descriptions is **deep** when they
cannot be built from them that fast. Depth is low on the tame rules and low on random graphs
(proved). Whether the current rule is deep is open, and proving that it is would prove P ≠ NP.

**Why description length cannot work.** Along a history given by a rule, G_k is printed by
the program "apply U k times". It has O(log k) bits, where |G_k| is about 2^(c 2^k). The
program halts on every input, so it also bounds
[sophistication](https://en.wikipedia.org/wiki/Sophistication_(complexity_theory)) and
effective complexity. Tame and current rules all get O(log k).

So only the **time** is left. Let N = |G_k|. Three levels:

| Level | Meaning | Who is there |
| --- | --- | --- |
| **shortcut** | one word is tested in time polylog N | binomial trees, Catalan trees; repeated directed edge along 0^ω ([`repeat-rules.md`](../other-rules/repeat-rules.md)) |
| **shallow** | the whole of G_k is built in time polynomial in N | everything above |
| **deep** | it is not | nothing proved for the current rule |

**Both controls.** A tame rule has K^p = O(log k), so its depth is at most that. A random
graph has no description much shorter than itself and copying it is fast: K^p and K agree to
within O(log) bits, so its depth is small. This holds graph by graph.

**What depth does not do.** It cannot tell structure from computable imitations of noise. By
the time hierarchy there are families, such as the truth tables of a language outside E,
that are deep only because they are expensive. So a deep family need not have any structure
of interest. This is a property of Bennett's idea, not something a better time bound removes.

Note that the repeated directed edge rule is shallow although
its graphs are far **larger** than ours (c ≈ 0.97 against c < 0.15): depth is not growth.

**Where the current rule is** (along 0^ω; proved by hand, not audited). Pad the input "k and
a word" to length n = 2^k, so that N = 2^Θ(n).

- The test that matters is "is d in D(u)?", u a word of G_(k−1). It gives the nodes, (w, d+1)
  for w in N[u], and the edges, (u, d) to (w, d+1). Knowing only which words are nodes does
  not give the edges.
- G_k is shallow if and only if this test is in **E**, time 2^O(n). One way, build G_k and
  look. The other, try every candidate; there are N^O(1).
- The test is in **NE**. A certificate is a self-avoiding path of length d in G_(k−1) from the
  root to u. Each node on it, and each edge it uses, is certified by the same kind of path one
  graph down. That is at most two paths for each step, so the total size is at most
  2^k |G_(k−1)| |G_(k−2)| ⋯ = N^(1+o(1)).
- So **if P = NP then G_k is shallow**, because P = NP gives E = NE. A proof that the current
  rule is deep therefore proves E ≠ NE, and so P ≠ NP.
- With no assumption, G_k is built in time 2^(N^(1/2+o(1))), by dynamic programming over the
  subsets of G_(k−1).

The shortcut question of [`plan.md`](../plan.md) is the lower level, and **no such barrier is
known for it**: E is not inside P (time hierarchy), so showing the test hard for E would
prove that there is no shortcut. This is about one algorithm for all k. Ruling out small
*circuits* as well, a different one for each k (small
[KT complexity](https://people.cs.rutgers.edu/~allender/papers/KT.pdf) of the graph), would
put E outside P/poly, which is a well known open problem.

```mermaid
flowchart LR
  S["shortcut<br/>test in P"] -->|"implies"| H["shallow<br/>test in E"]
  S -.->|"refuting it: possible,<br/>by an E-hardness proof"| X["open for the<br/>current rule"]
  H -.->|"refuting it:<br/>proves P ≠ NP"| X
```

A relative of this idea is Machta's
[natural complexity](https://arxiv.org/abs/1111.2845), which uses parallel time and finds the
same pattern: ordered and random are both shallow.

## 3. The typical neighbourhood

**Degrees.** The degree of the node (w, e) of U(G, r) is read from the sets D on G:
[e ∈ D(w)]·|N[w]| + #{u ∈ N[w] : e−1 ∈ D(u)}. So G7 is reached from the stored D on G6.

![The share of nodes of each degree, along the always-origin history](../../figures/plan/degree-law.svg)

| Degree of a random node | 1 | 3 | 7 | 15 | mean |
| --- | --- | --- | --- | --- | --- |
| G5 | .475 | .220 | .051 | 0 | 2.68 |
| G6 | .493 | .242 | .094 | .014 | 3.56 |
| G7 | .4998 | .2461 | .1203 | .0465 | 4.55 |
| limit below | 1/2 | 1/4 | 1/8 | 1/16 | ∞ |

(Checked: [`../experiments/local_limit.mojo`](../../experiments/local_limit.mojo). G7 uses the
found lengths of G6; 9 are open. G2 to G6 agree with a second count that lists every
self-avoiding path and builds each graph.)

**Hypothesis F (full lengths).** There are M_k and m_k = o(M_k) such that every D(u) on G_k
lies below (1+o(1)) M_k, and for every R a random u has, with probability → 1, only good nodes
within distance R: D(v) holds **every** length of its parity from m_k to (1−o(1)) M_k.

It is **not proved**. At G6 the longest path to a node averages 487 against a maximum of 493,
the largest shortest path is 25, and no node has a gap (checked). It asks for gap-freeness
([`gaps.md`](../paths/gaps.md)) and a narrow window ([`window.md`](../paths/window.md)) at almost
every node.

**What U does in the middle.** Under F almost every node of G_(k+1) is a length d far from
both ends, at a node u of G_k, or the stay leaf hanging from one. The first kind is joined to
(w, d±1) for the neighbours w of u.

![Away from the ends, U copies G along time and hangs a dead leaf on every node](../../figures/plan/bulk.svg)

So in the bulk, U(G) = T(G): one component of the
[tensor product](https://en.wikipedia.org/wiki/Tensor_product_of_graphs) of G with the line of
lengths, and a leaf on every node.

**Theorem** (by hand, assuming F for all large k; not audited). The ball of radius R about a
random node of G_k converges in law
([Benjamini–Schramm](https://en.wikipedia.org/wiki/Benjamini%E2%80%93Schramm_convergence)
convergence). To sample it, toss fair coins: "walk on" applies T and
stays at the new node; "leaf" applies T and steps onto the leaf. A leaf step uses up one unit
of radius, so after R of them the ball is fixed. Then

- a random node has degree 2^(j+1) − 1 with probability 2^−(j+1): entropy **2 bits**, infinite mean;
- the ball of radius R has entropy at most 2R bits, since it is settled by the coins up to
  the R-th leaf.

*Proof.* Under F, half the nodes of G_(k+1) are (u, d) with d in the middle and half are their
stay leaves, and u is uniform up to o(1). The ball about (u, d) is read from the ball of
radius R about u, by T. The ball about its leaf is read from radius R−1. So the law at k+1 is
the image of the law at k under a fair coin and T, up to o(1). Going back J levels, the result
ignores the starting ball once R of the J coins said "leaf". ∎

**What this limit misses.** T makes no mention of which walks exist. All that is hard,
the ends of D(u) and any gaps, sits in a vanishing share of the lengths. A typical place in
the current rule is made of fair coin tosses: any rule with full, two-coloured length sets
and dead stay leaves has the same limit.

**The repeated directed edge rule has no limit** (by hand, on `arcLengths_iff`). There D(u)
is every length from dist(u) to A_k − dist(u), and A_(k−1)/A_k → 0. So a random node of
G_(k+1) has all its parents and children, with degree 2 (deg u + 1) for a near-uniform u. Its
degree tends to infinity in probability. (Checked: mean degree 1.3, 3.7, 9.2, 20.3 for G2 to
G5.) So local structure does not single out the rule that may be hard to predict: the one with
the quick test looks the less settled of the two up close.

### Refinement classes

Colour refinement ([Weisfeiler–Leman](https://en.wikipedia.org/wiki/Weisfeiler_Leman_graph_isomorphism_test))
splits nodes by degree, then by neighbours' classes, and so on. R2 is the number of classes
after two rounds, with the entropy of the class of a random node.

| Graph | nodes | R2 classes | R2 bits | orbits / nodes |
| --- | --- | --- | --- | --- |
| G6 along 0^ω | 1189 | 131 | 5.06 | 0.71 |
| binomial tree (arrows kept) | 1024 | 46 | 3.96 | 0.50 |
| random connected, same nodes and edges as G6 | 1189 | 581 | 8.44 | 0.99 |

(Checked; one random graph.) In every history graph tried, to G6 of 0^ω and 01^ω, stable
refinement classes are exactly the orbits.

## 4. A walk sees little

Walk on G_k, choosing uniformly in N[v], until the first repeat. It is the orbit of r under
a random map f with f(v) uniform in N[v], drawn only where the walk looks, so the lasso
through v₀ … vₙ has probability ∏ 1/|N[vᵢ]|, i from 0 to n (proved). The node where it
ends is a random node of G_(k+1).

![Size of G_(k+1) against the entropy of where a walk on G_k ends](../../figures/plan/walk-entropy.svg)

On G6 of 0^ω the walk takes 2.8 steps on average and its end has 5.3 bits of entropy,
while G7 has 2^19.1 nodes. Along 01^ω the entropy stays at 2.33 bits (checked;
exact to G5, sampled on G6, [`../experiments/complexity.mojo`](../../experiments/complexity.mojo)).
Each single walk's probability along 01^ω is eventually constant, because the ball about the
root stops changing (Lean, `forgets_seed`). That the whole law converges is **conjectured**.

The walk's mean length is at most 2^(k−1) + 1/2 = O(log |G_k|), while G_k has paths of
|G_k|^(1−o(1)) edges, each walk so long having probability exp(−|G_k|^(1−o(1))) in total
(proved, [`walks.md`](../walks/walks.md)). Along 0^ω the walk still gets arbitrarily long (proved), so
its end settles on no finite piece of G_(k+1).

So almost all of G_(k+1) lies where uniform chance does not go: it is made of long
self-avoiding paths, which are rare. Complexity here, if any, is in the atypical walks.

## 5. Other ways to start from nothing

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
  gadgets do not carry over. "History as program": near the root a choice of roots cannot
  ([`compute.md`](compute.md)); far from it, open.
