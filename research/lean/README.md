# Lean

`lake build` here (Lean 4.33.0, core only) checks both `Unfolding/` (see its
[README](Unfolding/README.md)) and `Symmetry.lean`.

`Symmetry.lean` (Lean 4.33.0, core only, no `sorry`): automorphisms of (G, r) lift to
U(G, r), and a lift can be applied to one side of a wall of fixed nodes. It works with
an abstract adjacency relation; the step from "one orbit of pieces" to the hypotheses
of `localLift_adj` is not formalised.

## What is done, and what is left
What Lean has proved is listed in [findings](../docs/findings.md), sections 1 and 2, and file
by file in [Unfolding](Unfolding/README.md). Not yet formalised, as far as a search of the
file names shows:
1. Depth equals distance from the origin. (Two-colouring is done for rooted histories:
   `Rooted.twoColoured`.)
2. Copy theorem: v -> (v, dist r v) is an embedding when G is two-colourable.
3. Phi, by induction (functoriality is `Hom.unfold`).
4. The two-range form of the letter rule, for a D(x) with no gaps.
5. Gap-free from the origin (open, reduced to `Missing` in `Origin.lean`).
