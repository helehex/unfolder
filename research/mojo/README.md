# Mojo library

Started 2026-12-26, written fresh (the older code in `../../legacy/mojo` was not read).
Tested with Mojo 1.3.0.

| File | What it does |
| --- | --- |
| `unfolding/graph.mojo` | graphs, path-length sets D(v), U(G, r) |
| `unfolding/repeats.mojo` | U(G, r) by plain search, generic over the stopping rule: repeats of nodes, edges, birth nodes, columns or depths, and `Both` or `Either` of two |
| `unfolding/windows.mojo` | the longest walk with no repeated run of m vertices, as a flow and exchanges ([`../docs/other-rules/memory-ladder.md`](../docs/other-rules/memory-ladder.md)) |
| `test_windows.mojo` | it against plain search |
| `unfolding/once.mojo` | walks that may not repeat a pattern or a loop length twice: graphs, all walks of n moves ([`../docs/other-rules/repeat-rules.md`](../docs/other-rules/repeat-rules.md), section 8) |
| `draw_once.mojo` | the figures of that section |
| `../experiments/once_rules.mojo` | its counts and sizes |
| `../experiments/once_check.mojo` | a second, plain implementation of those rules, and Max's example walks |
| `../experiments/window_flow.mojo` | checks of that note on many graphs, and its sizes |
| `unfolding/history.mojo` | the graphs of a history, with words, labels, birth arrows, copy and alive flags |
| `unfolding/symmetry.mojo` | exact automorphism group orders, generators, vertex orbits, isomorphism |
| `unfolding/groups.mojo` | order of a group from generators (randomised Schreier-Sims) |
| `unfolding/lattice.mojo` | the lattice every rule's graphs are cuts of: its steps and distance ([`../docs/lattice.md`](../docs/rule/lattice.md)) |
| `test_lattice.mojo` | cuts, distance, stopping times and stored histories of other rules |
| `draw_lattice.mojo` | the figure of [`../docs/lattice.md`](../docs/rule/lattice.md) |
| `unfolding/counts.mojo` | walk counts with no walk stopped: the operator P on a region of the lattice, both clocks ([`../docs/rule/lattice.md`](../docs/rule/lattice.md)) |
| `test_counts.mojo` | those counts against built graphs and every walk |
| `draw_counts.mojo` | the count triangles and the cloud of walks |
| `draw_free.mojo` | a walk whose birth lines do not cause it |
| `../experiments/free_causal.mojo` | minimal causal graphs of every walk with no stopping rule ([`../docs/rule/causal.md`](../docs/rule/causal.md)) |
| `../experiments/free_order.mojo` | the may and must causal orders of all walks together |
| `../experiments/lattice_walks.mojo` | return exponents, all walks of the total unfolding, jumps a walk makes ([`../docs/rule/lattice.md`](../docs/rule/lattice.md)) |
| `../experiments/lattice_cut.mojo` | the columns of one cut over the graph before it: runs, profiles of ℓ, which features fix them ([`../docs/hardness/shortcut.md`](../docs/hardness/shortcut.md), Part 3) |
| `draw_cut_profiles.mojo` | the figure of that part |
| `../experiments/combos.mojo` | every combination of the stopping rules ([`../docs/rule/lattice.md`](../docs/rule/lattice.md)) |
| `unfolding/store.mojo` | path-length sets on disk, sizes of the next graph without building it ([`../docs/storage.md`](../docs/storage.md)) |
| `store.mojo` | sizes of any history, from the store: `mojo run -I mojo mojo/store.mojo 0 00 011 0110` |
| `test_store.mojo` | stored histories agree with recomputed ones; bounds, merging, damaged records |
| `unfolding/lengths.mojo` | exact D(v) by blocks and twins, far faster than plain enumeration |
| `unfolding/witness.mojo` | search for long paths in graphs too large to enumerate |
| `search_g6.mojo` | every length of G6 of 0^w from saved paths ([`../docs/path-lengths.md`](../docs/paths/path-lengths.md)) |
| `save_g6.mojo` | puts the G6 bounds into the store and sizes G7 |
| `check_lengths.mojo` | the same on every history to G5 and 5,000 random graphs |
| `check_claims.mojo` | a second, plain implementation of U: sizes, longest paths, letter rule to G5, and it agrees with the library |
| `check_gapfree.mojo` | every path of every history to G5: no gaps |
| `check_paths.mojo` | saved witness paths are self-avoiding paths of the unfolding |
| `table.mojo` | assembles the G6 table of bounds from the saved paths and certificates |
| `core_pendant.mojo` | the structure of that table ([`../docs/window.md`](../docs/paths/window.md)) |
| `unfolding/levels.mojo` | the saved table of G6 and the level of each of its columns |
| `check_levels.mojo` | stay leaves add one; the column levels of G6 by dead and live column ([`../docs/window.md`](../docs/paths/window.md)) |
| `draw_levels.mojo` | the figure of those levels on G5 |
| `../experiments/level_pattern.mojo` | searches the sixth graphs of many histories and compares their column levels ([`../docs/window.md`](../docs/paths/window.md)) |
| `draw_histories.mojo` | the figure of that comparison |
| `check_core_obstruction.mojo` | a largest independent set in the core of G5, G6 bounds the longest path; it is whole columns of G5 ([`../docs/window.md`](../docs/paths/window.md)) |
| `unfolding/hall.mojo` | independent sets with few neighbours (Hall violator of the double cover), and a direct check of a set |
| `check_lift.mojo` | lifting an independent set of G_k to G_(k+1), and the bound on the longest path ([`../docs/window.md`](../docs/paths/window.md)) |
| `draw_core.mojo` | the figure of the independent set by depth, in the same note |
| `check_dead.mojo` | the bound on the longest path from the dead nodes, and the best any independent set gives ([`../docs/window.md`](../docs/paths/window.md)) |
| `check_leaf_bound.mojo` | the leaves of G7 bound its longest path, and c ([`../docs/growth-constant.md`](../docs/growth/growth-constant.md)) |
| `unfolding/certificate.mojo` | the exact checker of upper-bound certificates |
| `unfolding/histories.mojo` | G_k of 0^w with depth words; all graphs of a level |
| `test_lengths.mojo` | the exact solver agrees with plain enumeration |
| `test_symmetry.mojo` | the symmetry search agrees with brute force over all permutations, n <= 6 |
| `bench.mojo` | times the slow parts on fixed work (below) |
| `unfolding/limit.mojo` | balls of the limit graph of 01^w, without building whole graphs |
| `unfolding/total.mojo` | the total unfolding of a single vertex: its labels, arrows and jumps; under any repeat rule, with the clock kept or reset |
| `unfolding/proofs.mojo` | causal pasts as proofs in a Horn program, clauses made on demand: one past, the events in every past, all pasts ([`../docs/rule/proofs.md`](../docs/rule/proofs.md)) |
| `unfolding/horn.mojo` | a Horn program without cycles: what all pasts hold, from past cones, and all pasts |
| `unfolding/free.mojo` | causal pasts in the unconstrained lattice, where no search is needed |
| `test_free.mojo` | its distances, past cones and pasts, against plain searches |
| `../experiments/lattice_pasts.mojo` | the pasts of random walks in the unconstrained lattice, timed |
| `unfolding/zdd.mojo` | families of sets as zero-suppressed decision diagrams, kept to their smallest sets |
| `prove.mojo` | prints the causal proof of a random walk: `mojo run -I mojo mojo/prove.mojo 20 4` |
| `test_proofs.mojo` | the pasts agree with the library that builds every graph |
| `draw_proofs.mojo` | the figure of one walk with two pasts |
| `../experiments/proof_depth.mojo` | how deep the pasts of random walks can be traced |
| `unfolding/lazy.mojo` | random walks of the total unfolding, even choices, with no graph built; its moves proved in [`Walker.lean`](../lean/Unfolding/Walker.lean) |
| `trace_walker.mojo` | walks and their open moves, for that Lean model to replay: `mojo run tasks.mojo check-walker` |
| `check_walk_graphs.mojo` | every graph of every history to G6 built from walks by taking every choice (G2 to G5 asynchronously), against `unfold`: edges, birth arrows, counts (7 s) |
| `unfolding/sample.mojo` | its walks counted exactly, and walks drawn uniformly |
| `unfolding/merged.mojo` | the total unfolding cut at a time, exactly or by its edge rule, and distances in it |
| `unfolding/pairs.mojo` | how far apart two random walks get, and line fits |
| `unfolding/timed.mojo` | unfoldings with other clocks: merge by (vertex, what the clock reads) |
| `unfolding/timed_total.mojo` | every history of a clock rule, and their union by label |
| `figures/total_layout.mojo` | where the nodes of the total unfolding go |
| `figures/walk_pair.mojo` | any two walks, drawn over the total unfolding |
| `figures/plot.mojo` | small line plots |
| `draw.mojo` | draws any history: `mojo run -I mojo mojo/draw.mojo 0 00 011 0110`; nodes are named by lists of times, or by depth words with `--words` |
| `draw_figures.mojo` | the figures of the notes, one function each |
| `figures/` | the drawing system, described below |
| `draw_notes.mojo` | figures of the limit, gap, growth and variant notes |
| `draw_shortcut.mojo` | figures of `docs/shortcut.md` |
| `draw_picture.mojo` | checks and draws the four-ingredients figure of the plan |
| `draw_plan.mojo` | figures of [`../docs/plan.md`](../docs/plan.md) and [`../docs/complexity.md`](../docs/hardness/complexity.md) |
| `check_squaring.mojo` | writes out and checks the paths of the lattice squaring of [`../docs/growth-constant.md`](../docs/growth/growth-constant.md) |
| `growth_constants.mojo` | bounds on the growth constant of histories, with and without stays |
| `draw_growth_constant.mojo` | figures of `docs/growth-constant.md` |
| `draw_causal.mojo` | figures of `docs/causal.md`: the clock, birth order, the schedule |
| `unfolding/causal.mojo` | events (edges and jumps) of a tree of histories, their causes, what must and can come before what |
| `unfolding/pasts.mojo` | the causal past of a walk read off its labels, and the pasts of every walk up to a number of moves |
| `unfolding/spacetime.mojo` | the events in causal order: timelike, spacelike or branchlike, and the interval |
| `draw_tree.mojo` | (into `build/`) nodes and edges of every history, each edge under what its step crossed, unmerged and merged; takes the depth. Also the total causal graph to `G4`, plain and with one walk and its causal past (the last in `docs/causal.md`) |
| `check_pasts.mojo` | the causal past rebuilt from the definition, using none of the library: the same as `unfolding/causal.mojo` on every walk to `G5`, and the shortest walks to `G6` with two causal graphs |
| `check_birth_lines.mojo` | the minimal enablings of a walk by closing its edges under what each needs: the birth lines are all of them to `G5`, not to `G6` |
| `draw_detour.mojo` | the figure of the square that the birth lines do not close |
| `draw_enabling.mojo` | the minimal enabling of a random walk, laid out like the birth trees: the one of `docs/causal.md`, others into `build/` |
| `unfolding/open.mojo` | the events made and open, building only what is picked; checked against `unfolding/causal.mojo` in `test_causal.mojo` |
| `draw_configuration.mojo` | (into `build/`) the events made after 100 picks, each even among the open ones, as a tree and on the lattice with no stopping rule (colex); takes seeds |
| `draw_open.mojo` | events made, open and waiting after the first two jumps (`docs/causal.md`, "One event at a time") |
| `draw_trim.mojo` | the smallest sets of events that are each enough for one step, side by side (`docs/causal.md`) |
| `draw_pair.mojo` | (into `build/`) two random walks to `G4` on their own graphs, the causal graph and the multiway causal graph |
| `draw_walk.mojo` | one random walk and its causal past on the total unfolding to `G4` (`docs/causal.md`), each edge carrying its event; takes a seed, and a file to draw only that figure to |
| `figures/birth_layout.mojo` | nodes and edges laid out as birth trees, for `draw_tree` and `draw_enabling` |
| `figures/pinned.mojo` | straight arrows, fixed heights, some vertices in a middle column, the rest placed by simulated annealing, rows kept in a given order if asked |
| `figures/events_layout.mojo` | where unmerged graphs and their events are placed |
| `draw_events.mojo` | the causal graph, and the same over the walks, coloured by G_k |
| `test_causal.mojo` | checks of `unfolding/causal.mojo`: the total unfolding's arrows, the asynchronous property, stays |
| `test_enabling.mojo` | minimal enablings against the rule itself: unfold what is kept and see whether the walk can still be made |
| `draw_origin.mojo` | figures of `docs/paths/gaps.md` |
| `draw_cutoffs.mojo` | the cut-off figure of `docs/literature.md` |
| `draw_ingredients.mojo` | checks and figures of `docs/ingredients.md` |
| `test_figures.mojo` | checks of the graph, layout and TikZ layers |
| `walks.mojo` | numbers and checks of [`../docs/walks.md`](../docs/walks/walks.md): random choice functions |
| `walk_length.mojo` | the law of the walk length on balls of G_k, far past G6 |
| `observer.mojo` | histories whose next root is the end of a random walk |
| `draw_walks.mojo` | figures of that note |
| `limit_shells.mojo` | shells of that limit to depth 16, and checks of [`../docs/limit.md`](../docs/growth/limit.md) |
| `check_figures.mojo` | no figure in `../figures/` has an opaque background |
| `export_png.mojo` | the transparent PNG of a figure (`mojo run -I mojo mojo/export_png.mojo figure.svg out.png`) |
| `check_roots.mojo` | checks for [`../docs/hardness/shortcut.md`](../docs/hardness/shortcut.md) |
| `check_shortcut.mojo` | checks for [`../docs/shortcut.md`](../docs/hardness/shortcut.md) |
| `unfolding/ball.mojo` | the ball about the root of a 0/1 history, as depth words, for histories far past what can be built |
| `check_shallow.mojo` | checks for [`../docs/hardness/compute.md`](../docs/hardness/compute.md): repeating a letter only adds, seeds |
| `draw_shallow.mojo` | the figure of that note |
| `check_gaps.mojo` | where gaps come from: edges on a cycle but on no square, G2 to G6 |
| `check_docs.mojo` | links in the notes resolve, and every note and program is indexed |
| `draw_memories.mojo` | figures of [`../docs/other-rules/repeat-rules.md`](../docs/other-rules/repeat-rules.md) |
| `draw_memory_ladder.mojo` | the figure of [`../docs/other-rules/memory-ladder.md`](../docs/other-rules/memory-ladder.md) |
| `draw_edge_rule.mojo` | the figure of [`../docs/edge-rule.md`](../docs/hardness/edge-rule.md) |
| `draw_higher.mojo` | the union figure of [`../docs/higher-order.md`](../docs/walks/higher-order.md) |
| `draw_step_back.mojo` | walks that step between levels, in the same note |
| `draw_join.mojo` | roots along one path of G6 filling a gap ([`../docs/join.md`](../docs/walks/join.md)) |
| `draw_granular.mojo` | the higher-order rule on granular walks, in the same note |
| `draw_total.mojo` | the total unfolding, drawn with time downwards, to G4 with names and to G5 without ([`../docs/total-unfolding.md`](../docs/rule/total-unfolding.md)) |
| `draw_cone.mojo` | every walk through one node of the total unfolding, red before it and green after (writes to `build/`) |
| `draw_spacetime.mojo` | the spacetime diagram of [`../docs/causal.md`](../docs/rule/causal.md): the causal order of the events up to a number of moves, about one of them |
| `draw_walk_pairs.mojo` | an example pair of random walks, their clock drift and their distance ([`../docs/total-unfolding.md`](../docs/rule/total-unfolding.md)) |
| `draw_variants.mojo` | total unfoldings of the one-repeat rules (vertex, birth node, either), and the two clocks ([`../docs/total-unfolding-rules.md`](../docs/other-rules/total-unfolding-rules.md)) |
| `draw_total_rules.mojo` | the total unfoldings of six rules side by side ([`../docs/total-unfolding-rules.md`](../docs/other-rules/total-unfolding-rules.md)) |
| `draw_clocks.mojo` | the rules with other clocks compared ([`../docs/clocks.md`](../docs/other-rules/clocks.md)) |
| `draw_unit_time.mojo` | unit time: clocks as projections, the fan, the union of histories ([`../docs/other-rules/clocks.md`](../docs/other-rules/clocks.md)) |
| `draw_granular_walks.mojo` | the same rule walk by walk, checked against `granular.mojo`, and the other readings |
| `draw_no_stay.mojo` | checks and figures of [`../docs/no-stay.md`](../docs/other-rules/no-stay.md) |
| `test_sample.mojo` | those walks against built graphs, the counts against every walk, the cut merge |
| `test_total.mojo` | the total unfolding: 1, 2, 7, 39 labels, one tick an arrow, and every history's labels |
| `test_timed.mojo` | other clocks: every rule to G5 against a plain second version, and the proved facts |
| `test_unfolding.mojo` | known sizes of 0^w and 01^w to G6; 1, 1, 4, 39 distinct G2..G5; the square example |
| `check_symmetry.mojo` | does Aut U preserve the copy; do twin swaps give the rest |
| `check_geometry.mojo` | checks for [`../docs/geometry.md`](../docs/rule/geometry.md): retract, weights, flat copies, spectra, reflection, distances |
| `draw_geometry.mojo` | figures of `docs/geometry.md` |
| `check_gauge.mojo` | do twin swaps and local lifts give all of Aut U (the slowest: a minute or two) |

The graphs of a history, in code: `history_graph(store, roots)` in `unfolding/store.mojo`.
Along 0^ω the roots are "0", "00", "000", ... Do not write your own loop.

Run from `research/`, for example `mojo run -I mojo mojo/test_unfolding.mojo`.

`unfold` enumerates all paths, so it is practical up to U(G5, r).

## Checks and timings

`mojo run tasks.mojo check` after any change (seconds). `mojo run tasks.mojo check-all` adds the slower checks and the Lean
build. `mojo run tasks.mojo bench-compare <commit>` runs today's `bench.mojo` against the library of
an earlier commit on the same machine, and fails on a changed result or a slowdown. The
workloads must compile against that commit, so add one only for functions it already has.

Reference timings, ms, best of 3, 4 cores, Mojo 1.3.0. The left column is the symmetry
search before it used Hopcroft's partition refinement and read orbits off the generators.

| Workload | before | 2026-12-26 |
| --- | --- | --- |
| `unfold-G6-x100` | 532 | 473 |
| `symmetry-G6` | 631 | 128 |
| `orbits-G6` | 18133 | 30 |
| `symmetry-all-G5` | 37273 | 7765 |
| `isomorphism-G5` | 18 | 9 |
| `exact-lengths-G5` | 24 | 25 |
| `plain-search-G6` | 226 | 223 |
| `witness-G6` | 3675 | 3546 |

## Figures

TikZ is the source of every figure, and rendering is a separate step
([conventions](../docs/conventions.md#latex-first)). `draw.mojo` writes only the TikZ (to
`../build/history/`) unless given `--png` or `--svg`. A figure that a note shows has its
source in `../figures/tex/` and the SVG made from it in `../figures/`, because GitHub does
not render TikZ. Never edit either by hand.
LaTeX runs only for figures whose source changed. It needs `pdflatex` with TikZ and
helvet, and `pdftocairo` (Ubuntu: `texlive-latex-recommended texlive-pictures
texlive-fonts-recommended poppler-utils`).

| File in `figures/` | Layer |
| --- | --- |
| `layout.mojo` | colex, lex, span-minimizing and spring positions |
| `draw_history.mojo` | style: what colour, labels, rings and dashes mean |
| `labels.mojo` | where an edge label breaks its edge |
| `scene.mojo` | the drawing as circles, paths, edges and text |
| `tikz.mojo`, `svg.mojo` | output formats |
| `render.mojo` | writes the TikZ and runs LaTeX |
| `png.mojo` | PNG copies and the transparency check (needs `librsvg2-bin`, `imagemagick`) |

A new rule adds a way to build a `Step`; a new order goes in `layout.mojo`; a new format
reads a `Scene`. `history(roots, store)` reads computed results from the store.
Beyond 20,000 primitives or 14,000 bp pdflatex runs out of room, so the SVG is written
from the scene; the TikZ is still written.

`mojo run tasks.mojo figures` redraws the figures of the notes: `draw_figures.mojo`, `draw_picture.mojo`, `draw_plan.mojo`,
`draw_notes.mojo`, `draw_shortcut.mojo`, `draw_origin.mojo`, `draw_geometry.mojo`, `draw_cutoffs.mojo`,
`draw_walks.mojo`, `draw_shallow.mojo`, `draw_levels.mojo`, `draw_histories.mojo`, `draw_growth_constant.mojo`, `draw_ingredients.mojo` and `draw_causal.mojo`.

Named nodes are all one size (`scene.NODE`) and their text shrinks with the length of the
name. Past 80 nodes or 6 letters, nodes are dots named by column heading and depth.
Rows are tall enough that no edge passes through a node it does not join: every edge joins
neighbouring depths, so with columns dx apart and nodes kept clear by c, an edge across s
columns needs rows at least c s dx / sqrt(dx² − c²) apart. `--size` and `--scale` override
the sizes.
