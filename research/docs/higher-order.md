# Higher-order rules

2026-12-27. Max's ideas: walks that use several histories at once, walks that step back to the
previous graph, constraints that see the whole history, and the difference between no repeat
and one repeat. First small cases; most of it is open. The other no-repeat rules are in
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

```mermaid
flowchart LR
  A["all G_k"] -->|"union by name"| H["H_k"]
  H -->|"walk it, any root"| W["more than H_(k+1)"]
```

## 2. Walks that step back

Join G_k to G_(k+1). One walk starts at the origin of G_k, may step up into G_(k+1) and back
down, and repeats no node of either. **The reading chosen:** a step between levels takes one
unit of time like any other, and joins v to either its copy (v, dist v) or every node over v.

```mermaid
flowchart LR
  r(("r in G_k")) -->|"walk"| x((x)) -->|"step up"| X(("node over x"))
  X -->|"walk in G_(k+1)"| Y(("node over y")) -->|"step down"| y(("y, unused"))
```

The upper level is a bridge over the walk's own trail: it can pass used vertices there and
come down beyond them.

| on G_k | alone | back and forth, copy | back and forth, all nodes |
| --- | --- | --- | --- |
| G3: (vertex, length) pairs, longest walk | 5, 2 | 21, 10 | 45, 14 |
| G4: the same | 25, 7 | ≥ 171, ≥ 35 | ≥ 161, ≥ 43 |

The G4 row hit the search budget. These walks give many more lengths, and so would a larger
next graph. A second reading, where depth inside G_(k+1) must also keep rising, is not tried.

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

## Open

- Is H_k the lattice with a simple list of missing edges? What is its size for large k?
- Does stepping back change the constant, or only the early sizes?
- The growth of "no column twice", and of the trail rules without repeats.

## Reproduce

From `research/`: `mojo run experiments/higher.mojo` (searches stop at 50,000,000 walk steps)
and `mojo run -I mojo -I experiments mojo/draw_higher.mojo`.
