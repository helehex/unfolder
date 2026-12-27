# Higher-order rules

2026-12-27. Max's ideas: walks that use several histories at once, walks that step back to the
previous graph, constraints that see the whole history, and the difference between no repeat
and one repeat. Max had considered these rules before and came up with them independently.
First small cases; most of it is open. The other no-repeat rules are in
[`memories.md`](memories.md).

## 1. The union over histories

A node is a depth word, so graphs from different root choices share nodes. Let **H_k** be the
union of G_k over all histories (nodes and edges by name).

![G3 from both roots of G2, and their union](../figures/higher/union.svg)

| k | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- |
| different G_k, by name | 1 | 2 | 10 | 126 |
| largest one: nodes, edges | 2, 1 | 5, 4 | 13, 13 | 60, 79 |
| H_k: nodes, edges | 2, 1 | 6, 8 | 30, 76 | 278, 1288 |
| edges its columns allow | 1 | 8 | 88 | 1506 |

A column is the set of words with the same prefix. "Allowed" means depths one apart in equal
or joined columns. Checked for every root choice up to k = 5; no column of H_k has a hole.

**So the union nearly fills the lattice:** H_3 is complete, H_4 has 76 of 88 edges, H_5 86%.

**Walking the union** (proved, by monotonicity): H_k sits inside the union of U(H_(k−1), r)
over all r, since each G_(k−1) sits inside H_(k−1). The inclusion is strict: at k = 4 walking
H_3 gives 36 nodes and 100 edges against 30 and 76. Walks that change history between steps
reach words that no single history has.

### On the causal clock

Max's refinement: a node of depth d is built at tick d + c_k, where c_1 = 0 and
c_(k+1) = c_k + (depth of the root) + 1 ([`causal.md`](causal.md), section 2). Merge by
ticks in place of depths. Names can be read two ways: shift every letter of a word, or only
the last and keep the older letters as depths.

| nodes; edges of those allowed | k = 3 | k = 4 | k = 5 |
| --- | --- | --- | --- |
| no shift (above) | 6; 8 of 8 | 30; 76 of 88 | 278; 1288 of 1506 |
| every letter shifted | 7; 6 of 10 | 39; 48 of 90 | 386; 631 of 1250 |
| last letter shifted | 7; 6 of 10 | 37; 62 of 115 | 332; 1105 of 1915 |

**The shift fills the lattice less, not more** (checked to k = 5). Histories that shared a
name at different times come apart, so the merge is larger and sparser, and no single G_k
holds it: the largest have 5, 13 and 60 nodes.

```mermaid
flowchart LR
  A["all G_k"] -->|"union by name"| H["H_k"]
  H -->|"walk it, any root"| W["more than H_(k+1)"]
```

## 2. Walks that step back

Join G_k to G_(k+1). One walk starts at the origin of G_k, may step up into G_(k+1) and back
down, and repeats no node of either.
Two choices are which nodes a step between levels joins (v with its copy (v, dist v), or with
every node over v) and whether that step takes a unit of time. A third is what the depth in
G_(k+1) may do:

- **any depth**: no condition;
- **never falls**: over all visits, no node shallower than one already stood on;
- **is the time**: (v, d) may be stood on only at time d.

```mermaid
flowchart LR
  r(("r in G_k")) -->|"walk"| x((x)) -->|"step up"| X(("node over x"))
  X -->|"walk in G_(k+1)"| Y(("node over y")) -->|"step down"| y(("y, unused"))
```

The upper level is a bridge over the walk's own trail: it can pass used vertices there and
come down beyond them.

Each variant is a rule of its own: the new D(u), times at which a walk stands on u in G_k,
gives the edges ud — w(d+1) of G_(k+1) by the usual line. Sizes from G1:

| Depth above | Step between levels | join the copy | join every node over v |
| --- | --- | --- | --- |
| any | costs 1 | 1, 2, 8, 48, ≥ 586 | 1, 2, 12, 67, ≥ 293 |
| any | free | 1, 2, 5, 39, ≥ 386 | 1, 2, 9, 166 |
| never falls | costs 1 | 1, 2, 8, 28, 561 | 1, 2, 10, 34, ≥ 402 |
| never falls | free | 1, 2, 5, 19, 235 | 1, 2, 7, 42, ≥ 790 |
| is the time | costs 1 | 1, 2, 5, 12, 59, 1189 | 1, 2, 5, 12, 59, 1189 |
| is the time | free | 1, 2, 5, 19, 195 | 1, 2, 7, 42, ≥ 833 |
| (no step back) | | 1, 2, 5, 12, 59, 1189 | |

≥ marks a search that hit its budget.

![three walks that step between G3 and G4](../figures/higher/step_back.svg)

### When the step back is never used

**Theorem** (by hand). If the depth is the time and the step between levels costs 1, no walk
comes back down. So D(u) is that of walks in G alone, and the rule **is** the current one:
identical graphs, at every step of every history, for either join.

*Proof.* A walk that has not switched is a path of G, so at v at time t it has t ∈ D(v). G is
bipartite (in a history, by depth parity) and a path takes no stay, so every length in D(v)
has the parity of t, and t+1 ∉ D(v). Stepping up lands on (v, t+1). The clock then allows only
a neighbour of depth t+2, that is a child of (v, t+1), and there is none because
t+1 ∉ D(v). The walk cannot move in G_(k+1), and the only way down is v, already used. ∎

A free step lands on (v, t) instead, where t ∈ D(v), so it has children and walks do return.
The cost of 1 acts like a stay: it flips the parity onto a dead node. The argument needs G
bipartite. `step_back.mojo` also finds D equal vertex by vertex on G1 to G5.

**Growth** (proved by hand). Every variant allows the walks that stay in G_k, so Theorem E
([`ingredients.md`](ingredients.md)) makes all of them at least doubly exponential. Let
n = |G_k|.

| Depth above | Longest walk | So |
| --- | --- | --- |
| never falls, or is the time | O(n) | \|G_(k+1)\| = O(n²): log₂\|G_k\| / 2^k has a positive limit, as for the current rule |
| any | at most the tower's size, about n² | \|G_(k+1)\| = O(n³): the exponent lies between 2 and 3, **open** |

For "never falls": every step above goes deeper, except the first after coming up again, and
there are at most n visits and at most n depths. For "is the time": a walk is above only
until time n, and then has at most n vertices left below.

Two more readings add nothing. A door only at the root cannot be used to come back, since the
root is used. If both levels share one memory of vertices and the step is free, the walk
projects to a path of G_k, so this is the current rule.

## 3. Constraints that see the whole history

**In time: no depth twice.** A walk may not stand on two nodes of the same depth. Every edge
changes the depth by one, so from the origin the walk only goes down, and D(u) = {dist u}.
This is the one shared memory of [`memories.md`](memories.md), section 4: **Pell numbers**
(proved).

**In space: no column twice.** A walk that leaves a column (a vertex of G_(k−1)) may not come
back to it. Along the origin history the sizes are 1, 2, 5, 11, 24, 89, 524, against 1, 2, 5,
12, 59, 1189. It forbids some self-avoiding paths, so Theorem E says nothing and the growth
class is open.

## 4. No repeat, or one repeat

The current rule keeps every walk that has not repeated, **and** lets it end on its first
repeat. Without that last step only walks that could go on are merged: an edge ud — w(d+1)
needs a walk to u that goes on to w.

| May not repeat | may end on one repeat | no repeat at all |
| --- | --- | --- |
| vertex (current) | 1, 2, 5, 12, 59, 1189 | 1, 1, 1, … |
| edge | 1, 3, 16, 369, ≥ 20543 | 1, 2, 5, 30, ≥ 545 |
| directed edge | 1, 3, 23, ≥ 1317 | 1, 2, 8, ≥ 196 |

**Without the repeat, nothing grows from one vertex under the vertex rule** (proved): a path
cannot take a stay, so G2 is one vertex again. More generally U of a tree is that tree. Under
the trail rules a stay is an edge used for the first time, so they still start.

In [`memories.md`](memories.md), statements about **D(u)** (the interval theorem and the word
test's ranges) concern walks that may go on, and hold in both columns. Statements about
**graph sizes**, growth and the Pell numbers are for the left column.

## 5. A higher-order rule on granular walks

Max's rule. A **granular walk** crosses levels and counts its own steps. A node of the result is
(name)n: a node of either level, reached after n steps. Max's two walks on the point, G1, and
its unfolding G2, with nodes 00 and 01 (arrows point into the higher level, or along the walk):

    (0)0 → (00)1 ← (0)2
    (0)0 → (00)1 → (01)2 ← (0)3

Their union has 5 nodes. It is the tree of G3, rooted on a leaf.

**The rule H(G, r)**, as read from these two walks: step from r up to its copy in U(G, r), walk a
path there, and step down to the vertex under its end. Take the union. There are no stays, and
the walk ends when it comes down. So H is the paths of U(G, r) merged by (end, length), one edge
up from the root, and below each (x)n a node (v)(n+1), v the vertex under x.

**Notation.** An ordinary step appends a depth to a name: vertex w at depth d is w·d (the words
00, 01 are 0·0, 0·1). A higher-order step wraps the name and appends the step count: (w)n. The
brackets count the higher-order steps in a name, as in ((00)1·2)3: on the graph of one step,
the ordinary node (00)1·2, reached after 3 steps of the next granular walk.

![two steps of the higher-order rule from a point](../figures/higher/granular.svg)

**Iterating from a point** (checked): 1, 5, 40 nodes; the fourth graph is past 50,000,000 walks.

**H(G, r) contains U(G, r)** (by hand), so every history of H is at least doubly exponential
(Theorem E). Send the node v·d of U(G, r) to (v·d)(d+1). The walk that made it, x_0 … x_d = v,
gives the path x_0·0, …, x_d·d in U(G, r), and each edge v·d — w·(d+1) extends that path.

### Testing the reading

Written out walk by walk, H agrees with the formula above on inputs of 1, 2 and 5 nodes, and
contains U(G) there (checked). On the edge there are five walks, few enough to check by hand:

![the five walks on the edge and their union](../figures/higher/granular_walks.svg)

Choices that Max's two walks do not settle:

![three readings from a point](../figures/higher/granular_choices.svg)

A fourth does not show on a point or an edge: a walk that steps down onto a node it has not
visited may either stop (above) or carry on below. From the 5-node tree this gives 40 or 52
nodes (checked).

## 6. Walks that jump up

A label is a list, and in this section **each number is a time**: the step of the walk at which
that much of the label was reached. A walk runs along its graph G without repeating a node. When
it would repeat one, by staying or by stepping back, it jumps instead **from the node u where it
stands** to [u, t], the root of U(G, u), where t is its own step count. There, node (v, d) of
U(G, u) is labelled [v, t + d].

    [0] → [0, 1] → [0, 2] → [0, 2, 3] → [0, 2, 4] → …

So [0, 1, 2] can follow [0, 1] at once, but [0, 2, 3] comes only after [0, 2]. Every step,
along a graph or jumping up, takes one tick: drawn with time downwards, it goes one row down.

In the drawings an arrow points the way the edge was born (the first entry that differs
increases), so some point back up in time, and it carries its signature: the change, `0`, `+`
or `−`, of each entry after the first ([`causal.md`](causal.md), section 4). A jump keeps the
old entries and adds one, written `+`.

**The union of all these walks, merged by label**, has 1, 2, 7, 39 nodes at label lengths 1 to 4
(checked), with 0, 1, 6, 48 arrows inside each length. Every node can jump, so none is dead.

![walks that jump up, to label length 3](../figures/higher/jumps.svg)

![the same to label length 4](../figures/higher/jumps4.svg)

**It is the union over histories on the causal clock** (section 1, every letter shifted): a
jump from u starts U(G, u) one step after u, which is the clock's c_(k+1) = t(u) + 1. The node
and edge counts agree with that table, computed separately.

## Open

- Is H_k the lattice with a simple list of missing edges? What is its size for large k?
- With any depth above, does stepping back raise the exponent above 2? And what are the
  constants of the other variants?
- The growth of "no column twice", and of the trail rules without repeats.

## Reproduce

From `research/`: `mojo run experiments/higher.mojo` (searches stop at 50,000,000 walk steps),
`mojo run -I mojo -I experiments experiments/step_back.mojo` (20,000,000), `mojo run -I mojo -I experiments mojo/draw_higher.mojo`
`mojo run -I mojo -I experiments mojo/draw_step_back.mojo`,
`mojo run -I mojo -I experiments experiments/granular.mojo` and `mojo run -I mojo -I experiments mojo/draw_granular.mojo`,
`mojo run -I mojo -I experiments mojo/draw_granular_walks.mojo`,
`mojo run -I mojo mojo/draw_jumps.mojo`.
