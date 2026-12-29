# Conventions

## Where a statement goes

| Kind | Home | Label |
| --- | --- | --- |
| result | [`findings.md`](findings.md), and the topic note with its proof | Lean, `native_decide`, by hand, computer (with scope), conjectured |
| reported once, program not in the repo | the topic note, under "Observations not yet checked" | not a result until re-run |
| guess, ranking, direction | [`plan.md`](plan.md) | **[guess]** |
| definition proposed, not accepted | the topic note | says who proposed it |
| published work | [`literature.md`](literature.md), with the link and how far it was read | match, analogy or new |

## Terms
| Term | Meaning |
| --- | --- |
| vertex / node | element of G / element of U(G, r), a pair (vertex, depth); named by its label |
| walk | from r, each step to a neighbour or stay |
| path, lasso | walk with no repeat; walk ending at its first repeat (staying counts) |
| incomplete, complete | general terms for walks under any stopping rule |
| origin | the node (r, 0) |
| delay | depth minus dist(r, vertex) |
| alive / dead | a path ends there / only lassos do. A node of one graph: in the total unfolding a walk jumps instead of ending |
| stay, echo | dead via a loop of length 1 / longer loops only |
| merge | node with two or more neighbours one depth earlier |
| copy, replay | the two reappearances of the old graph |
| signature | the change of each entry along a step: zeros, then `+` or `−` ([`total-unfolding.md`](rule/total-unfolding.md)) |
| label, depth word | the two names of a node: its list of times [2, 3, 4], and its depth in each graph `0110` ([`notation.md`](rule/notation.md)) |
| total unfolding | every infinite walk from a single vertex that jumps instead of repeating ([`total-unfolding.md`](rule/total-unfolding.md)) |
| history, or origin history | the root chosen at each step, any choice. 0^ω, which always takes the origin, is the always-origin history; anchored if each root is the old root plus one letter |
| event, causal graph | an event is an edge made by a step, or a jump; the causal graph has the events as nodes and an arrow from each cause. Not the graphs with a direction added ([`causal.md`](rule/causal.md)) |
| minimal enabling | a smallest set of events with which a step, or a walk, can still happen: the walks of all histories cut as short as they can be. The term is Winskel's, for event structures. To `G4` there is one, the past cone |
| fold | keep the graph-theory meaning; say "projection", not "shadow" or "fold" |

## Notation
- The standard node labels are those of the [total unfolding](rule/total-unfolding.md): lists of
  times, with the root []. Proofs, Lean and the store use depth words.
- U(G, r); G_1 = one vertex; G_{k+1} = U(G_k, r_k). U is the current rule; where it must
  be named, U_ur (undirected, rooted).
- Definition (agreed): join ud to w(d+1) whenever a path of length d reaches u, and w is u
  or a neighbour of u. See [`notation.md`](rule/notation.md).
- Edges of the current rule are undirected. Arrows in drawings are birth arrows (the first
  letter that differs increases) unless a figure needs them for something else and says so.
- N[v]: closed neighbourhood. G°: G with a loop at each vertex.
- pi(v, d) = v (projecting along depth); iota(v) = (v, dist(r, v)).
- D(v): set of path lengths from the current root to v; l = max D(v);
  e = dist(r, v); M = 1 + max l over all neighbours.
- Histories as words: 0^w (always-origin), 01^w, (01)^w.
- delta(v, d) means delay, except delta_r in [`basics.md`](rule/basics.md) section 8, the indicator of the root.

### Shared symbols

One table for every note. Add a row before using a new letter.

| Symbol | Meaning |
| --- | --- |
| u ≃ w | w is u or a neighbour of u |
| a = 0w, e_i(x) | the depths of the roots along a 0/1 history w; distance in G_i from the root to the image of x ([`compute.md`](hardness/compute.md)) |
| D(u), ud | lengths of the paths from the root to u; the node (u, d) |
| F(G), f | choice functions, f(v) ≃ v ([`notation.md`](rule/notation.md), section 5) |
| f^d(r) | the orbit of r |
| μ_f, λ_f, τ_f = μ_f + λ_f | tail length, loop length, time of the first repeat (μ, λ, τ when f is fixed) |
| T_L, U_L | tree of walks and its merged graph under a stopping rule L |
| b(x), b(xy) | birth node of a node, of an edge ([`lattice.md`](rule/lattice.md)) |
| P | I + A: stay or step on a graph ([`lattice.md`](rule/lattice.md), walks with no stopping rule) |
| M, N | walks into a label with no stopping rule, clock reset and not |
| B_j | 1, 3, 11, 123, …: the bases of M deep inside |
| q_i | share of lattice moves that change entry i |
| L_k(H) | the unfolding lattice over a seed H, k steps on; L_k for one vertex ([`lattice.md`](rule/lattice.md)). Not L(M, H), a flat lattice of [`rooted-growth.md`](growth/rooted-growth.md) |

Letters that used to have two meanings, settled 2026-12-27:

| Write | For | Not |
| --- | --- | --- |
| δ(v, d), δ_k | delay; depth of the k-th root | δ for a degree |
| deg v | the degree of v | δ(v) |
| τ | time of the first repeat | τ for a clock or a depth map |
| t(x) | the earliest tick of node x ([`causal.md`](rule/causal.md)) | τ(x) |
| depth | the map (v, d) → d ([`geometry.md`](rule/geometry.md)) | τ(v, d) |
| ℓ(x) | the detour distance max D(x) | |

Kronecker's δ_r (1 at the root) keeps its usual name.

## Diagrams
Draw a figure to go with any piece of reasoning, but add it to the repo only when it clearly
explains a single idea and a note says what that idea is: never out of context. Every other
figure goes to `build/`, since unused ones go stale and slow the work down (Max). A figure in
the repo has a source (its program and TikZ) and shows just enough for its idea. Name nodes by whatever makes that idea clearest.

Time runs down the page (and to the right for successive graphs). Nodes are
unfilled outline circles at true (id, depth) positions. A thicker outline on the node marks the next root; no second
circle goes round it.

Edges matter more than nodes, so:

- **Nodes are small and one size across a picture** (radius 11 with a name inside, 4 without).
  A longer name gets smaller text, never a bigger node. Past 6 letters or 80 nodes, drop the
  names and head the columns instead, or set the name beside the node.
- **Space nodes so every edge can be followed**, and tall enough rows that no edge passes
  through a node it does not join (`layout.row_height`).
- **Arrows are birth arrows** on every edge of a graph from a history (below).
- **Dead nodes are dashed** (unfilled if a figure fills its live nodes), with a legend entry.
  Any exception is stated on the drawing. A node that only looks dead because the picture is
  cut off at some depth is not dead.
- **Name the nodes or label the axes** (vertex columns and depth rows), whichever reads
  better in the picture.

These are the defaults of `mojo/figures/`: `scene.NODE`, `Scene.label`, `Scene.circle(dead=...)`, `Scene.dead_key`. `draw.mojo`
names nodes by their labels, each set beside a small node; with `--words` it writes depth
words inside.
Keep edges straight. Use colour only when it carries meaning. Avoid 3D.
Colouring edges by the graph they were born in is one option; it takes the place of
the orange copy edges.

Columns are the vertices of the previous graph, in one of these orders:

| Order | Rule |
| --- | --- |
| lexicographic (lex) | compare labels from the first digit; keeps nodes over the same vertex together |
| colexicographic (colex) | compare labels from the last digit; keeps nodes at the same depth together |
| span-minimizing | reorder to shorten edges; depends on the edges and the search, so not canonical |

Colex is the default. A drawing that uses another order says so.

A spring (force-directed) layout is another option. It has no columns and is not
canonical, so say so on the drawing and show depth by number or colour.

Arrows are birth arrows: the edges of this rule are undirected and depth already runs
down, so an arrow shows which way the edge was born. Use arrows for anything else (the
order of travel along a path, causes, a directed rule) only for a reason, and say it on the
drawing. A graph that is not from a history has no birth order, so its edges are plain.

Draw arrows unless there is a reason not to. A figure that departs from a convention
says why on the drawing or in its caption. `draw.mojo` dashes dead nodes unless given
`--no-dead`.

**Causal figures** (Max): causes and effects flow from top to bottom, and the figure says so.
Arrows along edges keep their birth direction, so some point up.

### LaTeX first
- **TikZ is the source of every diagram**, normally written by the Mojo tool (`mojo/draw.mojo`
  draws any history; `mojo/README.md` lists the figure programs). No diagram is drawn
  directly as SVG or PNG.
- **Render only when needed:** an SVG for a figure that a note shows (GitHub does not render
  TikZ), a transparent PNG for chat, nothing for a draft. `mojo run tasks.mojo figures` runs LaTeX only for
  figures whose TikZ changed.
- **The `.tex` of a note's figure is committed** beside its SVG (in `figures/tex/`), so a
  paper can use it without Mojo and a change shows which SVGs are stale. Drafts stay in
  `build/`, which git ignores.
- Two exceptions: the Mermaid flow charts in some notes, whose text GitHub renders itself,
  and a drawing too large for pdflatex, whose SVG is written from the same scene as its TikZ.

### Colours
Diagrams have a transparent background and must read on both light and dark pages
(checked on `#ffffff` and `#0d1117`). One fixed palette, with no theme switching:

| Use | Colour | Contrast on light / dark |
| --- | --- | --- |
| ink: text, node outlines, edges | `#848a93` grey | 3.5 / 5.4 |
| first accent: copy edges, a highlighted path | `#d2691e` orange | 3.6 / 5.2 |
| further accents, in this order | `#2f81f7` blue, `#a371f7` purple, `#2da44e` green | at least 3.2 on both |

- No background rectangle. Nodes have `fill="none"`, so edges stop at the circle's rim.
- Faint context edges are the ink grey at opacity 0.45.
- Do not use black, white or pale colours: each disappears on one of the two pages.
- A colour cannot reach more than about 4.4 on both pages at once, so keep text at
  12 px or larger. Names inside nodes are the exception: they shrink to fit.
- Mermaid blocks follow GitHub's theme by themselves; leave their colours unset.
