# The gap-free conjecture is false

2026-12-26. **Conjecture** (now refuted): in every graph of every history, from every root r,
the path lengths from r to each vertex are {e, e+2, …, ℓ} with none missing.

**It fails first in G6**, already in the history 0^ω (with a root other than the origin).
Checked in Lean, using `native_decide` (section 6):
[`../lean/Unfolding/Gap.lean`](../lean/Unfolding/Gap.lean).

## 1. What a gap needs: an edge on a cycle but on no square

Every graph in a history is two-coloured. Take an edge u–v on some cycle, and let L be the
length of the shortest cycle through it. Root at u. The paths to v are the edge itself
(length 1) and paths that avoid it, each of which closes a cycle with it. So lengths are
odd, the next one after 1 is at least L − 1, and one exists. **If L ≥ 6, then 3 is
missing.** Here L = 4 is a square.

So gap-free from every root forces every edge on a cycle to lie on a square. That takes one
breadth-first search per edge to test. It is necessary, not sufficient.

## 2. Unfolding does not preserve gap-freeness

The smallest example is the **domino** (2 × 3 grid), unfolded about the middle of a long
side. The domino is gap-free from every root. U of it has 32 nodes and is not.

![The domino and its unfolding: one edge whose shortest way round has five steps](../figures/gap/domino.svg)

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

## 3. The conjecture itself fails in G6

In G6 of 0^ω let b and t be the nodes [2, 4, 6, 7, 28] and [2, 4, 5, 8, 29] (depth words 0,1,2,3,3,23 and
0,1,2,2,4,24).
They are joined by an edge whose shortest cycle has length 8. So from the root b,
D(t) = {1, 7, …}: **3 and 5 are missing.**

![The edge b–t in G6, the seven-step way round, and every other edge at b or t](../figures/gap/g6-gap.svg)

Arrows are left out because paths ignore direction. Columns are vertices of G5 in colex
order; only the nodes that matter are drawn.

A likely reason, not a proof: these nodes are deep (depth 23 and 24, where the deepest is
25). A square through a lifted edge needs a vertex of G5 with long enough paths on both
sides of it (the diamond rule), and at these depths few vertices have them.

## 4. How common it is

| | graphs | with an edge on a cycle but on no square |
| --- | --- | --- |
| G2 … G5 | 1, 1, 4, 39 | none |
| G6 | 1412 | 595 (shortest cycle 6 in 382 of them, up to 8 in 213) |

G6 of 0^ω and of (01)^ω have two such edges each; G6 of 01^ω has none.
Reproduce with `mojo run -I mojo mojo/check_gaps.mojo` from `research/` (about 15 s).
G1 … G5 were already checked exhaustively to be gap-free, so **G6 is the first level with a
gap**.

## 5. What falls and what survives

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

## 6. What is trusted

`Gap.lean` defines a finite computed unfolding and **proves** that it models `Graph.unfold`
(`Models.grow`) and that its depth-first search finds exactly the paths (`search_spec`).
The last step, evaluating them on G6, uses `native_decide`, so it also trusts the Lean
compiler. Separately, the Python code in `src/` finds, from the neighbouring node 0,1,2,3,4,25 to
t, one path of length 3, 82 of length 9 and none of length 5 or 7.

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

## 7. Open

- Does every history keep a gap in every later graph? The copy of G6 in G7 gets new paths.
- Is every G_k gap-free from its origin? It rests on one statement ([`gap-origin.md`](gap-origin.md)).
- Which edges of U(G, r) lie on a square? A description would say where gaps can occur.
