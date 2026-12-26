# Lean

`lake build` here (Lean 4.33.0, core only) checks both `Unfolding/` (see its
[README](Unfolding/README.md)) and `Symmetry.lean`.

`Symmetry.lean` (Lean 4.33.0, core only, no `sorry`): automorphisms of (G, r) lift to
U(G, r), and a lift can be applied to one side of a wall of fixed nodes. It works with
an abstract adjacency relation; the step from "one orbit of pieces" to the hypotheses
of `localLift_adj` is not formalised.

## Targets

Done in `Unfolding/`: the definition of U, monotonicity, Theorems A, B and C.
Still open:
1. U(G, r) is two-colourable and depth equals distance from the origin.
2. Copy theorem: v -> (v, dist r v) is an embedding when G is two-colourable.
3. Phi, by induction (functoriality is `Hom.unfold`).
4. The two-range form of the letter rule, for a D(x) with no gaps.
5. Gap-free from the origin (open).

Gap-freeness at every root is refuted in `Unfolding/Gap.lean`, using `native_decide`.
