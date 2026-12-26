# Conventions

## Terms
| Term | Meaning |
| --- | --- |
| vertex / node | element of G / element of U(G, r), a pair (vertex, depth) |
| walk | from r, each step to a neighbour or stay |
| path, lasso | walk with no repeat; walk ending at its first repeat (staying counts) |
| incomplete, complete | general terms for walks under any stopping rule |
| origin | the node (r, 0) |
| delay | depth minus dist(r, vertex) |
| alive / dead | a path ends there / only lassos do |
| stay, echo | dead via a loop of length 1 / longer loops only |
| merge | node with two or more neighbours one depth earlier |
| copy, replay | the two reappearances of the old graph |
| history | sequence of root choices; anchored if each root is the old root plus one letter |
| fold | keep the graph-theory meaning; say "projection", not "shadow" or "fold" |

## Notation
- U(G, r); G_1 = one vertex; G_{k+1} = U(G_k, r_k).
- N[v]: closed neighbourhood. G°: G with a loop at each vertex.
- pi(v, d) = v (projecting along depth); iota(v) = (v, dist(r, v)).
- D(v): set of path lengths from the current root to v; l = max D(v);
  e = dist(r, v); M = 1 + max l over living neighbours.
- Histories as words: 0^w (stationary), 01^w, (01)^w.
- delta(v, d) means delay, except delta_r in Section 11, the indicator of the root.

## Diagrams
Time runs down the page (and to the right for successive graphs). Nodes are
unfilled outline circles at true (id, depth) positions. Thick ring: next root.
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
