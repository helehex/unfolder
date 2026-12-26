# Lean targets (no code yet)

Suggested order:
1. Definitions: reflexive neighbourhood, path, lasso, U(G, r) by
   `(u,d) ~ (w,d+1) <-> d ∈ D u ∧ w ∈ N[u]`. Mathlib has `SimpleGraph` and `Walk.IsPath`.
2. U(G, r) is two-colourable and depth equals distance from the origin.
3. Copy theorem: v -> (v, dist r v) is an embedding when G is two-colourable.
4. Functoriality on root-keeping embeddings; Phi by induction.
5. The letter rule from the gap-free hypothesis.
6. The gap-free conjecture.
