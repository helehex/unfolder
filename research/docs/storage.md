# Stored results

2026-12-26. Code: [`../mojo/unfolding/store.mojo`](../mojo/unfolding/store.mojo). Records: `../store/`.

**Store D, and nothing else.** The rule `ud — w(d+1), d ∈ D(u), u ≃ w`
([`notation.md`](rule/notation.md)) gives every node, word, edge and size from the sets D(u).
Finding D is the expensive part (longest paths); using it is linear.

```mermaid
flowchart LR
  G["G_k<br/>(rebuilt)"] -->|"search for paths<br/>(expensive, once)"| D["D on G_k<br/>(stored)"]
  D -->|"one line<br/>(linear)"| H["G_(k+1)<br/>(never stored)"]
  D -->|"two sums<br/>(no graph built)"| N["nodes and edges<br/>of G_(k+1)"]
  H --> P["drawings, symmetry, ..."]
```

The two sums are Σ_u |D(u)|·|N[u]| edges and 1 + Σ_x |⋃_{u ∈ N[x]} D(u)| nodes.

## Keys

The record of the roots r₁, …, r_k is D on G⟨r₁, …, r_(k−1)⟩ from r_k, in
`store/ur/r₁/…/r_k.d`. A word is written with dots (`0.1.1`), since a letter can exceed 9.
Histories with a common prefix share files. `ur` is the standard rule. Every other rule of `repeats.mojo` is stored the same way in a folder of
its own (`edge-birth`, `trail`, `ur+edge-birth`), with `--rule` on `store.mojo`, since all their graphs are
cuts of one lattice ([`lattice.md`](rule/lattice.md)). Under rules where a walk may stay and go on, a
set can hold both parities, and only a finished search is stored.

```mermaid
flowchart TD
  a["0.d<br/>G2"] --> b["0.0.d"]
  a --> c["0.1.d"]
  b --> d["0.0.0.d<br/>G&lt;0, 00, 000&gt;"]
  b --> e["0.1.1.d<br/>G&lt;0, 00, 011&gt;"]
  c --> f["0.1.1.d<br/>G&lt;0, 01, 011&gt;"]
```

## A record

```
unfolder-lengths 1
rule ur
roots 0 0.0 0.0.0
graph 5 4 <hash of the numbered graph>
exact yes
0                  one line per vertex of G, in colex order
1
...
end
```

`3-9` means 3, 5, 7, 9. Every history graph is two-coloured, so all lengths at a vertex have
one parity. A **gap-free** set is one run, which is just (e, ℓ); a set with gaps takes more
runs. So the file is as short as the three-numbers form where that holds, and does not
assume the gap-free conjecture ([`gaps.md`](paths/gaps.md)).

## Bounds

A length is **found** (a path exists), **excluded**, or **open**. An incomplete record says
`exact no, searched N` and writes a vertex as `found ? open`. With F the found set and
P = F ∪ open, F ⊆ D ⊆ P, and both size formulas are monotone, so they bracket G_(k+1).

Two records of the same graph combine as (F₁ ∪ F₂, P₁ ∩ P₂), so saving only ever adds
knowledge; records that contradict each other are refused. G_(k+1) itself is unknown until
the record is exact, so no history goes past an incomplete one.

```mermaid
flowchart LR
  F["U from F<br/>lower bound"] -->|"⊆"| U["U(G, r)"] -->|"⊆"| P["U from P<br/>upper bound"]
```

## Memory against compute

| Kept | Size | Cost to use |
| --- | --- | --- |
| nothing | 0 | search again, every time |
| **D per step** (chosen) | 14 exact records up to the G6s: 2.3 KB | linear rebuild |
| every graph | grows with G_(k+1): at least 566,182 nodes at G7 of 0^ω | a read |

Up to G6 a search takes milliseconds, so the store gains little there. It matters for D on
G6, which the plain search here does not finish: 300 million path extensions (4 s) give only
8,245 ≤ |G7| ≤ 1,385,261 for 0^ω. The path-length engine saved better sets for that step into the store
([`path-lengths.md`](paths/path-lengths.md)): G7 has 566,182 to 566,198 nodes.

## Limits

| Limit | Value | Option |
| --- | --- | --- |
| path extensions per search | 50 million | `--budget` |
| nodes of a graph that is built | 200,000 | `--most-nodes` |
| vertices of a graph that gets a record (n² flags in memory) | 4,096 | |

## Use

From `research/`:

```
mojo run -I mojo mojo/store.mojo 0 00 011 0110     # sizes; stores what is missing
mojo run -I mojo mojo/draw.mojo 0 00 011 0110      # draws from the store
```

From Mojo, `history_graph(store, roots)` returns a graph and its words, and `save` takes
sets computed by any other means.

## Trust, and what is left out

- Loading checks the graph's hash, parity, distances and the colour-class bound. It does
  **not** re-find paths: a record is as good as the code that wrote it. `mojo/test_store.mojo`
  compares stored and recomputed graphs for all 139 (history, root) steps up to G5.
- Paths are not stored as certificates.
- Roots exchanged by an automorphism give isomorphic graphs but get separate records.
