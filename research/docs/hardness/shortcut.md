# Is there a shortcut? (task A)

2026-12-26. Question: can "is this depth word a node of G_k?" be answered much faster than
building G_k? This note proves what can be proved about unfoldings of arbitrary graphs, says
exactly what the question means for G_k, and lists what is known and unknown.

Under the repeated directed edge rule the answer is yes, with the same doubly exponential growth
([`repeat-rules.md`](../other-rules/repeat-rules.md), section 3). This note is about the current rule.

Status words as in [findings](../findings.md): **proved**, **checked** (computer, stated scope),
**conjectured**.

## 1. What "shortcut" can mean

![What a shortcut has to beat](../../figures/shortcut/cost.svg)

For a fixed history the graphs G_k are one sequence. The input to "is x a node of G_k?" is
the word x, of length k, so its size is **k**. Meanwhile |G_k| is doubly exponential in k
([Theorem D](../growth/rooted-growth.md)), and |G_(k+1)| ≤ |G_k|(|G_k|+1).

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

![Hamiltonian path in K becomes membership of one node](../../figures/shortcut/reduction.svg)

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
| tree | linear time, D(v) = {dist(r, v)} | one path to each vertex ([Theorem A](../other-rules/variants.md)) |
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
| if D(v) has no gaps from the origin, G_(k+1)'s nodes follow from the longest path ℓ(v) of each G_k vertex | conditional; the premise is open ([gaps](../paths/gaps.md)) |
| ℓ(v) for G_k: computable in time polynomial in \|G_k\| | **unknown**: no hardness (one graph per k), no algorithm |

## 5. What would settle more

1. **Explicit unfoldings.** Is the longest path (or Hamiltonian path) problem NP-hard on the
   class {U(G, r)}? A reduction has to make D_G easy to read while keeping a hard K inside U(G).
   Unfoldings are layered (edges join depth d to d + 1, a graph of the form
   "G° × time restricted to the sets S_d"), and when all D(v) are full intervals the graph
   is solid, and solid shapes are plausibly easy (not proved:
   [`shortcut.md`](shortcut.md), section 2), so a reduction likely needs thin
   sets S_d. Not found.
2. **A bridge from arbitrary graphs to a history.** Theorem 1's G need not occur in any G_k.
   Showing that some history realises arbitrary pieces (for instance any bipartite graph as a
   far region of G_k, with D computable there) would turn Theorem 1 into a statement about a
   history with the roots as input.
3. **A polynomial algorithm for the thin family.** The detour and U-turn lemmas ([limit](../growth/limit.md))
   give long paths cheaply in G∞; if they gave all of D(v) there, membership along 01^ω would
   be polynomial in the word. That is the exact recursion of task E.

Part 2, on roots as input, explicit unfoldings and easy vertices: [`shortcut.md`](shortcut.md).

Code: [`../mojo/check_shortcut.mojo`](../../mojo/check_shortcut.mojo), figures
[`../mojo/draw_shortcut.mojo`](../../mojo/draw_shortcut.mojo).

## Part 2: roots as input, explicit unfoldings, easy vertices

2026-12-26. Follows [`shortcut.md`](shortcut.md) (Theorem 1: computing U(G, r) from an
arbitrary G is NP-hard; G_k has unbounded treewidth). That result is mostly "longest path is
hard". This note goes at the rule itself. **Result: no theorem about histories in either
direction. Exact blocks for each route, three small proved facts, and one lead worth a proof.**

Status words as in [findings](../findings.md).

### 0. Fixing the question

**History.** A list r_1 = 0, r_2, …, r_(k−1), with r_i a node of G_i; G_(i+1) = U(G_i, r_i)
with arrows forgotten. A node of G_i is its depth word, i letters. **Query**: a word x.
**MEMBER-H**: is x a node of G_k?

**Input size.** Two honest measures, which differ a lot.

| Encoding | Size n | Contains |
| --- | --- | --- |
| anchored words in {0,1}\*: root = origin (letter 0) or stay leaf (letter 1), as in [`structure.md`](../rule/structure.md) | k | histories of the form H₀/H₁ only |
| arbitrary roots: each r_i written as i letters, each letter in binary | Σ i·⌈log₂(ℓ_i+2)⌉, at least k and up to about k·2^k | every history |

The second is exponential in k for the deep roots that matter, and a history then carries
up to Σ log₂|G_i| bits, which is ≥ 2^(k−519) by Theorem D. Counts so far (checked): root
sequences reaching G6 number 5948, against 1412 different G6.

**Upper bound (proved, standard).** |G_k| ≤ 2^(2^k). Deciding MEMBER-H by listing paths takes
time 2^(2^(2^(O(k)))), and a depth-first search needs space |G_k| bits, so 2^(2^(O(k))). In
terms of n this is the same or worse. **Lower bound: none.** "Hard" would mean a reduction,
for instance NP-hardness in n; that would still leave a gap to the upper bound of one or two
exponentials, so even the best realistic theorem leaves a lot open.

### 1. Route 1: the roots as input

**Fact 1 (proved, checked).** For two-coloured connected G and any root r, the nodes
(v, dist(r, v)) induce a copy of G in U(G, r). Also D_G(v) ⊆ D_U((v, dist v)): paths of the
copy are paths of U.

Proof. Two copy nodes (u, e(u)), (w, e(w)) are joined iff their depths differ by 1 and
w ∈ N[u] (the edge needs e(u) ∈ D(u), which holds). In a two-coloured graph, w ~ u gives
e(w) = e(u) ± 1, so the joined pairs are exactly the edges of G. ∎
Checked: 19,248 (graph, root) pairs on at most 6 vertices, `mojo/check_roots.mojo`.

**What this blocks.** An instance cannot be isolated. Whatever a root choice builds, all
later graphs contain it as an induced subgraph, and the sets D only **grow** along the
copy. A gadget that depends on a *missing* length (is d ∉ D(v)?) is the first thing later
steps can destroy. Hardness would have to live in the other end: **long** paths, near the
maximum length, which no later step makes shorter, only longer.

![G5 of 0^ω: almost every node has a longest path near the global one](../../figures/shortcut/zones.svg)

**What else blocks it.**

1. *Forgetting.* For anchored histories, the radius-R ball about the root after R letters 1
   does not depend on what came before ([`forgets_seed`](../rule/structure.md), Lean). Roots near the
   origin carry no information beyond the recent letters. Whether a deep root (a node far from
   the origin) forgets in the same way is open.
2. *No free choice of shape.* G_(j+1) is the unfolding of G_j, so the only freedom is one
   node per step. 1412 different G6 arise from 5948 root sequences; the shape is almost forced.
3. *Mismatch of sizes.* A history with n bits has |G_k| = 2^(2^(Ω(k))) nodes, with k at
   most n. A reduction from an NP-hard problem of size m needs a gadget of m vertices after
   about log log m steps, built by roots whose choices are only one node each.

**What would count as progress.** A family of histories whose G_k contains, for every
instance K of size m, a region whose Hamiltonian-type question equals K's, with k and
the roots polynomial in m. Nothing in the data points to this, and nothing rules it out.
This is the plan's question "Can a choice of roots compute?"; for 0/1 histories read near the root the answer is no ([`compute.md`](compute.md)).

### 2. Route 2: longest path on explicit unfoldings

Question: is longest path NP-hard on {U(G, r)} when the graph U is the input? Fact 1 says
every instance G is inside U(G, r), but the longest path lives in all of U, not in the copy.

**Blocks.**

- U(G, r) is layered: edges join depth d to d+1 only, with (v, d) present iff d ∈ D(u) for
  some u ∈ N[v]. If every D(v) is a full interval (parity step 2), U is a union of
  columns that are intervals in the product G° × ℕ. That is a *solid* shape. In grid
  graphs, Hamiltonicity is NP-complete in general (Itai, Papadimitriou, Szwarcfiter 1982)
  but polynomial for **solid** grid graphs, those without holes (Umans and Lenhart 1997).
  Whether the analogue holds for column-convex layered graphs is not known to me, and not
  proved here. If it does, hardness needs holes, which are gaps in D, and gaps are rare:
  none in G2 to G5, first at G6 ([`gaps.md`](../paths/gaps.md)).
- To realise a hard K inside U one needs D(v) both easy to know and thin, and a thin
  D(v) means G is nearly a tree. A cycle gives some vertices on it at least two
  lengths, and a graph rich enough to hold a hard K gives intervals.

So I found neither a reduction nor an algorithm. **Open**, with the lead that a polynomial
algorithm for gap-free unfoldings is plausible.

### 3. Route 3: when D(v) is easy

What is proved: for every vertex v of G∞ with t = dist ≥ 5, D(v) holds every length t, t+2, … up to at least 2t−6
([`limit.md`](../growth/limit.md), section 4, Detour lemma in Lean); and the U-turn lemma gives every
length d+1+2k at (u, d) whenever u lies at index d ≥ 8 on a path of length ≥ d+k+1.

**Observation (checked, 0^ω, root = origin).** Write e(v) for the distance, which is the last
letter of the word, and ℓ(v) for the longest path from the origin. In G5, with ℓ_max = 24
and e ≤ 8:

| ℓ(v) | 0 | 1 | 20 | 21 | 22 | 23 | 24 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| nodes | 1 | 1 | 3 | 9 | 17 | 19 | 9 |

So all but the two nodes nearest the origin have ℓ(v) within 4 of the maximum. D has no
gaps there. In G4 there is no such concentration (ℓ from 0 to 7, ℓ_max = 7), so this is a
fact about G5 only here. G6 was settled later, and it agrees ([`window.md`](../paths/window.md)).

**Question W (window), not an expectation.** The evidence here is one graph (G5) of one history (0^ω; G6 was checked later, [`window.md`](../paths/window.md)), and G4 of the same history does not show it. It also relies on D having no gaps from the origin, which is open ([`gaps.md`](../paths/gaps.md), section 7). Does it hold that, from some k on, for every node v of G_k with e(v) ≥ 2 in 0^ω,
ℓ(v) ≥ ℓ_max − c for a constant c, and D(v) is gap-free.

**Consequence of W with gap-freeness, by hand.** The children of x are
C(x) = 1 + ⋃_(u ∈ N[x]) D(u) ([`notation.md`](../rule/notation.md)). Then C(x) contains every value of
the right parity between 1 + min e(N[x]) and ℓ_max − c + 1, and none above ℓ_max + 1. So
whether (x, d) is a node of G_(k+1) is decided from the word, e and the single number
ℓ_max(G_k), for all d outside a window of about c/2 values below ℓ_max + 1. The whole
difficulty moves to **one number per level** and a constant window. That number is what the
plan calls the exact recursion: 0, 1, 2, 7, 24, 493. In G6 every node but the origin and one leaf is within 7 of the
maximum ([`path-lengths.md`](../paths/path-lengths.md)).

This does not make a shortcut: ℓ_max(G_k) is the longest path of a graph of doubly
exponential size and is not known to be computable fast. It does say where to look.

### 4. Summary

| Route | Result |
| --- | --- |
| roots as input | formalised (section 0); upper bound proved; hardness **not** shown. Blocks: the induced copy (Fact 1), D only grows along it, forgetting, and size mismatch |
| explicit unfoldings | no reduction, no algorithm. Lead: gap-free unfoldings are solid, and solid grid graphs are easy |
| easy vertices | observation in G5 (and G6, [`window.md`](../paths/window.md)), Question W, and what follows from it |

Next, in order of value: a polynomial longest-path algorithm for solid layered graphs (section 2) or
hardness for them; a history gadget that survives growth.

Code: [`../mojo/check_roots.mojo`](../../mojo/check_roots.mojo), figure code
[`../mojo/draw_shortcut.mojo`](../../mojo/draw_shortcut.mojo).

## Part 3: through the lattice

2026-12-29. Each G_k is a cut of the [unfolding lattice](../rule/lattice.md), so ask what the
cut looks like and whether D(u) can be read from the coordinates of u. **Result: no shortcut
found, and no proof of none. The cut has no part that is easy except the lower ends; all of its
difficulty is one function, the longest path ℓ, and ℓ is not locally determined (computed).**

### 1. The cut, column by column

A node of G_(k+1) is (x, d): x a node of G_k, d the last coordinate. Fix x and call its nodes in
G_(k+1) the **column** of x. By the rule the column holds the depths

- run A: d ∈ 1 + D(w) for the neighbours w of x. It has the parity of e(x).
- run B: d ∈ 1 + D(x), the stays. It has the other parity.

(Parities by two-colouring: D(w) has the parity of e(w) = e(x) ± 1.) The two runs never meet, so
**(x, d) with d of the other parity is a node of G_(k+1) exactly when d − 1 ∈ D(x)** (by hand).
So the stay-parity slice of one cut is the whole relation "is there a path of length n from the
root to x" of the graph before it:

> membership in G_(k+1), on the stay-parity points = path-length membership in G_k.

Unrolled: a path of G_k is a self-avoiding walk of lattice steps whose every node passes the
test one level down. Every quantifier is "there is a path", none is negated, so the statement is
one existential statement with witnesses nested k deep (the source of the NE bound in
[`complexity.md`](complexity.md)). A shortcut has to cut that nesting. There is no closed-form
part to split off: the lower end of every column is the copy (x, e(x)), and everything above it is ℓ.

**Checked.** In every column of G4, G5, G6 of 0^ω (computed from the exact D of G3, G4, G5), each
of the two runs is gap-free, so a column is two numbers per run and the cut is the table
(e(x), ℓ(x)) of G_k: nothing new for the size of the next graph, which
[`window.md`](../paths/window.md) already uses.

### 2. ℓ down a column: not monotone, and flat in steps

![l(u, d) down four columns of G6](../../figures/shortcut/profiles.svg)

The saved G6 table ([`path-lengths.md`](../paths/path-lengths.md)) gives ℓ(u, d), the longest path
to (u, d), for every node of G6 of 0^ω (lower bounds, exact at 1180 of 1189 nodes). Read down a
column (one parity at a time) ℓ is a **step function with few plateaus** that goes **down by 2
and back up**: in column 0.0.2.2.2 it is 488 for d ≤ 7, 486 for 8 ≤ d ≤ 19, 488 at 20, 489 at 21
and 486 again at 22. So ℓ is not monotone along the last coordinate, and a path to (u, d + 2) is
not made by lengthening one to (u, d). The levels are 486 to 493 over a column of up to 24 nodes.
Over all 59 columns there are only 112 changes of level (counting each parity separately) among
1130 steps down a column, so the plateaus are long.

### 3. Is a profile read off simple features? No (computed)

`experiments/lattice_cut.mojo`. A **feature** fixes the profile if no two columns with equal
features have different profiles. Columns of G_(k+1) over the 59 nodes of G5 (the case that
matters; G4 to G5 is the same with fewer):

| feature of u in G5 | values | columns that contradict |
| --- | --- | --- |
| e | 9 | 36 |
| e, ℓ | 16 | 23 |
| e, ℓ, degree | 30 | 8 |
| and the (e, ℓ) of each neighbour | 32 | 5 |
| and the degree of each neighbour | 39 | 3 |
| the last 3 letters of the word | 37 | 3 |
| the orbit of u (stable colour class, root marked) | 42 | 0 |

The orbit fixes the profile for a reason (an automorphism of (G5, root) lifts, so it preserves ℓ),
and it is the only feature here that does, with 42 classes for 59 nodes and **29** different
profiles. In G4 → G5 it is 10 classes and 9 profiles, in G3 → G4 4 and 4. So the table is
compressed only by symmetry and a little more, and a rule from a small neighbourhood of u fails
already at the first graph that is large enough to test. The largest change of ℓ across one edge
is 1, 3 and 21 in G3, G4, G5, so ℓ is not Lipschitz in any bounded function of the lattice distance.

### 4. What this says

| Statement | Status |
| --- | --- |
| stay-parity membership in G_(k+1) = path-length membership in G_k | **proved** by hand, from the rule; also **checked** on all 1457 (graph, root) pairs of G1 to G5 of every history, 1,676,508 node tests, no exception |
| runs of a column are gap-free | **checked**, G4 to G6 of 0^ω; G7 columns untested |
| ℓ is not monotone down a column, and has at most a few plateaus there | **checked**, G6 of 0^ω (lower bounds) |
| no feature of radius 2 in G_k, and no 3-letter suffix of the word, fixes a profile | **checked**, G5 → G6 of 0^ω |
| a shortcut by reading D(u) from coordinates | **not found**; the nesting of section 1 would have to collapse |
| a proof that there is none | **out of reach** for a fixed history, as in section 1 of Part 1 |

Where this points: the open data is the **thresholds** (where a column's plateau changes). In
the columns above the early ones sit at d = 4, 6, 8 and the late ones at 20 to 22. A rule that
gave them from ℓ_5 of the neighbours would be a recursion for ℓ_6 in terms of ℓ_5, which is what
a shortcut would be. Not found: with e, ℓ and the degrees of the neighbours it does not close
(section 3). Next: the same table for G7 (9 lengths of G6 are still open, so only partly), or a
proof for the cut of a tree-like graph, where the table is explicit.

Code: [`../../experiments/lattice_cut.mojo`](../../experiments/lattice_cut.mojo), figure
[`../../mojo/draw_cut_profiles.mojo`](../../mojo/draw_cut_profiles.mojo).
