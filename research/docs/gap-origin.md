# Gap-free from the origin

2026-12-26. [Gap-freeness at every root is false](gap-free.md). What about the root a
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

Lean: [`../lean/Unfolding/Origin.lean`](../lean/Unfolding/Origin.lean).

## 1. The missing statement

Say a vertex o **does not split** G if any two neighbours of o that are not leaves are joined
by a walk avoiding o. (For connected G: o is not a cut vertex once the leaves are removed.)

> **Missing.** Let G be a graph of a history, o a vertex that does not split it, and the root
> r either o or a leaf on o. If the path lengths from r have no gaps in G, then in U(G, r)
> the path lengths from (r,0) have no gaps.

It is tested, and probably true, for every connected two-coloured graph, not only those of
histories.

## 2. The origin is never split

The neighbours of (r,0) are the leaf (r,1) and the nodes (x,1) with x next to r. A path of
length 1 ends at x, and r is next to x, so (x,1) is joined to (r,2). ∎

![All neighbours of the origin that are not leaves meet again at (r,2)](../figures/origin/hub.svg)

So the edge obstruction of [`gap-free.md`](gap-free.md) (an edge on a cycle but on no
square) **cannot occur at the origin**. A deep node has no such hub: the edge that breaks G6
has its shortest way round in 7 steps.

## 3. The reduction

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
the hypothesis among the graphs of the histories without stays ([`no-stay.md`](no-stay.md)).

## 4. Why the hypothesis on o

Two squares sharing a corner are gap-free from the corner. In the unfolding, (0,2) is
reached from the origin in 2, 4, 8, 10 and 12 steps. A path that stays in one square has at
most 4 steps, and a path that crosses to the other needs 8.

![Two squares sharing the root, and the unfolding: 4 and 8 steps to (0,2), never 6](../figures/origin/bowtie.svg)

The same happens with a leaf root on the shared corner.

## 5. What was tried against it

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

## 6. What the late-copy lemma does and does not give

The [U-turn lemma](limit.md) gives all large lengths to (u,d) when a long enough path runs
through u at index d. Vertices in a blind alley lie on no such path. `Missing` says nothing
about how long paths are; it says there are no holes below the longest one. So:

- `Missing` ⇒ G∞ (the 01^ω limit) has no gaps from ℓ: two paths of G∞ lie in some G_k
  ([`limit.md`](limit.md), section 7).
- The exact recursion of the limit then needs only one more thing: that each vertex beyond
  the gateway, blind alleys included, has arbitrarily long paths.

## 7. Open

Prove `Missing`: from a path of length at least d+4 to (v,d) in U(G, r), build one two steps
shorter. The detour lemma gives the lengths near d; nothing yet controls the ones near the
longest path, which may climb and descend many times.
