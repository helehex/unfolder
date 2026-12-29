# Living plan: how complexity emerges from a single vertex

The mission, the standards of evidence and the working cycle are in the
[master prompt](master-prompt.md). This is the picture so far and where it could go next.
Edit freely: add possibilities, strike dead ones. Nothing is off limits.

Marks: **[Lean]** machine checked, **[proved]** by hand (some use a computed case),
**[checked]** by computer in a stated scope, **[guess]**. Exact statements and scopes are in
[`findings.md`](findings.md).

## The argument in one line

```mermaid
flowchart LR
  a["one vertex"] --> b["a walk that would repeat<br/>jumps a graph further"]
  b --> c["the total unfolding:<br/>every history at once"]
  c --> d["explosive, deep,<br/>barely seen by chance"]
  d --> e["is it unpredictable?<br/>is there a shortcut?"]
```

**[guess]** Growth is the easy part. What we cannot yet predict sits in the longest walks,
which a walker choosing at random almost never takes.

## The argument

### 1. Nothing needs one nudge

Take one vertex and ask for every walk that does not repeat. With no way to move there is
only the empty walk, and nothing happens. Let a walk **stay**: it would repeat at once, so it
**jumps** to the next graph instead, the graph made of all such walks. Everything starts
**[proved]**. The stay is needed only to leave the single vertex: from an edge the rule without
stays is still doubly exponential **[Lean]** ([`no-stay.md`](no-stay.md)).

In one graph G with root r this reads: a walk ends at its first repeat (a **lasso**), and
walks with the same end and length are one node of the next graph U(G, r). Choosing a root
at each step gives a **history** G₁, G₂, …. The rule allows **exactly one** repeat, the one
that ends the walk. Rules with no repeat at all are a different family: under them a single
vertex stays a single vertex **[proved]** ([`higher-order.md`](higher-order.md) 4).

### 2. One object holds every history

The [total unfolding](total-unfolding.md) is the set of all the infinite walks that jump
instead of repeating. A node is labelled by a list of **times**; a jump adds an entry. It is
the reference for labels, for the code and for comparing rules.

![The total unfolding of a single vertex, merged by label, to label length 2](../figures/total/length-2.svg)

Drawing all walks at once, one node per label, gives the **merge**. It is not the same
object: it has paths that no walk takes. Each entry of a label is larger than the one before,
so at most 2^(t−1) labels end at time t **[proved]** ([`causal.md`](causal.md)).

### 3. Three things keep it going

| Ingredient | In the rule | Remove it and keep the others |
| --- | --- | --- |
| a **memory** | a walk ends at its first repeat | the graphs are infinite, of polynomial growth **[proved]** |
| a **meeting** | equal (end, length) are one node | trees with (3^(k−1)+1)/2 nodes **[Lean]** |
| a **way back** | edges can be walked both ways | binomial trees, 2^(k−1) **[Lean]** |

With all of them every history grows doubly exponentially **[Lean]**, with
|G₍ₖ₊₁₎| = |G_k|^(2−o(1)) **[Lean]**. Each is needed *given the others*; that is not to say
nothing else would do ([`ingredients.md`](ingredients.md)).

![G4 of the current rule, beside the graphs with one ingredient removed](../figures/plan/ingredients.svg)

### 4. Huge because deep, and nothing is lost

- **Clock.** Counted in steps k the growth is doubly exponential. Counted in label time it is
  at most doubling per tick (section 2). Later graphs start before earlier ones are finished,
  and their deep parts are built late ([`causal.md`](causal.md)).
- **Past.** Every earlier graph sits in every later one as a retract, with the same distances
  **[Lean]** ([`geometry.md`](geometry.md)).
- **Chance.** A uniform random walk on G_k is a random single-valued function applied until
  it repeats. It lasts at most 2^(k−1) + 1/2 steps on average, the logarithm of the size,
  while paths of nearly the size of G_k exist **[proved]**. Along 0^ω its mean length still
  grows without bound **[proved]** ([`walks.md`](walks.md)).

### 5. Explosive is not the same as unpredictable

Change only what counts as the repeat: a **directed edge** in place of a vertex. Growth is
still doubly exponential, and the lengths of the walks to u become every integer from
dist(u) to A − dist(u), where A counts directed edges and stays **[Lean]**. So along the
always-origin history 0^ω, "does this word name a node of G_k?" takes time polynomial in the word,
for a graph doubly exponentially larger **[proved, audited]** ([`memories.md`](memories.md)).
Euler's theorem does the work, where the current rule faces Hamilton's problem.

A repeated **edge**, without direction, lies between, and keeps half of this. In a band of
levels away from the two ends of a graph, the longest walk is Z − level or Z + level for one
number Z, **[proved]** when a certain extra cost is small beside the band, which is seen on G5
and not proved in general. Z now comes from a global pairing problem with no known formula. So
whether this rule has a shortcut is open, both for Z and for words near the root. Along 0^ω its
growth constant is below 0.731 **[proved, computed G4]** ([`edge-rule.md`](edge-rule.md)).

![Rules placed by growth and by how they can be checked](../figures/plan/axes.svg)

### Every rule in one lattice

A rule that only stops walks or removes steps cannot leave the
[unfolding lattice](lattice.md): every graph is a cut of it, over any seed **[proved]**. So rules
differ only in which edges they keep, and [stopping rules](stopping-rules.md) combine freely:
127 combinations of seven give 14 histories **[checked]**.

![One lattice, a different cut for each rule](../figures/lattice/cuts.svg)

### 6. The sharpest open question

**Does the current rule have a shortcut, or can we show it has none?** To build the next
graph one needs D(u), the set of path lengths to every vertex u. For an arbitrary graph that
step is NP-hard **[proved]** ([`shortcut.md`](shortcut.md)). For graphs grown from one vertex
nothing is known either way. For a single history a proof of "none" needs a reduction, so
the likelier negative results are relative: hard with the roots as input, or hard for one
step on a class of graphs.

Signs that D is irregular: it has no gaps up to G5 and has one in G6
**[Lean, `native_decide`]** ([`gap-free.md`](gap-free.md)); and the longest length jumps by
up to 21 across a single edge of G5, where the shortest always changes by 1 **[checked]**.

What the longest walks look like, so far: a path has at most 2ν + 1 nodes, ν the size of a
largest matching, and in the core of G6 that is 499 nodes against the 491 found, because 335
nodes (34 whole columns of G5) have only 249 neighbours. The same independent set lifts from
each G_k to G_(k+1), every path length gives the next graph a leaf, and a path uses two leaves
at most. So the longest walks lose a fixed amount per layer, **[proved]** by hand and in Lean
for the lemmas, **[checked]** for the numbers in G5 and G6 ([`window.md`](window.md)). One
consequence for growth: c ≤ 0.1455 instead of 0.1494 ([`growth-constant.md`](growth-constant.md)).
It is no shortcut: it bounds the longest walk and does not find it.

This is the best question we have, not a boundary. It is one complex behaviour among
many; others, each with its own definition, are in [`complexity.md`](complexity.md).

## Open questions, ranked by how much an answer would change the picture

| Rank | Question | An answer is, either way | Start from |
| --- | --- | --- | --- |
| 1 | **A shortcut for the current rule?** | a polynomial word test for one history, or a hardness proof in a relative form | [`shortcut-histories.md`](shortcut-histories.md), [`window.md`](window.md) |
| 2 | **Does ending on a repeated edge have one?** It sits between the solved rule and ours | which feature makes checking hard: direction, cycles, or visiting a vertex once. Half answered: one number per graph away from the ends; computing it, and the near end, are open | [`edge-rule.md`](edge-rule.md) 4 |
| 3 | **What other complex behaviour is there?** Complexity is the [general term](https://en.wikipedia.org/wiki/Complexity); state each property claimed (depth, universality, information) on its own | a property defined, and shown to hold or fail; for depth, is "d in D(u)" hard for E? | [`complexity.md`](complexity.md) |
| 4 | **Can a choice of roots compute?** First define what would count | a simulation of a bounded machine, or a reason there is none | [`structure.md`](structure.md), [`literature.md`](literature.md) |
| 5 | **The smallest change that switches behaviour**: tame to explosive, predictable to unpredictable. Is there a slow rule with no shortcut (the empty cell)? | the boundary, or an example that separates growth from difficulty | [`ingredients.md`](ingredients.md), [`cuts.md`](cuts.md), [`causal.md`](causal.md) 5 |
| 6 | **Higher-order rules** (below) | a rule that does something no one history does, or a proof that it reduces to one | [`higher-order.md`](higher-order.md) |
| 7 | **Are the length sets full almost everywhere?** It would fix what a typical place looks like | a proof of hypothesis F, or a positive share of missing lengths | [`complexity.md`](complexity.md) 3 |
| 8 | **Do histories leave a trace?** Is (G, r) recoverable from U(G, r)? Is the origin intrinsic? | a proof, or two pasts with one present | [`memories.md`](memories.md) 5, [`geometry.md`](geometry.md) 7 |
| 9 | **What is a root worth?** Which history grows fastest, and is the constant continuous? | bounds that meet, or separate histories | [`growth-constant.md`](growth-constant.md) |
| 10 | **Does anything move?** | a persisting, travelling structure and a definition of motion, or an obstruction | [`walks.md`](walks.md) 5 |

Also noted, not ranked: the two directions of an edge as independent causes of a walker's step
([`causal.md`](causal.md)).

## Openings by direction

Not a checklist. Follow what connects, and add better ones.

| Direction | Have | Open |
| --- | --- | --- |
| causal structure ([`causal.md`](causal.md)) | earliest build times, asynchrony, every signature pattern occurs, birth order is history and not shape | what depends on the clock; what birth rules determine; the fraction 0.4496 |
| lassos as functions ([`notation.md`](notation.md) 7, [`walks.md`](walks.md)) | the edges are the orbit steps **[Lean]**; the law of a random walk | something the function view proves that the walk view cannot |
| chance, pairs, motion ([`walks.md`](walks.md)) | short walks, unbounded along 0^ω; meetings of independent walks are the glued nodes | limit laws; how two walks constrain each other; what persists |
| geometry ([`geometry.md`](geometry.md)) | retract, rejection as delay, spectral symmetry, no depth reversal, flat copies | curvature; flat copies exactly two iff the root is on a bridge |
| algebra and symmetry ([`structure.md`](structure.md), [`geometry.md`](geometry.md)) | height functions form a lattice; unfolding forgets its seed; twin swaps and local lifts | an identity that computes a step; generators of Aut U; what each asymmetry tells |
| path lengths and limits ([`gap-origin.md`](gap-origin.md), [`path-lengths.md`](path-lengths.md), [`limit.md`](limit.md)) | gaps in general **[Lean]**; G₇ has 566,182 to 566,198 nodes; the 01^ω limit grows at rate 2 | gap-free from the origin (`Missing`); the exact size of G₇, which needs a new inequality; a(n) = 2a(n−1) + (−1)ⁿ; longest paths ℓ₍ₖ₊₁₎ ≥ ℓ_k²/3 |
| what counts as the repeat ([`total-unfolding-rules.md`](total-unfolding-rules.md), [`memories.md`](memories.md), [`edge-rule.md`](edge-rule.md)) | sizes and merges by rule; shared memory gives Pell numbers; the edge rule's band theorem, c < 0.731 | the edge rule's exact constant and shortcut; longer windows; no repeat at all |
| grammar | hyperedge and confluent vertex replacement are ruled out **[proved]** | a grammar with memory |
| other objects and weights | nothing yet **[idea]** | unfolding hypergraphs or matrices; complex weights on walks in place of probabilities |
| limits and dimension ([`limit.md`](limit.md)) | the 01^ω limit's shells grow like 2ⁿ, so it has no finite dimension | graphon limits; some other notion of spacetime dimension |

### Higher-order rules

Left open on purpose. The total unfolding already holds every history, so it is the common
reference: say what a rule adds to it or takes away.

| Rule | First cases ([`higher-order.md`](higher-order.md)) |
| --- | --- |
| histories joined where labels agree | the union nearly fills the lattice **[checked]**; walking it goes beyond every history |
| every root at once, merged by time | no gap in any column of arrows, so one number per edge describes the join **[proved]**; on an arbitrary graph that number is NP-hard **[proved]** ([`join.md`](join.md)) |
| the join iterated from one vertex, with no root to choose | contains every history and c_W = lim log₂\|W_k\| / 2^k exists, 0.1219 ≤ c_W < 0.340 **[proved]**, with computed constants; is c_W above every history's? |
| walks step back through macro steps, or macro steps merge | some variants reduce to the current rule **[proved]**; the growth exponent with free depth is between 2 and 3 |
| granular walks across levels | contains U, so doubly exponential **[proved]**; sizes 1, 5, 40 |
| never repeat at all | nothing grows from a vertex under the vertex rule; trail rules do **[checked]** |
| constraints on the whole history, in space or time | a repeated depth gives Pell numbers **[proved]**; a repeated column is open |
| anything else | |

## Notation and formalization

| Question | Now | Would settle it |
| --- | --- | --- |
| Best definition of U | join ud to w(d+1) for d in D(u), w = u or a neighbour ([`notation.md`](notation.md)), with the function form beside it | theorems that get shorter in one form |
| Labels | lists of times; proofs, Lean and the store use depth words | one convention that serves both, or a clean translation |
| One definition for every rule | total unfoldings: only what counts as the repeat changes | the same for higher-order rules |
| Lean coverage | growth, ingredients, retract, the directed-edge shortcut, the total unfolding | Theorem E on granular walks; the join's bounds |

A change of core definition or main notation is Max's to decide.

## Connections

Details and sources: [`literature.md`](literature.md). Not finding the rule does not show it is new.

| Area | How it connects | Status |
| --- | --- | --- |
| Petri nets | the tree of lassos is the reachability tree; a global cut-off grows at most exponentially | match |
| random mappings, spanning forests | a lasso is an orbit of a choice function; a determinant counts cycles | match |
| event structures, antimatroids | each graph is its own causal order, with or-causality | match |
| graph dynamics, self-avoiding walk trees | each ingredient is known | match in parts |
| causal sets, spacetime | a causal order with exponential volume, so not flat spacetime | analogy |
| statistical physics | height functions, two-colouring as chiral symmetry, self-avoiding walks as polymers | analogy |
| the iterated, merged rule | not found in the search | apparently new |

## Asked and answered

| Question | Answer |
| --- | --- |
| Is the result independent of the order of building? | yes, nothing is ever removed; and each graph may lag the last by a fixed amount **[proved]** |
| What is an edge signature? | the edge's causal biography: which end caused which at each level **[proved]** |
| Projection, rejection, reflection? | the copy of G is a retract **[Lean]**; delay is the rejection; the spectrum is symmetric but there is no depth reversal **[checked]** |
| Pairs of walks? | with one function they merge for good; meetings of independent walks are exactly the glued nodes **[proved]** |
| The repeat is an edge? | still doubly exponential **[Lean]** |

## Worth showing the world

The aim is a short chain of proved statements and clear figures, from the empty list to the
deepest open question. Sections 1 to 6 are its draft.

1. **"Explosive is not unpredictable"**: two rules that differ in what counts as the repeat, one solved, one open.
2. **"Large but invisible to chance"** (section 4).
3. An interactive page: choose a root and a rule, watch G_k grow.
4. The Lean library beside them.
