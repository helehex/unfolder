# Is there a shortcut? (task A)

2026-12-26. Question: can "is this depth word a node of G_k?" be answered much faster than
building G_k? This note proves what can be proved about unfoldings of arbitrary graphs, says
exactly what the question means for G_k, and lists what is known and unknown.

Under the repeated directed edge rule the answer is yes, with the same doubly exponential growth
([`memories.md`](memories.md), section 3). This note is about the current rule.

Status words as in [findings](findings.md): **proved**, **checked** (computer, stated scope),
**conjectured**.

## 1. What "shortcut" can mean

![What a shortcut has to beat](../figures/shortcut/cost.svg)

For a fixed history the graphs G_k are one sequence. The input to "is x a node of G_k?" is
the word x, of length k, so its size is **k**. Meanwhile |G_k| is doubly exponential in k
([Theorem D](rooted-growth.md)), and |G_(k+1)| ≤ |G_k|(|G_k|+1).

| Method | Time, in k | Known |
| --- | --- | --- |
| build G_(k+1) from G_k by listing all self-avoiding paths | exponential in \|G_k\|, so 2^(2^(2^O(k))) | what the code does; checked: 548,759 paths for G5 → G6, about 10^22 (estimate) for G6 → G7 |
| same, by dynamic programming over subsets (D(u) by (set, end) states) | 2^\|G_k\| · poly, still triple exponential in k | proved (standard) |
| the same space | \|G_k\| bits for a depth-first search, doubly exponential in k | |
| a shortcut | polynomial in k | **unknown** |
| "fast" in the weaker sense: polynomial in \|G_k\| | doubly exponential in k, yet far below the line above | **unknown**, see 2 and 4 |

Two consequences for how a theorem must be stated.

- For one history there is one language {x : x node of G_|x|}. Any proof that it is not
  in P is a lower bound for an explicit language, which is out of reach without a
  reduction. So the honest forms of the claim are *relative*: hardness when the roots
  are part of the input, or hardness of a step on a class of graphs.
- Hardness of a step for **arbitrary** graphs (section 2) says nothing about G_k by
  itself, since G_k is one thin family. It says the shortcut, if it exists, must use what
  is special about the graphs of a history.

## 2. Arbitrary G: the step is NP-hard (proved, checked)

Recall (the rule): (v, n) is a node of U(G, r) exactly when n = 0 and v = r, or some
u ∈ N[v] has a self-avoiding path from r of length n − 1. Here N[v] includes v, because a
walk may stay.

**Lemma 1.** If G has n vertices, then (v, n) is a node of U(G, r) exactly when G has a
Hamiltonian path from r that ends in N[v].

Proof. A path of length n − 1 has n vertices, so it visits every vertex, and its end u is in
N[v] by the rule. Conversely such a path, followed by one step to v (a stay if u = v),
is a path or a lasso of length n. ∎

**Theorem 1.** The following are NP-complete, with G (and r, v, n) as input, even for
bipartite G:

1. Is (v, n) a node of U(G, r)?
2. Does U(G, r) have a node at depth n = |V(G)|? Equivalently: is the number of
   layers of U(G, r) at least |V(G)| + 1? (So the height of U(G, r), which is
   1 + the longest path length from r, is NP-hard to compute.)

![Hamiltonian path in K becomes membership of one node](../figures/shortcut/reduction.svg)

Proof. In NP: guess the path. Hardness of 1: take a graph K, two vertices r ≠ t, and decide
whether K has a Hamiltonian path from r to t. That is NP-complete (Garey and Johnson,
GT39 for the version with given ends; also for bipartite K, because Hamiltonian cycle is
NP-complete there and a cycle through a vertex x becomes an x′–x″ path after splitting x).
Let G be K with a new vertex t′ joined to t only, so n = |K| + 1 and G is bipartite when K
is. By Lemma 1, (t′, n) is a node iff G has a Hamiltonian path from r ending in
N[t′] = {t′, t}. Such a path must end in t′ (if it ended in t, then t′, which has one
neighbour, would be an inner vertex), and then it goes through t just before. So the node
exists iff K has a Hamiltonian path from r to t. Hardness of 2: take G as before; a
Hamiltonian path from r of G is exactly this. ∎

**Checked.** `mojo run -I mojo mojo/check_shortcut.mojo`: for every labelled graph K with at
most 6 vertices (2, 8, 64, 1024, 32768 graphs for n = 2 … 6), the node (t′, n + 1) of
U(K + t′, 0) exists exactly when K has a Hamiltonian path 0 → n − 1; and Lemma 1 holds for
every vertex v (196,608 node tests at n = 6). No exception.

**Corollary.** Unless P = NP, there is no polynomial algorithm that computes U(G, r), the
sets D(v), or the depth of U(G, r), from G alone. Each step of a history is a computation
of this kind. So any shortcut must rest on the structure of the graphs G_k, not on the rule
alone.

Remark. Theorem 1 is about computing U from G. The question one level up, *given U(G, r)
as an explicit graph, is the longest path in it hard?*, is a different problem and is **not
settled** here (section 5).

## 3. Where the step is easy (proved, standard) and why G_k leaves

| Class of G | Computing U(G, r) | Why |
| --- | --- | --- |
| tree | linear time, D(v) = {dist(r, v)} | one path to each vertex ([Theorem A](variants.md)) |
| treewidth ≤ w | polynomial for fixed w | exact-length path through a tree decomposition: states record how the path pieces connect and the length so far, w^O(w) · n² states per bag (the usual Hamiltonian-path dynamic programme with a counter) |
| anything | NP-hard (Theorem 1) | |

The tractable class does not contain the graphs of a history for long.

**Proposition 2 (from Theorem D).** For every history, tw(G_k) → ∞ doubly exponentially:
G_k contains L(80x, 16x), x = 2^(2^(k−519)), which contains a grid of side about 8x
(read the lattice in the coordinates (i+y)/2 and (i−y)/2). ∎

So the dynamic programme over tree decompositions is unavailable from k = 519 on, where its
cost is exponential in a doubly exponential width.

**Checked** (greedy upper bound, min-degree elimination, 0^ω): the width of G3 … G6 is at
most 1, 2, 4, 47 for 5, 12, 59, 1189 nodes. The fifth value is a bound, not the treewidth.
The jump from 4 to 47 is what the proposition predicts: lattices appear early.

## 4. Known and unknown for G_k

```mermaid
flowchart TD
  A["rule on arbitrary G:<br/>NP-hard (Theorem 1)"] -->|"says nothing yet about"| B["one thin family G_k"]
  B --> C["G_k contains grids,<br/>treewidth doubly exponential (Prop. 2)"]
  C --> D["no bounded-width algorithm"]
  B -.-> E["gap-free from the origin?<br/>(open) would give D(v) = [e, l] step 2"]
  E -.-> F["then only l(v), longest path,<br/>is needed: still no algorithm"]
  B -.-> G["history as input:<br/>is membership hard? (open)"]
```

| Statement | Status |
| --- | --- |
| computing U(G, r) from G is NP-hard | **proved** (Theorem 1), checked n ≤ 6 |
| time exponential in \|G_k\| suffices (triple exponential in k) | proved, standard |
| tw(G_k) unbounded, so no bounded-treewidth shortcut | proved (Proposition 2) |
| a polynomial-in-k algorithm for membership in G_k, some history | **unknown**, nothing found |
| a proof that none exists | **out of reach** for a fixed history without a reduction (section 1) |
| membership is hard when the roots r_1, …, r_(k−1) are input | **unknown**; needs a history that encodes an instance, which is the plan's "history as program" |
| if D(v) has no gaps from the origin, G_(k+1)'s nodes follow from the longest path ℓ(v) of each G_k vertex | conditional; the premise is open ([gap-origin](gap-origin.md)) |
| ℓ(v) for G_k: computable in time polynomial in \|G_k\| | **unknown**: no hardness (one graph per k), no algorithm |

## 5. What would settle more

1. **Explicit unfoldings.** Is the longest path (or Hamiltonian path) problem NP-hard on the
   class {U(G, r)}? A reduction has to make D_G easy to read while keeping a hard K inside U(G).
   Unfoldings are layered (edges join depth d to d + 1, a graph of the form
   "G° × time restricted to the sets S_d"), and when all D(v) are full intervals the graph
   is solid, and solid shapes are plausibly easy (not proved:
   [`shortcut-histories.md`](shortcut-histories.md), section 2), so a reduction likely needs thin
   sets S_d. Not found.
2. **A bridge from arbitrary graphs to a history.** Theorem 1's G need not occur in any G_k.
   Showing that some history realises arbitrary pieces (for instance any bipartite graph as a
   far region of G_k, with D computable there) would turn Theorem 1 into a statement about a
   history with the roots as input.
3. **A polynomial algorithm for the thin family.** The detour and U-turn lemmas ([limit](limit.md))
   give long paths cheaply in G∞; if they gave all of D(v) there, membership along 01^ω would
   be polynomial in the word. That is the exact recursion of task E.

Part 2, on roots as input, explicit unfoldings and easy vertices: [`shortcut-histories.md`](shortcut-histories.md).

Code: [`../mojo/check_shortcut.mojo`](../mojo/check_shortcut.mojo), figures
[`../mojo/draw_shortcut.mojo`](../mojo/draw_shortcut.mojo).
