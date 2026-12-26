# Lean

`Symmetry.lean` (Lean 4.33.0, core only, no `sorry`): automorphisms of (G, r) lift to
U(G, r), and a lift can be applied to one side of a wall of fixed nodes. It works with
an abstract adjacency relation; the step from "one orbit of pieces" to the hypotheses
of `localLift_adj` is not formalised.

## Targets

Suggested order:
1. Definitions: reflexive neighbourhood, path, lasso, U(G, r) by
   `(u,d) ~ (w,d+1) <-> d ∈ D u ∧ w ∈ N[u]`. Mathlib has `SimpleGraph` and `Walk.IsPath`.
2. U(G, r) is two-colourable and depth equals distance from the origin.
3. Copy theorem: v -> (v, dist r v) is an embedding when G is two-colourable.
4. Functoriality on root-keeping embeddings; Phi by induction.
5. The letter rule from the gap-free hypothesis.
6. The gap-free conjecture.
