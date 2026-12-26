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

## Theorem D: rooted, arrows forgotten, any roots

`Lattice.lean` and `Rooted.lean` prove Lemmas 0 to 2 of
[`rooted-growth.md`](../../docs/rooted-growth.md). Here `Rooted k G` says that `G` is
G_{k+1} for some choice of roots, and `lattice M H` is L(M, H).

| Lean | statement |
| --- | --- |
| `lemma0` | a path whose vertices have many depths lifts to a lattice |
| `Run.teeth` | Lemma 1: paths of every even length from 4n to 2nH |
| `lemma2` | from L(M, H) with M ≥ 3H + 8n + 8m to L(2mH, K) with K ≤ 2nH − 4n − 4m, for any root |
| `theorem_D_of_start` | if every G_{k₀+1} contains L(160, 32), then j steps later every history contains L(80x, 16x), x = 2^(2^j) |
| `size_of_lattice` | such a graph has at least 640x² vertices |

**The starting case is a hypothesis here.** It is not yet checked by Lean.

```mermaid
flowchart LR
  S["every G_(k0+1) contains L(160,32)<br/>(hypothesis)"] --> Q["lemma2 with n = x, m = 3x"]
  Q --> D["L(80x,16x) gives L(80x²,16x²)"]
  D --> Q
```

The form of Lemma 2 differs a little from the hand proof: the teeth use the full
height H instead of half of it, so that both sides of the new lattice can be chosen.
