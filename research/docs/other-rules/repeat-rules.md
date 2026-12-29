# Other repeat rules

2026-12-27. Max asked: what if edges never repeat, what if a history can also go backwards,
and what if the graphs merge so that walks can pass between them?

**What counts as the repeat in the graph walked decides a constant, and in one case gives a closed
formula, but not the growth class. Two things do change the class: one memory shared by all walks
(Pell numbers), and counting edges born at one node as the same edge (section 7). With that and
the vertex rule together, the always-origin history grows only as 2^k.**

![G3 under three memories](../../figures/memories/worlds.svg)

| A walk stops when | Sizes of G1, G2, … | log₂\|G_k\| / 2^k | How known |
| --- | --- | --- | --- |
| any walk has already gone on from its vertex | 1, 2, 5, 12, 29, 70, 169 (Pell) | → 0 | by hand |
| it repeats a vertex, or a birth node among its edges (section 7) | 1, 2, 5, 11, 23, 47, …, 3·2^(k−2) − 1 | → 0 | checked to G13 |
| it repeats a birth node among its edges (section 7) | 1, 3, 12, 73, 776, then at least 9600 | → 0 | by hand |
| it repeats a vertex (the current rule) | 1, 2, 5, 12, 59, 1189 | → c < 0.15 | [`path-lengths.md`](../paths/path-lengths.md) |
| it repeats an edge | 1, 3, 16, 369, then at least 562269 | → c < 0.731 | [`edge-rule.md`](../hardness/edge-rule.md) |
| it repeats a directed edge | 1, 3, 23, 2331, 55004715, 6.5·10¹⁶ | → c, c ≈ 0.97345 (proved: 0.95 < c < 1) | Lean, then exact counts |
| it repeats m vertices in a row, m = 3 | 1, 4, 104, 342459 | → c | by hand; sizes in [`memory-ladder.md`](memory-ladder.md) |
| never | 1, then infinite | | Lean |

Sizes are along the history that always roots at the origin.

## 1. The rules

A **memory** says which walks may go on. With D(u) the lengths of the walks that may go on at
u, every rule here is the same line as before: **ud — w(d+1) for d ∈ D(u), w = u or a
neighbour of u.** Only D changes.

A stay is an edge from a vertex to itself. So it can be used once at each vertex under
the repeated edge rule. Were stays free, a walk could wait for ever and G2 would be infinite.

| Memory | State of a walk | What counts as the repeat |
| --- | --- | --- |
| vertex (current) | last vertex | the state |
| edge (walks are **trails**) | last directed edge | the state, direction forgotten |
| directed edge | last two vertices | the state |
| window m | last m vertices | the state |

Each allows everything the one above allows, so the graphs sit inside each other
([`variants.md`](variants.md), monotonicity), and for every history
vertex ⊂ edge ⊂ directed edge = window 2 ⊂ window 3 ⊂ … ⊂ never stop.

**Line graphs.** A window of m is the vertex rule on the (m−1)-th
[line digraph](https://doi.org/10.1007/BF02854581) of G with a loop at each vertex: walk the
states, and end on the first repeated one. Nodes are still merged by (last vertex, length), so U does not
commute with taking line graphs. Merging by (state, length) instead would be a further rule.

A walk here may always **end on its first repeat**, as in the current rule. What changes
without that step is in [`higher-order.md`](../walks/higher-order.md), section 4.

## 2. Growth: the same for every fixed window

**Degrees stay small under every memory.** The neighbours of (w, d) are among the (u, d±1)
with u = w or a neighbour of w. So Δ(U(G)) ≤ 2 (Δ(G) + 1), and **Δ(G_k) ≤ 2^k − 2**: tiny
beside a size near 2^(2^k).

**Theorem.** Under a window of m, or the repeated edge rule, in every history,
log₂|G_k| / 2^k tends to a positive limit. So |G_(k+1)| = |G_k|^(2 ± o(1)).

*Proof.* Let n = |G_k|. Before its last step a walk under a window of m has not repeated a window, and there are at
most n (Δ+1)^(m−1) windows, so it has at most n·2^(k(m−1)) + m steps. Each vertex then has at
most that many lengths plus 2, so log₂|G_(k+1)| ≤ 2 log₂ n + k(m−1) + O(log m). Divided by
2^(k+1) this says that e_k = log₂|G_k| / 2^k rises by at most a summable amount at each step.
A sequence like that, bounded below, converges. Every self-avoiding path is allowed, so
Theorem E ([`ingredients.md`](../growth/ingredients.md)) gives |G_(518+j)| ≥ 2^(2^(j+1)), and the limit
is positive. Edge trails are inside window 2. ∎

The window may even grow with k, as long as Σ m_k k / 2^k is finite.

In Lean ([`Memories.lean`](../../lean/Unfolding/Memories.lean)): the two trail rules are
memories (`edgeTrails`, `arcTrails`), so `Remembered.grows` and Theorem E cover them. The
upper bound is not in Lean.

## 3. Repeated directed edge: solved

Let A = 2|E| + |V|, the number of directed edges, stays included.

![The lengths on one small graph, under three rules](../../figures/memories/lengths.svg)

**Theorem.** D(u) is every integer from dist(r, u) to A − dist(r, u).

*Proof.* **Short enough.** A walk used at most once each of the A edges. The unused ones have
one more way out than in at u, and one more way in than out at r. So they contain a way from
u to r, at least dist(r, u) long. So the walk has at most A − dist(r, u) edges.
**Every length occurs.** Start with a shortest path to u. At a vertex v that it visits,
splice in the unused stay (one step longer) or go to a neighbour w and back along two unused
directed edges (two steps longer). Splice the edges off the path one by one, each touching
what is there already: all can be reached because G is connected. Add one stay first and
keep it or not to fix the parity, and add the other stays at the end. This reaches every
length up to A − dist(r, u). ∎

Both directions are Lean, for every finite connected graph and every root
([`Trails.lean`](../../lean/Unfolding/Trails.lean), `arcLengths_iff`).

```mermaid
flowchart LR
  P["shortest path r → u<br/>dist steps"] -->|"+1: splice a stay"| Q["dist + 1"]
  P -->|"+2: splice there and back"| R["dist + 2"]
  R --> S["… up to A − dist"]
  Q --> S
```

So **the longest walk needs no search**, where the longest path is NP-hard. This is
[Euler's theorem](https://en.wikipedia.org/wiki/Eulerian_path) at work: with both directions
of every edge available, the graph is Eulerian.

### 3.1 The history from distances

Along the always-origin history dist is the depth, the last letter. So with a = last letter of x, and
A_k the number for G_k:

| x | letters that may follow |
| --- | --- |
| all zeros (the root) | 0 … A_k + 1 |
| any other | a … A_k + 2 − a |

This is a succession rule with **one unknown number per level**. It reads D from the name,
like the tame variants of [`notation.md`](../rule/notation.md), and still grows doubly exponentially,
because the number does.

```mermaid
flowchart LR
  S["sums over G_k<br/>of dist and degree"] -->|"one sum per letter"| T["sums over G_(k+1),<br/>one order lower"]
  T --> A["A_(k+1) = 2|E| + |V|"]
  A --> W["which words are nodes of G_(k+2)"]
```

### 3.2 Sizes without graphs

Let a = dist(v), and let (a choose j) be the binomial coefficient. Put

N_j = Σ_v (a choose j), M_j = Σ_v (a choose j)(deg v + 1),

so |G_k| = N_0 and A_k = M_0. Writing each node of G_(k+1) as a vertex and a length, and each
edge as u, a length in D(u) and a neighbour, gives

- N′_j = Σ_v [(A+3−a choose j+1) − (a choose j+1)] − (A+2 choose j),
- M′_j = N′_j + Σ_v (deg v + 1) [(A+1−a choose j+1) + (A+2−a choose j+1) − 2 (a choose j+1) − (a choose j)].

(A−a+c choose m) is an integer combination of the (a choose l) with l ≤ m, so the right
sides are sums N_0 … N_(j+1), M_0 … M_(j+1). Degrees enter only linearly, because each edge
is counted once from u.

**No finite list of sums closes.** Each step adds up over a range of lengths, which raises the
order by one. But the list is small: G_k needs orders below k at G1, below k−1 at G2, and so
on. So |G_k| and |E_k| come from O(k²) numbers of O(2^k) bits, in time polynomial in
log |G_k|. [`arc_sizes.mojo`](../../experiments/arc_sizes.mojo) reaches G16 in seconds; |G_16|
has 19200 digits. It agrees with the graphs built up to G4.

| k | 6 | 8 | 10 | 12 | 14 | 16 |
| --- | --- | --- | --- | --- | --- | --- |
| log₂(2\|E_k\|) / 2^k | 0.95713 | 0.96950 | 0.97247 | 0.97321 | 0.97339 | 0.97344 |

**The constant is between 0.95 and 1** (proved). From G4 on |E_(k+1)| ≥ 2 |E_k|²: by section
3.1, |E_(k+1)| ≥ A_k (A_k − 2 A_(k−1) − 1), since no dist in G_k exceeds A_(k−1) + 1, and
|E_k| ≥ 2 A_(k−1) + 1 by induction. Also |E_(k+1)| ≤ A_k² ≤ (3 |E_k| + 1)². So
log₂(2|E_k|)/2^k rises and log₂(10|E_k|)/2^k falls. The nodes have the same limit, since
|G_(k+1)| ≥ |G_k| |E_k| from k = 4 on, and |G_(k+1)| ≤ |E_(k+1)| + 1. The current rule has
c < 0.15.

### 3.3 A shortcut for membership

**Theorem.** "Is this word a node of G_k?" takes time polynomial in the number of bits of
the word.

*Proof.* The word 0 d_2 … d_k is a node when each letter lies in the range of 3.1 after the
one before. The lower end needs no number. For the upper end, A_j ≥ 2^(0.89·2^j) from j = 4,
and the letter before is at most about A_(j−1), far below A_j / 2. So a letter with fewer
than 0.89·2^j − 1 bits passes without computing A_j. At the other levels 2^j is at most
about the size of the word, and 3.2 gives their A_j in time polynomial in 2^j. ∎

A word of k small letters is checked in time polynomial in k, about a graph with 2^(c·2^k)
nodes. Edges are as easy. Two nodes xd and y(d+1) are joined when d ∈ D(x), so
d ≤ A_j − dist(x), and x = y or x and y are joined, which is the same question one level
down. This is the
[shortcut](../hardness/shortcut.md) that is unknown for the current rule. It is for the always-origin history;
other roots need distances that are not written in the name.

### 3.4 Where the argument breaks

Under each rule a walk is a connected set of edges with a condition at each vertex. What
differs is the smallest closed piece that can be added to a walk.

| What counts as the repeat | Pieces that can be added | D(u) | Longest walk |
| --- | --- | --- | --- |
| directed edge | a stay (1 step), there and back (2), at any visited vertex | an interval | A − dist(r, u) |
| edge | a stay, or an unused cycle of G | can have holes: a 4-cycle misses 2 and 3 at the root | NP-hard in general |
| vertex | none: a piece through a visited vertex visits it again | holes | NP-hard in general |
| m = 3 or 4 vertices in a row | exchanges at a shared run of m − 2 ([`memory-ladder.md`](memory-ladder.md)) | at m = 3, an interval wherever checked | a min-cost flow |

**Edges, without direction.** The unused edges must give each vertex the right parity, so they
form a [T-join](https://en.wikipedia.org/wiki/T-join), with T the odd vertices changed at r
and u. So a walk has at most |E| + |V| − t steps, t the size of a smallest T-join, which
matching finds in polynomial time. (How far that goes is in [`edge-rule.md`](../hardness/edge-rule.md).) But the used edges must also be connected, and usually
removing the join disconnects them: the bound is not reached at 1187 of 2183 ends on small
graphs, and at 18 of 20 on G1 to G3 of the edge history
([`edge_lengths.mojo`](../../experiments/edge_lengths.mojo)). With directions, removing one
shortest way back never disconnects, since each of its edges keeps its other direction.

**Vertices.** A path is a connected set with at most two edges at each vertex. The degree
condition alone is matching again. But two pieces that share a vertex cannot be joined,
which is exactly what the proof above does at every step.

From m = 3 the line digraphs are unbalanced, yet the longest walk is still a flow
([`memory-ladder.md`](memory-ladder.md)).

So the rules keep the same growth class while the difficulty changes: **explosive does not
mean unpredictable.** Whether the edge rule has a shortcut on its own histories is open ([`edge-rule.md`](../hardness/edge-rule.md)).

### 3.5 How the rules match

![A longest walk under each rule](../../figures/memories/walks.svg)

Each rule allows the walks of the one before, so the three graphs sit inside each other and
can be drawn on one set of nodes (monotonicity, Lean).

![U of a square under three rules](../../figures/memories/square.svg)

**A path, stretched** (proved). Along a path of ℓ edges, each of its ℓ + 1 vertices still has
its stay unused. So every ℓ in D(u) under the vertex rule puts all of ℓ … 2ℓ + 1 into D(u)
under both trail rules.

**On a cycle all three are explicit** (proved; checked on C₃ to C₇). Let u be a ≤ n/2 steps
from r, so the other way round has n − a.

| Rule | D(u), u ≠ r | D(r) |
| --- | --- | --- |
| vertex | {a, n − a} | {0} |
| edge | [a, 2a + 1] ∪ [n − a, 2(n − a) + 1] | {0, 1} ∪ [n, 2n] |
| directed edge | [a, 3n − a] | [0, 3n] |

For edges, the edges used must be odd exactly at r and u, so they are one of the two ways
round (or, for u = r, nothing or the whole cycle), plus any of the stays along it. So on a
cycle the edge rule is **exactly** the vertex rule's two paths, each stretched. The directed
rule fills the space between and beyond.

```mermaid
flowchart LR
  V["vertex: a and n − a"] -->|"add stays: ℓ to 2ℓ+1"| E["edge: two intervals"]
  E -->|"add there-and-back"| D["directed: one interval a to 3n − a"]
```

## 4. One memory for all walks: Pell numbers

Now a walk stops when **any** walk has already gone on from its vertex, as in the
[cut-offs of Petri net unfoldings](https://doi.org/10.1023/A:1014746130920). Only shortest
walks go on: D(u) = {dist(u)}. This rule forbids some paths, so Theorem E does not apply.

**Theorem.** |G_(k+1)| = 2|G_k| + |G_(k−1)| along the always-origin history: 1, 2, 5, 12, 29, 70,
[Pell numbers](https://oeis.org/A000129), growth (1 + √2)^k.

*Proof.* A vertex w gets the lengths 1 + dist(u) for u = w or a neighbour: dist(w) and
dist(w) + 1, and also dist(w) + 2 when w has a farther neighbour. The root gets 0, 1 and,
if it has a neighbour, 2. So |U(G)| = 2|G| + the number of vertices with a farther neighbour.
In U(G) those are the nodes (u, dist u), one for each vertex of G. ∎

It agrees with the current rule up to G4 (1, 2, 5, 12), and parts from it at G5: 29 against 59.

## 5. Going backwards

A backward step of a history needs an inverse of U. With the vertex names kept it is easy:
project. Without names the question is whether two rooted graphs can unfold to the same
graph. **None do among the 481 connected rooted graphs on at most 6 vertices** (vertex rule),
or the 74 on at most 5 (edge trails). This extends the earlier check of the two-coloured graphs
up to 7 vertices ([`findings.md`](../findings.md)) to odd cycles and to trails. Checked, not proved.

If U is injective, stepping back only undoes the last root, and a history that moves both ways
is a walk on the tree of histories. Walks that go back **inside** the graphs are the next
section.

## 6. Merged steps

Keep the old graphs, join each to its unfolding, and unfold the whole tower, rooted at the
origin of the newest level. H1 is one vertex.

![Two ways to join a graph to its unfolding](../../figures/memories/towers.svg)

| Join | Each old vertex v meets | Known as | Sizes H1, H2, … |
| --- | --- | --- | --- |
| glue the copy onto G | the same vertex | nothing new: the result is the newest graph, and the union is the limit | |
| edge to the copy | (v, dist v) | [mapping telescope](https://ncatlab.org/nlab/show/mapping+telescope) along the embedding | 1, 3, 10, 68 |
| edge to every node over v | the fibre of π | [mapping cylinder](https://ncatlab.org/nlab/show/mapping+cylinder) along the projection | 1, 3, 13, 173 |

**Both towers are doubly exponential** (by hand). The newest level of H_(k+1) is U(H_k, r),
which contains U(N, r) for the newest level N of H_k. So the newest levels satisfy Theorem E.
Above, |H_(k+1)| ≤ |H_k| (|H_k| + 2) as for any memory of this kind. ∎

Walking between levels already lengthens the longest path: on the third graph it is 6 (copy)
or 12 (projection), against 2 on G3.

## 7. Edges counted by birth node

Max, 2026-12-28: what if edges with the same birth node are considered the same?

The **birth node** of an edge is the node whose stay made it: a stay at u is born at u, and every
other edge of U(G, r) is born where the edge of G under it was. A walk ends before the first step
whose birth node it has used. (This counts edges. Counting nodes by birth node is another rule:
[`lattice.md`](../rule/lattice.md).) This replaces the vertex rule, so a walk may come back to a vertex
along edges born elsewhere. With birth nodes as colours, the walks are **rainbow walks**.

![A longest walk on G3 alternates stays and new birth nodes](../../figures/memories/birth.svg)

**Bound (by hand).** Let B_k be the number of birth nodes on the edges of G_k.

- A walk on G_k uses at most B_k edges, so it visits at most B_k + 1 vertices, and stays at most
  once at each. So it has **at most 2 B_k + 1 steps**.
- Hence |G_(k+1)| ≤ |G_k| (2 B_k + 3).
- A new birth node is a node of G_k that was stayed on, so B_(k+1) ≤ B_k + |G_k|, and
  B_k ≤ |G_1| + … + |G_(k-1)|.

So log |G_(k+1)| ≤ log |G_k| + log |G_(k-1)| + O(log k). The logarithm grows at most like the
Fibonacci numbers, φ^k with φ = 1.618…, and **log₂|G_k| / 2^k → 0**. The vertex rule's limit is
positive (Theorem D), so it overtakes this rule, although it starts far behind it.

**Both at once.** Max's aim is to strip away whatever logically repeats: a walk ends on its first
repeated vertex **or** birth node. A stay repeats its vertex, so the walks that go on are the
[rainbow paths](https://en.wikipedia.org/wiki/Rainbow_coloring). The bound above still holds, and
the computer finds far less, along the always-origin history to G13:

| | G1 | G2 | G3 | G4 | G5 | G6 | G_k |
| --- | --- | --- | --- | --- | --- | --- | --- |
| nodes | 1 | 2 | 5 | 11 | 23 | 47 | 3·2^(k−2) − 1 (k ≥ 2) |
| edges | 0 | 1 | 4 | 11 | 26 | 57 | 2^k − k − 1 |
| longest path | 0 | 1 | 2 | 3 | 4 | 5 | k − 1 |

Exactly 2^(k−1) nodes of G_k have a path to them, each of one length only; the rest are dead ends.
So neither rule alone removes the explosive growth, and the two together appear to (conjectured for
all k). Other choices of root give other sizes and longer paths.

The memory of a walk is here about the graphs before the one it is on: it may spend each earlier
node once.

| | G1 | G2 | G3 | G4 | G5 | G6 |
| --- | --- | --- | --- | --- | --- | --- |
| nodes | 1 | 3 | 12 | 73 | 776 | ≥ 9600 |
| edges | 0 | 2 | 13 | 102 | 1412 | ≥ 23022 |
| birth nodes B_k | 0 | 1 | 3 | 8 | 29 | |
| longest walk | 1 | 3 | 7 | 15 | ≥ 31 | |

Always-origin history, checked by computer; G6 is where the search stopped. The longest walks on
G1 to G4 are 2^k - 1, and meet the bound 2 B_k + 1 on G1 to G3.

## 8. Once per pattern (noted, not explored)

Max's idea, 2026-12-29: **"the same walk can never contain the same pattern twice"**, a
"pattern matching trimming of the unconstrained lattice". Start with [0]. [0][0] is allowed,
"since the identity function hasn't been used yet", and its next graph has nodes [0,1] and
[0,2]. There [0,1][0,1] is the identity again, so it is not allowed; [0,1][0,2][0,1] is, since
an involution is unused. The merge of the allowed walks is the new graph.

Our reading, not confirmed: the pattern of a lasso is its word up to renaming, the
[p-match class](https://doi.org/10.1007/978-1-4939-2864-4_282) of pattern matching. A
lasso's pattern is then just (tail length, loop length). Each walk keeps the patterns it has
spent, takes one lasso with an unspent pattern on each graph and jumps.

Max is considering both answers to whether abb, as in [0,1][0,2][0,2], is allowed:

| Reading | abb after aa | G3 from a = [0,1] | What a walk spends (by hand) |
| --- | --- | --- | --- |
| whole pattern | allowed, a new pattern | a, ab, aba, abb: 4 nodes, 3 edges | each (tail, loop) once |
| patterns inside too | barred, bb is aa again | a, ab, aba: a path of 3 nodes | each loop length once |

In both, G2 is one edge. The last entry of the table holds because every lasso with loop
length l ends in the pure cycle of length l. A first run of the whole-pattern reading gave
G4 with 8 nodes and 8 edges, and four different G5 of 25 to 27 nodes; the script was not kept,
so treat these numbers as unchecked.

## Open

- Once per pattern (section 8): settle the reading, then recompute. Does it grow explosively?
- Both rules: prove the formulas, and bound the other histories.
- The edge-birth rule (section 7): a lower bound on the growth. Is it doubly exponential with base φ? Are the
  longest walks 2^k - 1 for longer? Which other histories behave like this?
- Is U injective on rooted graphs?
- The constant for edge trails, and whether their own histories have a shortcut
  ([`edge-rule.md`](../hardness/edge-rule.md)). The longest
  trail is NP-hard in general (in a cubic graph a closed trail is a cycle).
- Does a tower with the projection join have a larger constant than the current rule?
- A window of 3 or more: the longest walk is a flow, but there is no formula along the history
  ([`memory-ladder.md`](memory-ladder.md)).

## Reproduce

From `research/`: `mojo run -I mojo experiments/memories.mojo` (searches stop at 100,000,000
walk steps, histories at 3000 vertices),
`mojo run -I mojo -I experiments experiments/arc_sizes.mojo`,
`mojo run -I mojo -I experiments experiments/edge_lengths.mojo` and
`mojo run -I mojo -I experiments mojo/draw_memories.mojo`. `lake build` in `lean/`.
