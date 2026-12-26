# Mojo library

Started 2026-12-26, written fresh (the older code in `../../legacy/mojo` was not read).
Tested with Mojo 1.3.0.

| File | What it does |
| --- | --- |
| `unfolding/graph.mojo` | graphs, path-length sets D(v), U(G, r) |
| `unfolding/symmetry.mojo` | exact automorphism group orders, generators, vertex orbits, isomorphism |
| `unfolding/groups.mojo` | order of a group from generators (randomised Schreier-Sims) |
| `unfolding/limit.mojo` | balls of the limit graph of 01^w, without building whole graphs |
| `draw_figures.mojo`, `figures/` | draws the figures of the notes (SVG, one function each) |
| `limit_shells.mojo` | shells of that limit to depth 16, and checks of [`../docs/limit.md`](../docs/limit.md) |
| `check_gaps.mojo` | where gaps come from: edges on a cycle but on no square, G2 to G6 |
| `test_unfolding.mojo` | known sizes of 0^w and 01^w to G6; 1, 1, 4, 39 distinct G2..G5; the square example |
| `check_symmetry.mojo` | does Aut U preserve the copy; do twin swaps give the rest |
| `check_gauge.mojo` | do twin swaps and local lifts give all of Aut U (slow: several minutes) |

Run from `research/`, for example `mojo run -I mojo mojo/test_unfolding.mojo`.

`unfold` enumerates all paths, so it is practical up to U(G5, r).
