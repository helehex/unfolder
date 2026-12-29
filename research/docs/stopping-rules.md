# Stopping rules and their combinations

2026-12-29. A rule says when a walk stops. All of them run on the
[unfolding lattice](lattice.md), and any two combine: stop when either says so (`Both`), or only
when both have (`Either`). Code: [`repeats.mojo`](../mojo/unfolding/repeats.mojo).

## Formal definitions

A walk x₀ = r, x₁, …, xₙ on G moves at each step to a neighbour or stays (xᵢ = xᵢ₋₁). A rule
says what step i **uses**. The stopping time τ is the first i whose use has appeared earlier in
the walk. D(v) holds the lengths n of walks that end at v with τ > n, and U(G, r) has an edge
(u, d) — (w, d+1) for every d in D(u) and every w that is u or a neighbour, so the repeating step
itself is included.

A node of U(G, r) is x = (v, d), with depth(x) = d. Write b(x) = v for its birth node, a node of
the graph before, and b(xy) for the birth node of the edge x — y.

| Rule | Step i uses |
| --- | --- |
| node | xᵢ |
| edge | {xᵢ₋₁, xᵢ}, where a stay is a loop |
| run of m nodes (`Runs(m)`; m = 2 is the directed edge) | (xᵢ₋ₘ₊₁, …, xᵢ) |
| node-birth | b(xᵢ) |
| edge-birth | b(xᵢ₋₁xᵢ): the longest common label prefix, or x itself for a stay at x |
| edge-before | {b(xᵢ₋₁), b(xᵢ)}, or for a stay at x, that stay itself |
| column | b(xᵢ), only when it differs from b(xᵢ₋₁) |
| depth | depth(xᵢ) |

The node rules count from i = 0 and the edge rules from i = 1. `Both` stops at min(τ₁, τ₂) and
`Either` at max(τ₁, τ₂).

Not of this form: "arrows kept" and "no stays" restrict which steps exist, "loops closed" adds
edges to the graph, and "one shared memory" depends on other walks.

## Seven conditions

A walk ends on its first repeated …

| Name | … | Code |
| --- | --- | --- |
| node | node | `Runs(1)`, the current rule |
| edge | edge, in either direction | `Trail` |
| node-birth | birth node among its nodes: nodes born at one node count as one, so a stay repeats | `NodeBirth` |
| edge-birth | birth node among its edges: edges born at one node count as one | `EdgeBirth` |
| edge-before | edge of the graph before: edges lying over one edge count as one | `EdgeBefore` |
| column | column it had left | `Column` |
| depth | depth of the graph it walks | `Depth` |

The birth node of a node or an edge is the node of an earlier graph whose stay made it, the
prefix of its labels. Max's "each birth node exactly once" and "each birth edge exactly once" are
the node-birth rule and, on one of two readings, edge-birth or edge-before.

## Every combination

All 127 non-empty sets, along the always-origin history, give **14 different histories** (checked
by computer: `experiments/combos.mojo`). One set, column alone, never stops a walk that stays, so
G2 is infinite. "≥" marks a search that hit its budget of 10⁸ walk steps.

| A walk ends at the first of | Nodes of G1, G2, … | Sets that give it |
| --- | --- | --- |
| node | 1, 2, 5, 12, 59, 1189, ≥ 7716 | 2 |
| edge | 1, 3, 16, 369, ≥ 17787 | 1 |
| node-birth | 1, 2, 3, 6, 10, 18, 51, 226, 2185, ≥ 6398 | 16 |
| edge-birth | 1, 3, 12, 73, 776, ≥ 9600 | 8 |
| edge-before | 1, 3, 12, 83, 1465, ≥ 8908 | 2 |
| depth | 1, 2, 5, 12, 29, 70, 169, 408 (Pell) | 4 |
| node, edge-birth | 1, 2, 5, 11, 23, 47, 95, 191, 383 = 3·2^(k−2) − 1 | 24 |
| node-birth, edge-birth | 1, 2, 3, 6, 10, 17, 28, 46, 75, 122, 198, 321, 520 | 32 |
| node, edge-before | 1, 2, 5, 11, 24, 97, 957, ≥ 9673 | 2 |
| node, column | 1, 2, 5, 11, 24, 89, 524, ≥ 6122 | 4 |
| edge, column | 1, 3, 16, 219, ≥ 2304 | 1 |
| edge-before, column | 1, 3, 12, 83, 1323, ≥ 5283 | 2 |
| node-birth, depth | 1, 2, 3, 6, 10, 18, 31, 60, 118, 234, 466, 930, 1858 | 16 |
| edge-before, depth | 1, 2, 5, 11, 24, 53, 119, 274, 644, 1533, 3675 | 12 |

- A repeated edge repeats a node, so adding "edge" to "node" changes nothing (by hand).
- node-birth with edge-birth looks like the Fibonacci numbers plus a slower term: each size is
  close to the sum of the two before it (observed, not proved).
- The sizes by themselves do not say whether two sets that agree here agree on every history.

## Not covered

Walks that step between two graphs ([`higher-order.md`](higher-order.md), section 2) read a rule
on both at once, which the search here does not do.
