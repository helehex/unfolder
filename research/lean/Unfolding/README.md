# The Lean core

`lake build` from `research/lean` (Lean 4.33.0, no Mathlib). No `sorry`; the only
axioms are Lean's standard `propext`, `Classical.choice` and `Quot.sound`.

```mermaid
flowchart TD
  U["Basic: Graph, unfold, forget, everywhere"]
  U --> H["Hom.unfold: monotonicity"]
  U --> A["theorem_A: binomial trees, 2^(k-1)"]
  U --> B["theorem_B: generating tree, Catalan"]
  U --> C["theorem_C: the snake"]
  H --> W["four worlds are nested"]
  C --> G["theorem_C_growth: 2^(2^(k-3)+1) < |G_k| < 2^(2^(k-1))"]
  A --> L["rootedForgot_lower: 2^(k-1) <= |G_k|"]
  W --> L
```

`history next n` is G_{n+1}. "Rooted" means the history 0^ω: the next root is the
origin. With another root and arrows kept, only what lies below that root is
reached, so Theorem A needs this.

`Detour.lean` has `detour`: each free neighbour along a path of X adds 2 to the length of a
path of U(X). It is the key step of [`../../docs/limit.md`](../../docs/limit.md).

## The snake of Theorem C

Columns are the vertices v₀ … v_L of the path, rows are depths 0 … ⌊L/2⌋+1.
The numbers give the order of the steps, here for L = 3:

```text
         v0   v1   v2   v3
depth 0   0    4         8
depth 1   1    3    5    7
depth 2   2         6
```

That is (L+1)(⌊L/2⌋+1) = 8 steps, each one row up or down and at most one column
to the right.
