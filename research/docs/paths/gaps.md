# Gaps in path lengths

**Settled:** gap-free is false in general, first in G6. **Open:** whether it holds from the
origin; it would follow from one single-step statement, `Missing`.

## The gap-free conjecture is false

2026-12-26. **Conjecture** (now refuted): in every graph of every history, from every root r,
the path lengths from r to each vertex are {e, e+2, …, ℓ} with none missing.

**It fails first in G6**, already in the history 0^ω (with a root other than the origin).
Checked in Lean, using `native_decide` (section 6):
[`../lean/Unfolding/Gap.lean`](../../lean/Unfolding/Gap.lean).

### 1. What a gap needs: an edge on a cycle but on no square

Every graph in a history is two-coloured. Take an edge u–v on some cycle, and let L be the
length of the shortest cycle through it. Root at u. The paths to v are the edge itself
(length 1) and paths that avoid it, each of which closes a cycle with it. So lengths are
odd, the next one after 1 is at least L − 1, and one exists. **If L ≥ 6, then 3 is
missing.** Here L = 4 is a square.

So gap-free from every root forces every edge on a cycle to lie on a square. That takes one
breadth-first search per edge to test. It is necessary, not sufficient.

### 2. Unfolding does not preserve gap-freeness

The smallest example is the **domino** (2 × 3 grid), unfolded about the middle of a long
side. The domino is gap-free from every root. U of it has 32 nodes and is not.

![The domino and its unfolding: one edge whose shortest way round has five steps](../../figures/gap/domino.svg)

Write (v, d) for the node over vertex v at depth d. Take s = (3, 4) and t = (0, 5).

- s and t are joined, because 4 is in D(3) = {2, 4} and 0 is next to 3.
- Suppose a path s → t of length 3 avoids that edge. Its last step comes from another
  neighbour of t: (0, 6) and (3, 6) are leaves, so it comes from (1, 6).
- (1, 6) has only one other neighbour, (2, 5). So s would be joined to (2, 5), but vertices
  3 and 2 are not adjacent in the domino. There is no such path.
- The shortest detour is (3, 4), (4, 3), (5, 4), (2, 5), (1, 6), (0, 5), of length 5. ∎

No connected two-coloured gap-free graph on at most 5 vertices has a gap in its unfolding
(all roots, all paths), and on 6 vertices the domino is the only one that does.
The old 2649 random tests on up to 8 vertices missed it.

### 3. The conjecture itself fails in G6

In G6 of 0^ω let b and t be the nodes with depth words 0,1,2,3,3,23 and 0,1,2,2,4,24.
They are joined by an edge whose shortest cycle has length 8. So from the root b,
D(t) = {1, 7, …}: **3 and 5 are missing.**

![The edge b–t in G6, the seven-step way round, and every other edge at b or t](../../figures/gap/g6-gap.svg)

Arrows are left out because paths ignore direction. Columns are vertices of G5 in colex
order; only the nodes that matter are drawn.

A likely reason, not a proof: these nodes are deep (depth 23 and 24, where the deepest is
25). A square through a lifted edge needs a vertex of G5 with long enough paths on both
sides of it (the diamond rule), and at these depths few vertices have them.

### 4. How common it is

| | graphs | with an edge on a cycle but on no square |
| --- | --- | --- |
| G2 … G5 | 1, 1, 4, 39 | none |
| G6 | 1412 | 595 (shortest cycle 6 in 382 of them, up to 8 in 213) |

G6 of 0^ω and of (01)^ω have two such edges each; G6 of 01^ω has none.
Reproduce with `mojo run -I mojo mojo/check_gaps.mojo` from `research/` (about 15 s).
G1 … G5 were already checked exhaustively to be gap-free, so **G6 is the first level with a
gap**.

### 5. What falls and what survives

| Statement | Status |
| --- | --- |
| Gap-free in every graph of every history, from every root | **false** (G6) |
| U preserves gap-freeness | **false** (domino) |
| Letter rule for an arbitrary root | **false**: in U(G6, b) of 0^ω the node (t, 4) does not exist, though t has paths of lengths 1 and 7 (Lean: `letter_rule_fails`) |
| Gap-free from every root in G1 … G5 | true (exhaustive) |
| Gap-free **from the origin** along 0^ω | open in general; **true in G1 … G6** (G6 certified, [`path-lengths.md`](path-lengths.md)) |
| Letter rule along 0^ω (roots are origins) | open, follows from the line above for each k |
| Growth theorems, symmetry results, limit of 01^ω | unaffected: none used the conjecture |

The counterexample leaves the origin version alone: b is a deep node, and the history 0^ω
never roots there. Every path from the origin to b has length at least 23, and the short-cycle
test says nothing about which lengths occur.

### 6. What is trusted

`Gap.lean` defines a finite computed unfolding and **proves** that it models `Graph.unfold`
(`Models.grow`) and that its depth-first search finds exactly the paths (`search_spec`).
The last step, evaluating them on G6, uses `native_decide`, so it also trusts the Lean
compiler. Separately, `check_gaps.mojo` finds, from the node 0,1,2,3,4,25 to t (another gap, not
along an edge), one path of length 3, 82 of length 9 and none of length 5 or 7.

The Lean statements say that *some* rooted sixth graph has such an edge. That it is the
always-0 history is visible in the proof, not in the statement.

**Without `native_decide` (not done).** Only the sets D on G5 need an exhaustive search:
548,759 paths from the origin over 59 vertices, from which G6 is built. The missing lengths
are negative facts, so the search has to be complete. In an experiment with a bitmask search
under `decide +kernel`, 13,171 paths took about 16 s and 2 GB, 46,805 paths about 30 s and
4.5 GB, and the whole search ran out of memory. Splitting it into some 100 to 200 subtree
lemmas of a few thousand paths each looks feasible, at an estimated 10 to 20 minutes of
kernel time. It also needs a lemma joining the pieces, and a local argument about the
neighbours of one edge in place of building all of G6.

### 7. Open

- Does every history keep a gap in every later graph? The copy of G6 in G7 gets new paths.
- Is every G_k gap-free from its origin? It rests on one statement ([`gaps.md`](gaps.md)).
- Which edges of U(G, r) lie on a square? A description would say where gaps can occur.

## Gap-free from the origin

2026-12-26. [Gap-freeness at every root is false](gaps.md). What about the root a
history actually uses?

**Question.** In 0^ω the next root is the origin; in 01^ω it is the stay leaf on the origin.
From that root, do the path lengths to each vertex have no gaps?

**Still open.** It now rests on one statement about a single unfolding step.

| Statement | Status |
| --- | --- |
| The origin of an unfolding is never split: its neighbours that are not leaves all meet at (r,2) | proved, Lean `origin_unsplit` |
| `Missing` ⇒ every graph of every history over the letters 0 and 1 is gap-free from its next root | proved, Lean `gapFree_of_missing` |
| For an arbitrary graph, `Missing` without "o does not split G" is false (two squares sharing a corner, not a graph of a history) | Lean `bowtie_unfolds_to_a_gap` (`native_decide`) |
| `Missing` | **conjectured** |

Lean: [`../lean/Unfolding/Origin.lean`](../../lean/Unfolding/Origin.lean).

### 1. The missing statement

Say a vertex o **does not split** G if any two neighbours of o that are not leaves are joined
by a walk avoiding o. (For connected G: o is not a cut vertex once the leaves are removed.)

> **Missing.** Let G be a graph of a history, o a vertex that does not split it, and the root
> r either o or a leaf on o. If the path lengths from r have no gaps in G, then in U(G, r)
> the path lengths from (r,0) have no gaps.

It is tested, and probably true, for every connected two-coloured graph, not only those of
histories.

### 2. The origin is never split

The neighbours of (r,0) are the leaf (r,1) and the nodes (x,1) with x next to r. A path of
length 1 ends at x, and r is next to x, so (x,1) is joined to (r,2). ∎

![All neighbours of the origin that are not leaves meet again at (r,2)](../../figures/origin/hub.svg)

So the edge obstruction of [`gaps.md`](gaps.md) (an edge on a cycle but on no
square) **cannot occur at the origin**. A deep node has no such hub: the edge that breaks G6
has its shortest way round in 7 steps.

### 3. The reduction

```mermaid
flowchart LR
  A["G_k: gap-free from r,<br/>o does not split it"] -->|"Missing"| B["G_k+1: gap-free<br/>from its origin"]
  U["origin_unsplit"] --> C["G_k+1: its origin<br/>does not split it"]
  B -->|"next root = origin"| D["step k+1 holds"]
  C --> D
  B -->|"next root = stay leaf:<br/>every path is one step longer"| D
```

Induction on k. It starts at the single vertex and covers every word over {0, 1}: the next
root is the origin or the stay leaf on it, at every step. So `Missing` would settle 0^ω,
01^ω and all their mixtures together, and with them the letter rule on those histories.

Without stays it is the same statement, and there is a counterexample to the version without
the hypothesis among the graphs of the histories without stays ([`no-stay.md`](../other-rules/no-stay.md)).

### 4. Why the hypothesis on o

Two squares sharing a corner are gap-free from the corner. In the unfolding, (0,2) is
reached from the origin in 2, 4, 8, 10 and 12 steps. A path that stays in one square has at
most 4 steps, and a path that crosses to the other needs 8.

![Two squares sharing the root, and the unfolding: 4 and 8 steps to (0,2), never 6](../../figures/origin/bowtie.svg)

The same happens with a leaf root on the shared corner.

### 5. What was tried against it

All on bipartite graphs with D from r gap-free and o not split. No gap was found.

| Family | Cases | How far |
| --- | --- | --- |
| All connected graphs on ≤ 6 vertices, root = o or a new leaf on o | 61 (6 vertices) | all paths |
| 7 and 8 vertices | 173 and 624 | all paths; 17 and 301 larger cases skipped |
| Random graphs, up to 17 vertices | about 50,000 | short lengths (up to at most 20) |
| Subgraphs of grids, fans and gears, root = o or a leaf on o | about 90,000 | short lengths (up to at most 24) |
| All 1843 pairs (G5, root), then G6 from its origin and stay leaf | 3686 | lengths up to about 9 and 10 |

The random and grid searches were throwaway programs and are not in the repository. Short
lengths are the weak point: a gap between two long lengths would not be seen.

Without the hypothesis on o, gaps are common: for example, 4 of the 1040 gap-free pairs on
8 vertices that were checked. In all of them o splits G.

### 6. What the late-copy lemma does and does not give

The [U-turn lemma](../growth/limit.md) gives all large lengths to (u,d) when a long enough path runs
through u at index d. Vertices in a blind alley lie on no such path. `Missing` says nothing
about how long paths are; it says there are no holes below the longest one. So:

- `Missing` ⇒ G∞ (the 01^ω limit) has no gaps from ℓ: two paths of G∞ lie in some G_k
  ([`limit.md`](../growth/limit.md), section 7).
- The exact recursion of the limit then needs only one more thing: that each vertex beyond
  the gateway, blind alleys included, has arbitrarily long paths.

### 7. Open

Prove `Missing`: from a path of length at least d+4 to (v,d) in U(G, r), build one two steps
shorter. The detour lemma gives the lengths near d; nothing yet controls the ones near the
longest path, which may climb and descend many times.
