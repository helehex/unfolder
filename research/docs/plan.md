# Living plan: how complexity emerges from a single vertex

Started 2026-12-26, reorganised 2026-12-27. Edit freely: add possibilities, strike dead
ones. Nothing here restricts what may be tried.

Marks: **[Lean]** machine checked, **[proved]** by hand (some use a computed case),
**[checked]** by computer in a stated scope, **[guess]**. Exact statements and scopes are in
[`findings.md`](findings.md).

## The short answer so far

Growth from nothing is easy to get, and we know exactly what it takes. Growth is not
complexity: one small change to the rule keeps the explosion and makes every graph
checkable from names alone. What we cannot yet explain is in the longest self-avoiding
walks, which a random walker never takes. **[guess]** That is where the complexity is.

**Reference structure:** the [total unfolding](total-unfolding.md) of a single vertex holds
every walk of every history in one object.

## The argument

The rule: from a graph and a root, take every walk that stops at its first repeat (a walk
may stay put), and make one node for each pair (end, length). Then repeat on the result,
starting from a single vertex.

### 1. Nothing needs one nudge

From one vertex with no way to move, nothing happens. Letting a walk **stay** starts
everything **[Lean]**. It is needed only once: from a single edge the rule without stays is
still doubly exponential **[Lean]** ([`no-stay.md`](no-stay.md)).

### 2. Three things keep it going

| Ingredient | In the rule | Remove it and keep the others |
| --- | --- | --- |
| a **memory** | a walk stops at its first repeat | the graphs are infinite, of polynomial growth **[proved]** |
| a **meeting** | equal (end, length) are one node | trees with (3^(k−1)+1)/2 nodes **[Lean]** |
| a **way back** | edges have no direction | binomial trees, 2^(k−1) **[Lean]** |

With all of them, every history grows doubly exponentially **[Lean]**.

![G4 of the current rule, beside the graphs with one ingredient removed](../figures/plan/ingredients.svg)

This shows each is needed *given the others*, not that nothing else would do
([`ingredients.md`](ingredients.md)).

### 3. Explosive is not the same as complex

Change only what counts as the repeat: a **directed edge** instead of a vertex. Growth is still
doubly exponential, faster in fact, but the lengths of the walks to u are now every integer
from dist(u) to A − dist(u), where A counts directed edges and stays **[Lean]**. So along the
origin history "is this word a node of G_k?" takes time polynomial in the word, for a graph
doubly exponentially larger **[proved, audit running]** ([`memories.md`](memories.md)). It
is Euler's theorem doing the work, where the current rule faces Hamilton's problem.

So there are separate questions, and the rules answer them differently. What a walk
remembers is the knob; how fast the graphs grow and whether they can be checked are two
different readings.

![Rules placed by growth and by how they can be checked](../figures/plan/axes.svg)

A memory shared by all walks is enough to lose the explosion: it gives Pell numbers
**[proved]**.

### 4. For the current rule, the difficulty is in the longest walks

To build the next graph one needs the set D(u) of path lengths at every vertex. For an
arbitrary graph that step is NP-hard **[proved]** ([`shortcut.md`](shortcut.md)). On our own
graphs nothing is known either way. Two signs that D is irregular there:

- "No gaps in D(u)" holds up to G5 and fails in G6 **[Lean, `native_decide`]**
  ([`gap-free.md`](gap-free.md)).
- The nodes over u lie between a lower surface, the distance, which changes by exactly 1
  across each edge, and an upper one, the longest path, which jumps by up to 21 on one edge
  of G5 **[checked]** ([`geometry.md`](geometry.md)).

Nothing already built is disturbed: every earlier graph sits in every later one as a
retract, with the same distances **[Lean]**.

### 5. Chance does not find it

A walk that picks each step uniformly is a random function applied again and again. On
G_k it stops after at most 2^(k−1) + 1/2 steps on average, the logarithm of the size, while
paths of nearly the size of G_k exist **[proved]**. Along 0^ω its mean length still grows
without bound **[proved]** ([`walks.md`](walks.md)). So typical and extreme part ways:
the walks that build the next graph's far nodes are exponentially unlikely.

### 6. Whose clock?

Doubly exponential counts steps k. But a later graph can start before an earlier one is
finished: each layer needs only a known part of the one below. Counting one tick for each
step of a walk, at most 2^(t−1) nodes are built at tick t **[proved]**
([`causal.md`](causal.md)). The graphs are huge because they are **deep**, and their deep
parts are built late. In its own time this universe only doubles.

## Open questions, ranked by what they would teach

| Rank | Question | A yes or no would tell us | Start from |
| --- | --- | --- | --- |
| 1 | **Is there a shortcut for the current rule** along one history? | whether our rule is complex or only large | [`shortcut-histories.md`](shortcut-histories.md), [`window.md`](window.md) |
| 2 | **Does the repeated edge rule have one?** It sits between the solved rule and ours | which feature makes checking hard: direction, cycles, or visiting a vertex once | the T-join bound, [`memories.md`](memories.md) 3.4 |
| 3 | **Can a choice of roots compute?** First define what would count | hardness of the strongest kind | [`structure.md`](structure.md), [`literature.md`](literature.md) |
| 4 | **Is there a slow rule with no shortcut?** The empty cell above | whether growth and difficulty are fully independent | cut walks, [`cuts.md`](cuts.md) |
| 5 | **What does a typical place look like?** Does a random node's neighbourhood converge, and with what entropy? | whether the graphs are structured, noisy or repetitive up close | [`complexity.md`](complexity.md) 2 |
| 6 | **How much way back is needed?** Walking back only along edges of the last one generation doubles; two grow by about 3 per step | where explosion starts | [`causal.md`](causal.md) 5 |
| 7 | **Do histories leave a trace?** Is (G, r) recoverable from U(G, r), and is the origin fixed by every automorphism? | whether the past can be read off the present | [`memories.md`](memories.md) 5, [`geometry.md`](geometry.md) 7 |
| 8 | **The growth constant**: continuous in the history? largest? almost surely one value for random histories? | what a choice of root is worth | [`growth-constant.md`](growth-constant.md) |
| 9 | **What moves?** Depth moves one per step; nothing localised that persists has been found | whether there is anything like a particle | [`walks.md`](walks.md) 5 |

Worth finishing, though they teach less: gap-free from the origin (`Missing`,
[`gap-origin.md`](gap-origin.md)), the recursion of the 01^ω limit
([`limit.md`](limit.md)), a grammar with memory (hyperedge and vertex replacement are ruled
out, [`structure.md`](structure.md)), the symmetry generators
([`findings.md`](findings.md), section 5).

**Parked**, with nothing behind them yet: spacetime dimension, complex weights, graphon
limits, unfolding hypergraphs or matrices.

## Asked and answered (2026-12-27)

Max's questions that now have an answer.

| Question | Answer |
| --- | --- |
| Is the result independent of the order of building? | yes, nothing is ever removed; and each graph may lag the last by a fixed amount **[proved]** |
| What is an edge signature? | the edge's causal biography: which end caused which at each level; every pattern occurs **[proved]** |
| Lassos as one function applied again and again? | yes, exactly **[Lean]**; this gives the law of a random walk |
| Projection, rejection, reflection? | the copy of G is a retract **[Lean]**; delay is the rejection; the spectrum is symmetric but there is no depth reversal **[checked]** |
| Pairs of walks? | with one function they merge for good; meetings of independent walks are exactly the glued nodes **[proved]** |
| The repeat is an edge? | still doubly exponential **[Lean]** |
| Macro steps merging? | both towers are doubly exponential **[proved]** |
| Is it published? | the rule was not found; its closest relative is the reachability tree of a Petri net, whose global cut-off gives at most exponential growth ([`literature.md`](literature.md)) |

## Worth showing the world

1. **"Explosive is not complex."** One vertex, a stay, three ingredients, and two rules that
   differ in one word: one solved, one open. Every piece but the open one has a proof.
2. **"Large but invisible to chance"** (section 5).
3. An interactive page: choose a root and a memory, watch G_k grow.
4. The Lean library beside them.
