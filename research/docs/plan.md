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
stays is still doubly exponential **[Lean]** ([`no-stay.md`](other-rules/no-stay.md)).

In one graph G with root r this reads: a walk ends at its first repeat (a **lasso**), and
walks with the same end and length are one node of the next graph U(G, r). Choosing a root
at each step gives a **history** G₁, G₂, …. The rule allows **exactly one** repeat, the one
that ends the walk. Rules with no repeat at all are a different family: under them a single
vertex stays a single vertex **[proved]** ([`higher-order.md`](walks/higher-order.md) 4).

### 2. One object holds every history

The [total unfolding](rule/total-unfolding.md) is the set of all the infinite walks that jump
instead of repeating. A node is labelled by a list of **times**; a jump adds an entry. It is
the reference for labels, for the code and for comparing rules.

![The total unfolding of a single vertex, merged by label, to label length 2](../figures/total/length-2.svg)

Drawing all walks at once, one node per label, gives the **merge**. It is not the same
object: it has paths that no walk takes. Each entry of a label is larger than the one before,
so at most 2^(t−1) labels end at time t **[proved]** ([`causal.md`](rule/causal.md)).

### 3. Three things keep it going

| Ingredient | In the rule | Remove it and keep the others |
| --- | --- | --- |
| a **memory** | a walk ends at its first repeat | the graphs are infinite, of polynomial growth **[proved]** |
| a **meeting** | equal (end, length) are one node | trees with (3^(k−1)+1)/2 nodes **[Lean]** |
| a **way back** | edges can be walked both ways | binomial trees, 2^(k−1) **[Lean]** |

With all of them every history grows doubly exponentially **[Lean]**, with
|G₍ₖ₊₁₎| = |G_k|^(2−o(1)) **[Lean]**. Each is needed *given the others*; that is not to say
nothing else would do ([`ingredients.md`](growth/ingredients.md)).

![G4 of the current rule, beside the graphs with one ingredient removed](../figures/plan/ingredients.svg)

### 4. Huge because deep, and nothing is lost

- **Clock.** Counted in steps k the growth is doubly exponential. Counted in label time it is
  at most doubling per tick (section 2). Later graphs start before earlier ones are finished,
  and their deep parts are built late ([`causal.md`](rule/causal.md)).
- **Past.** Every earlier graph sits in every later one as a retract, with the same distances
  **[Lean]** ([`geometry.md`](rule/geometry.md)).
- **Chance.** A uniform random walk on G_k is a random single-valued function applied until
  it repeats. It lasts at most 2^(k−1) + 1/2 steps on average, the logarithm of the size,
  while paths of nearly the size of G_k exist **[proved]**. Along 0^ω its mean length still
  grows without bound **[proved]** ([`walks.md`](walks/walks.md)).

### 5. Explosive is not the same as unpredictable

Change only what counts as the repeat: a **directed edge** in place of a vertex. Growth is
still doubly exponential, and the lengths of the walks to u become every integer from
dist(u) to A − dist(u), where A counts directed edges and stays **[Lean]**. So along the
always-origin history 0^ω, "does this word name a node of G_k?" takes time polynomial in the word,
for a graph doubly exponentially larger **[proved, audited]** ([`repeat-rules.md`](other-rules/repeat-rules.md)).
Euler's theorem does the work, where the current rule faces Hamilton's problem.

A repeated **edge**, without direction, lies between, and keeps half of this. In a band of
levels away from the two ends of a graph, the longest walk is Z − level or Z + level for one
number Z, **[proved]** when a certain extra cost is small beside the band, which is seen on G5
and not proved in general. Z now comes from a global pairing problem with no known formula. So
whether this rule has a shortcut is open, both for Z and for words near the root. Along 0^ω its
growth constant is below 0.731 **[proved, computed G4]** ([`edge-rule.md`](hardness/edge-rule.md)).

![Rules placed by growth and by how they can be checked](../figures/plan/axes.svg)

### Every rule in one lattice

A rule that only stops walks or removes steps cannot leave the
[unfolding lattice](rule/lattice.md): every graph is a cut of it, over any seed **[proved]**. So rules
differ only in which edges they keep, and [stopping rules](rule/lattice.md) combine freely:
127 combinations of seven give 14 histories **[checked]**.

![One lattice, a different cut for each rule](../figures/lattice/cuts.svg)

### 6. The sharpest open question

**Does the current rule have a shortcut, or can we show it has none?** To build the next
graph one needs D(u), the set of path lengths to every vertex u. For an arbitrary graph that
step is NP-hard **[proved]** ([`shortcut.md`](hardness/shortcut.md)). For graphs grown from one vertex
nothing is known either way. For a single history a proof of "none" needs a reduction, so
the likelier negative results are relative: hard with the roots as input, or hard for one
step on a class of graphs.

Signs that D is irregular: it has no gaps up to G5 and has one in G6
**[Lean, `native_decide`]** ([`gaps.md`](paths/gaps.md)); and the longest length jumps by
up to 21 across a single edge of G5, where the shortest always changes by 1 **[checked]**.

What the longest walks look like, so far: a path has at most 2ν + 1 nodes, ν the size of a
largest matching, and in the core of G6 that is 499 nodes against the 491 found, because 335
nodes (34 whole columns of G5) have only 249 neighbours. The same independent set lifts from
each G_k to G_(k+1), every path length gives the next graph a leaf, and a path uses two leaves
at most. So the longest walks lose a fixed amount per layer, **[proved]** by hand and in Lean
for the lemmas, **[checked]** for the numbers in G5 and G6 ([`window.md`](paths/window.md)). One
consequence for growth: c ≤ 0.1455 instead of 0.1494 ([`growth-constant.md`](growth/growth-constant.md)).
It is no shortcut: it bounds the longest walk and does not find it.
Through the lattice ([`shortcut.md`](hardness/shortcut.md), Part 3): the stay-parity slice of each
cut is the path-length relation of the graph before it, so membership at one level is path-length
membership at the one below, and the only free part is ℓ. A column's plateaus are not fixed by
any radius-2 feature of its node **[checked]**, G5 → G6. A column's level over half its depths gives the
other half **[proved]**, and in G6 it mostly follows from whether the node is dead and how far it is from
the origin **[checked]** ([`window.md`](paths/window.md)). No shortcut, and no obstruction proof.

This is the best question we have, not a boundary. It is one complex behaviour among
many; others, each with its own definition, are in [`complexity.md`](hardness/complexity.md).

## Open questions, ranked by how much an answer would change the picture

| Rank | Question | An answer is, either way | Start from |
| --- | --- | --- | --- |
| 1 | **A shortcut for the current rule?** | a polynomial word test for one history, or a hardness proof in a relative form | [`shortcut.md`](hardness/shortcut.md), [`window.md`](paths/window.md) |
| 2 | **Does ending on a repeated edge have one?** It sits between the solved rule and ours | which feature makes checking hard: direction, cycles, or visiting a vertex once. Half answered: one number per graph away from the ends; computing it, and the near end, are open | [`edge-rule.md`](hardness/edge-rule.md) 4 |
| 3 | **What other complex behaviour is there?** Complexity is the [general term](https://en.wikipedia.org/wiki/Complexity); state each property claimed (depth, universality, information) on its own | a property defined, and shown to hold or fail; for depth, is "d in D(u)" hard for E? | [`complexity.md`](hardness/complexity.md) |
| 4 | **Can a choice of roots compute far from the root?** Near it, no: a finite automaton (0/1 histories) | a simulation read at distance growing with the input, or a proof that the longest walks too are regular | [`compute.md`](hardness/compute.md) |
| 5 | **The smallest change that switches behaviour**: tame to explosive, predictable to unpredictable. Is there a slow rule with no shortcut (the empty cell)? | the boundary, or an example that separates growth from difficulty | [`ingredients.md`](growth/ingredients.md), [`cuts.md`](growth/cuts.md), [`causal.md`](rule/causal.md) 5 |
| 6 | **Higher-order rules** (below) | a rule that does something no one history does, or a proof that it reduces to one | [`higher-order.md`](walks/higher-order.md) |
| 7 | **Are the length sets full almost everywhere?** It would fix what a typical place looks like | a proof of hypothesis F, or a positive share of missing lengths | [`complexity.md`](hardness/complexity.md) 3 |
| 8 | **Do histories leave a trace?** Is (G, r) recoverable from U(G, r)? Is the origin intrinsic? | a proof, or two pasts with one present | [`repeat-rules.md`](other-rules/repeat-rules.md) 5, [`geometry.md`](rule/geometry.md) 7 |
| 9 | **What is a root worth?** Which history grows fastest, and is the constant continuous? | bounds that meet, or separate histories | [`growth-constant.md`](growth/growth-constant.md) |
| 10 | **Does anything move?** | a persisting, travelling structure and a definition of motion, or an obstruction | [`walks.md`](walks/walks.md) 5 |

Also noted, not ranked: the two directions of an edge as independent causes of a walker's step
([`causal.md`](rule/causal.md)); and a walk that never uses the same pattern twice
([`repeat-rules.md`](other-rules/repeat-rules.md) 8).

## Openings by direction

Not a checklist. Follow what connects, and add better ones.

| Direction | Have | Open |
| --- | --- | --- |
| causal structure ([`causal.md`](rule/causal.md)) | earliest build times, asynchrony, every signature pattern occurs, birth order is history and not shape | what depends on the clock; what birth rules determine; the fraction 0.4496 |
| lassos as functions ([`notation.md`](rule/notation.md) 5, [`walks.md`](walks/walks.md)) | the edges are the orbit steps **[Lean]**; the law of a random walk | something the function view proves that the walk view cannot |
| chance, pairs, motion ([`walks.md`](walks/walks.md)) | short walks, unbounded along 0^ω; meetings of independent walks are the glued nodes | limit laws; how two walks constrain each other; what persists |
| geometry ([`geometry.md`](rule/geometry.md)) | retract, rejection as delay, spectral symmetry, no depth reversal, flat copies | curvature; flat copies exactly two iff the root is on a bridge |
| algebra and symmetry ([`structure.md`](rule/structure.md), [`geometry.md`](rule/geometry.md)) | height functions form a lattice; unfolding forgets its seed; twin swaps and local lifts | an identity that computes a step; generators of Aut U; what each asymmetry tells |
| path lengths and limits ([`gaps.md`](paths/gaps.md), [`path-lengths.md`](paths/path-lengths.md), [`limit.md`](growth/limit.md)) | gaps in general **[Lean]**; G₇ has 566,182 to 566,198 nodes; the 01^ω limit grows at rate 2 | gap-free from the origin (`Missing`); the exact size of G₇, which needs a new inequality; a(n) = 2a(n−1) + (−1)ⁿ; longest paths ℓ₍ₖ₊₁₎ ≥ ℓ_k²/3 |
| what counts as the repeat ([`total-unfolding-rules.md`](other-rules/total-unfolding-rules.md), [`repeat-rules.md`](other-rules/repeat-rules.md), [`edge-rule.md`](hardness/edge-rule.md)) | sizes and merges by rule; shared memory gives Pell numbers; the edge rule's band theorem, c < 0.731 | the edge rule's exact constant and shortcut; windows of 5 or more, and a formula at 3 ([`memory-ladder.md`](other-rules/memory-ladder.md)); no repeat at all |
| grammar | hyperedge and confluent vertex replacement are ruled out **[proved]** | a grammar with memory |
| other objects and weights | nothing yet **[idea]** | unfolding hypergraphs or matrices; complex weights on walks in place of probabilities |
| limits and dimension ([`limit.md`](growth/limit.md)) | the 01^ω limit's shells grow like 2ⁿ, so it has no finite dimension | graphon limits; some other notion of spacetime dimension |

### Higher-order rules

Left open on purpose. The total unfolding already holds every history, so it is the common
reference: say what a rule adds to it or takes away.

| Rule | First cases ([`higher-order.md`](walks/higher-order.md)) |
| --- | --- |
| histories joined where labels agree | the union nearly fills the lattice **[checked]**; walking it goes beyond every history |
| every root at once, merged by time | no gap in any column of arrows, so one number per edge describes the join **[proved]**; on an arbitrary graph that number is NP-hard **[proved]** ([`join.md`](walks/join.md)) |
| the join iterated from one vertex, with no root to choose | contains every history and c_W = lim log₂\|W_k\| / 2^k exists, 0.1219 ≤ c_W < 0.340 **[proved]**, with computed constants; is c_W above every history's? |
| walks step back through macro steps, or macro steps merge | some variants reduce to the current rule **[proved]**; the growth exponent with free depth is between 2 and 3 |
| granular walks across levels | contains U, so doubly exponential **[proved]**; sizes 1, 5, 40 |
| never repeat at all | nothing grows from a vertex under the vertex rule; trail rules do **[checked]** |
| constraints on the whole history, in space or time | a repeated depth gives Pell numbers **[proved]**; a repeated column is open |
| anything else | |

## Elsewhere

Connections to published work: [literature](literature.md). Notation and formalization:
[notation](rule/notation.md); a change of core definition or main notation is Max's to decide.

## Worth showing the world

The aim is a short chain of proved statements and clear figures, from the empty list to the
deepest open question. Sections 1 to 6 are its draft.

1. **"Explosive is not unpredictable"**: two rules that differ in what counts as the repeat, one solved, one open.
2. **"Large but invisible to chance"** (section 4).
3. An interactive page: choose a root and a rule, watch G_k grow.
4. The Lean library beside them.
