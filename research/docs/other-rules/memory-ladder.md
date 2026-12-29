# The memory ladder

2026-12-29. Max asked for a connection for the ladder of rules: a law picks the next vertex
from the last m it remembers, and a walk ends when the memory repeats.

**Rung m is a shift register on the graph, and its longest walk is a max flow: proved for
m = 2, 3, 4, checked by computer for m = 5, 6. Only rung 1, the current rule, has the NP-hard
longest walk of a general graph. Unbalanced line graphs do not bring the difficulty back.**

```mermaid
flowchart LR
  A["m = 1<br/>vertex<br/>paths: NP-hard"] --> B["m = 2<br/>directed edge<br/>Euler: a formula"]
  B --> C["m = 3, 4<br/>a flow (proved)"]
  C --> D["m ≥ 5<br/>a flow (checked)"]
  D --> E["whole past<br/>nothing repeats,<br/>no end"]
```

## 1. The rule, and how it unfolds

A **law** is a function f from the last m vertices to the next one, a neighbour or the same
vertex. Its walk ends when those m repeat, since from then on it is periodic. This is a
**feedback shift register** of order m (memory, not searched), with the graph saying which
letters may follow which. Its longest possible period on a complete graph is a
[de Bruijn sequence](https://en.wikipedia.org/wiki/De_Bruijn_sequence).

The walks of all laws are the walks in which every window of m is new, plus the step that
repeats. So **unfolding is the union of the orbits of all laws**, at every rung. Two ways to
merge them:

| Merged by | Rung 1 | G2, G3 at m = 2 | at m = 3 |
| --- | --- | --- | --- |
| (last vertex, length), as everywhere else in these notes | the current rule | 3, 23 | 4, 104 |
| (the memory, length) | the current rule | 3, 43 | 4, 603 |

Sizes are nodes along the always-origin history (checked). The theorems below are about the
walks, so they hold under both: a longest walk into one memory is a case of section 3.

**As one object.** Walks with stays are the vertex [shift](https://en.wikipedia.org/wiki/Subshift_of_finite_type)
of G, and rung m reads it in blocks of m (its higher block presentation; memory, not
searched). The infinite walks are the same at every rung. Only the moment of "I have been
here" changes.

## 2. Walks as trails

Call a run of m − 1 vertices a **state** and a run of m a **step** between two states. The
states and steps form the (m−2)-th [line digraph](https://doi.org/10.1007/BF02854581) of G
with a loop at each vertex, and a walk with no repeated window of m is a **trail** there: no
step twice. At m = 2 the states are vertices, G is balanced, and
[`repeat-rules.md`](repeat-rules.md), section 3, has the formula. From m = 3 the state graph
is unbalanced: state ab has deg a + 1 ways in and deg b + 1 ways out.

A set of steps is **balanced** when in and out agree at every state except the two ends. The
largest balanced set is a [min-cost flow](https://en.wikipedia.org/wiki/Minimum-cost_flow_problem)
(leave out as few steps as possible), found in polynomial time. A trail is balanced, so this
bounds the longest walk. The only question is whether the set holds together.

## 3. The longest walk is the flow

**Exchange** (every m). Take a largest balanced set F, closed up by one extra arc from end to
start. If two of its parts have states sharing a run p of m − 2 vertices, one has a step
x p y and the other x′ p y′. Replace them by x p y′ and x′ p y. These were unused, since
they join two parts. Balance and size stay, and two parts become one.

![Two walks through b become one](../../figures/memories/exchange.svg)

So one may assume that no two parts share a run of m − 2. Call these runs **middles**. A
state joins two middles, its first and its last m − 2 vertices. A state whose two middles are
not in one part is unused, so **a cycle through only such states could be added to F**, which
is impossible. It remains to show that all middles are in one part. G is connected.

- **m = 2.** The middle is empty, so there is one part.
- **m = 3.** Middles are vertices. For an edge ab, if a and b are not in one part, add the
  cycle aba, bab.
- **m = 4.** Middles are pairs. The stay aaaa could be added if unused, so aa is in a part.
  For an edge ab: ab and ba are in one part, or the cycle abab, baba could be added. And aa
  is in that part, or the states aab and baa are unused, each step of the cycle aaba, abaa,
  baab touches one of them, and it could be added. So all middles on edges at a vertex are in
  one part, and G is connected. ∎

**Theorem** (by hand). For m = 2, 3, 4, on every finite connected graph, the longest walk
from r to u with no repeated window of m is the largest balanced set, plus m − 2.

The exchange needs only that G is a graph. The added cycles need edges to run both ways, and
a stay (the case m = 4).

**Conjecture:** the same for every m. For m ≥ 5 the cycle that joins a^(m−2) to its
neighbours no longer has every step next to an unused state. Checked: on every end of every
rooted graph on at most 6 vertices (m = 3, 4, 5), at most 7 (m = 4), and on random graphs
with hubs (m = 4, 5, 6), the exchanges leave one part, which is a walk, checked step by step.

## 4. Every length, at rung 3

Let D(u) be the lengths of walks into u, L(u) its largest, A = |V| + 2|E|. The **pieces** are
the one-step stay aaa and the two-step cycle aba, bab of each edge. They are disjoint, A steps
in all. Let L′(u) be the longest balanced set that holds every piece.

**Theorem** (by hand). D(u) holds every length from dist(r, u) to L′(u), and from L(u) − |V|
to L(u).

*Proof.* **The top.** A largest balanced set holds every stay (an unused one could be added),
so the longest walk passes aaa at each vertex, and dropping one a shortens it by one.
**The bottom.** A shortest path uses no piece. Pieces in a connected order join it by the
exchange, giving every length from dist to dist + A. Now take the set behind L′: a simple
path P of states, the pieces, and simple cycles C1, C2, … of states. P with any pieces
touching it gives |P| to |P| + A, and |P| ≤ A. Add the cycles one at a time. To stay one part
after Ci, the pieces must join everything to the k vertices of Ci, which takes at most
2(|V| − k) of their steps, and every amount from there to A can be had. A cycle has length
ℓ ≤ k + 2e, with e ≤ |E| − (|V| − k) the edges among its vertices, so ℓ + 2(|V| − k) ≤ A.
The ranges therefore overlap. ∎

So **D(u) is the whole interval whenever L(u) − L′(u) ≤ |V| + 1**, which one flow checks. It
held on every end of every rooted graph on at most 7 vertices and on 400 graphs with hubs,
with L − L′ at most 10. Conjectured: always.

**The fourth graph at rung 3.** The condition holds on G3 (104 nodes), so G4 of the
always-origin history has exactly **342,459 nodes and 1,947,909 edges**, from 104 flows. Its
longest walk on G3 is 3316 steps. Search had given at least 24332 nodes.

## 5. What this connects, and what it does not

| Here | Elsewhere |
| --- | --- |
| rung m walk | trail in an iterated line digraph; a feedback shift register's orbit |
| longest walk | a longest sequence with distinct windows over a shift of finite type |
| complete graph | [de Bruijn sequences](https://en.wikipedia.org/wiki/De_Bruijn_graph), where the flow takes every step |
| this note | the case where the windows cannot all be used, because the graph is irregular |

[Moreno](https://arxiv.org/pdf/0711.1695) builds de Bruijn sequences for a shift of finite
type over the words whose periodic repetition is allowed, which keeps the graph balanced
(extract). We count every window, so ours is not. A search did not turn up the longest
walk for that case; this is not a claim that it is new.

**Easy longest walk, not a shortcut.** The flow is polynomial in |G|, and |G_k| is doubly
exponential. Rung 2 has a formula, so a word of k letters is checked in time polynomial in its
length. At rung 3 that would need a formula for the flow along the history. Open.

## Open

- m ≥ 5: one part, always.
- m = 3: L − L′ ≤ |V| + 1 always, so D(u) is an interval. m ≥ 4: which lengths occur.
- A formula for the flow at m = 3 along the always-origin history, and with it a word test.
  The symmetric bound Σ over directed edges ab of min(deg a, deg b) + 1 is where to start.
- The Lean proof of section 3.

## Reproduce

From `research/`: `mojo run -I mojo -I experiments experiments/window_flow.mojo` (about a
minute), `mojo run -I mojo mojo/test_windows.mojo` and
`mojo run -I mojo mojo/draw_memory_ladder.mojo`. The flow is
[`windows.mojo`](../../mojo/unfolding/windows.mojo).
