# Findings and their status

"Proved" = hand argument, not formalised. "Checked" = computer, within the scope given.

## Basics
| Result | Status |
| --- | --- |
| Each G_k is two-colourable by depth; a node's distance from the origin is its depth | proved |
| delta(v,d) is odd exactly for stays (G two-colourable) | proved |
| The delay-0 nodes form a copy of G (G two-colourable) | proved |
| Size at least doubles at every step, for every root: (v, dist) and (v, dist+1) are both nodes | proved |
| A delay of 3 or more needs a cycle | proved |
| The longest common prefix of an edge's endpoints is the vertex that stayed to make it | proved; checked for all root choices to G5, and G6 of 0^w, 01^w |
| Tree with n >= 2 vertices and L non-root leaves unfolds to cycle rank L-1 | proved |
| 01^w converges locally to a locally finite G_inf with U(G_inf, leaf) = G_inf | proved |
| 0^w: the origin's degree grows without bound | proved |

## Functional and categorical
| Result | Status |
| --- | --- |
| Paths and lassos are orbits of a choice function f(v) in N[v], cut at first repeat | proved |
| Edges of U: (u,d)-(w,d+1) iff d in D(u), w in N[u] | proved |
| P + L = delta_r + z(I+A)P | proved; node set checked to G5 |
| U is a functor on root-keeping embeddings, not on all homomorphisms | proved |
| (U, pi) is a copointed endofunctor | proved |
| U(pi) is undefined, so the comonad law U(pi) o delta = id cannot be stated | by example (path lengths at G4 of 0^w) |
| Phi (prepend a letter) is a root-keeping embedding that keeps distances from the root, for 0^w, 01^w | proved by induction |
| Phi keeps all pairwise distances (is isometric) | checked to G5 only |
| Endless words along pi form a Cantor set | short argument |
| Twin swaps (new or inherited) generate the root-fixing automorphisms of G_2..G_5 of 0^w | checked; extended below |

## Variants and growth (`plan.md`, `variants.md`)
| Result | Status |
| --- | --- |
| Monotonicity: more arrows or starts give a larger U | proved; Lean |
| Arrows kept: rooted gives binomial trees (0^w), rootless gives Catalan numbers | proved; Lean |
| Rootless, arrows forgotten: a path of length L gives one of length (L+1)(floor(L/2)+1); growth is doubly exponential | proved; Lean |
| Theorem D: the current rule, every history: G_k contains L(80x, 16x), x = 2^(2^(k-519)) | proved; Lean |
| Theorem D from k >= 9: L(64x, 32x), x = 2^(2^(k-9)) | hand lemmas, start checked by computer (twice, separate code) |
| Walks never stopping: G_k has nodes 0 = d_1 <= ... <= d_k, polynomial growth (`plan.md` 0.1) | proved by hand |
| No merging: every G_k is a tree with (3^(k-1)+1)/2 nodes, for every history (`plan.md` 0.1) | proved by hand |

## Symmetries (two-colourable G, automorphisms fixing the root)
| Result | Status |
| --- | --- |
| Automorphisms of (G, r) lift to U(G, r) | proved; Lean |
| Local lifts: the lift applied to one orbit of pieces of U cut at the fixed nodes | proved; core lemma in Lean |
| Twin swaps and local lifts generate Aut U | conjectured; checked for all 1457 history pairs, all 490089 labelled rooted graphs up to 7 vertices, 100000 random graphs on 8 to 12 |
| Every automorphism of U preserves the copy of G | conjectured; same checks. False with odd cycles |
| Twin swaps alone, with lifts, are not enough | checked; smallest case U(square, r) |

## Path lengths
| Result | Status |
| --- | --- |
| Children of x are 1 + the path lengths at its neighbours (plus 0 at the root) | proved |
| The same as two ranges from (e, l, M), when the lengths have no gaps | proved |
| Gap-free for all 1457 (graph, root) pairs with graph G1..G5 | checked, exhaustive |
| **Gap-free is false in G6**: lengths 1 and 7 but not 3 or 5 | Lean (`native_decide`); [`gap-free.md`](gap-free.md) |
| Gap-free from the origin, at every step | open |
| Unfolding does not preserve gap-freeness (domino) | Lean (`native_decide`) |
| Letter rule fails for a deep root of G6 | Lean (`native_decide`) |
| 595 of the 1412 G6 have an edge on a cycle but on no square | checked (`mojo/check_gaps.mojo`) |
| Gap-free from the origin of G6 of 0^w and 01^w: targeted below length 320 | checked, randomised; see note |
| Not every unfolding is gap-free (U of a hexagon) | checked |
| Deepest node of G_{k+1} = 1 + longest path of G_k | proved |

Note on G6: for 01^w every targeted length was found. For 0^w one search filled
everything below 320; re-runs with `search/witness.c` leave between 0 and a few
lengths near 320 unfilled, depending on run time. Unfilled means not found, not absent.

Longest path from the root in G1..G6:
- 0^w: 0, 1, 2, 7, 24, >= 352 (`search/witness.c`). `archive/scripts/s.c` once gave 357,
  but its path was not saved and a re-run gave 351. A longer path is being verified.
- 01^w: 0, 1, 3, 7, 17, >= 141
- (01)^w, G1..G5: 0, 1, 2, 8, 23

## Sizes
- 0^w nodes: 1, 2, 5, 12, 59, 1189. Edges: 0, 1, 4, 13, 79, 2115.
- 01^w nodes: 1, 2, 5, 13, 42, 365. Edges: 0, 1, 4, 13, 51, 586.
- Distinct root choices producing G2..G6: 1, 1, 4, 39, 1412 (`mojo/`; all G6 compared).
- (G, r) recoverable from U(G, r) for all 276 connected rooted two-colourable
  graphs up to 7 vertices (re-checked 2026-12-26).

## Structure ([`structure.md`](structure.md))
| Result | Status |
| --- | --- |
| Unfolding forgets its seed: after R leaf steps the ball of radius R about the root is fixed | proved; Lean |
| A periodic history with a leaf step has exactly one fixed point | proved (hand, from the line above) |
| The colimits of 0^w along iota and Phi are not isomorphic | proved |
| No vertex replacement grammar generates the G_k (bicliques grow only exponentially) | proved (hand, uses Theorem D) |
| No context-free word language gives the depth words | proved (hand, uses Theorem D) |
