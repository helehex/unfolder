# Graph Unfolding: working document

Dec 24, 2026 · @Max Brylski

## 1. The rule: walks and lassos

**Unfold a graph about a root by replacing every lasso with a straight path.** A walk starts at the root r. Each step moves to a neighbour or stays put. In general, a walk under a stopping rule is incomplete (still running) or complete (stopped). Under this rule, those are paths and lassos.

| Walk | Meaning | Pattern | Condition |
| --- | --- | --- | --- |
| Path | self-avoiding | `!x*->x->!x*` | holds for **every** x on the walk |
| Lasso | self-touching | `!x*->x->!x*->x` | exactly **one** x repeats, as the last step |

```latex
\begin{aligned}
\text{walk:}\quad & v_0 = r,\; v_1,\dots,v_n, \qquad v_{i+1}\in N[v_i] \;\; (v_i \text{ and its neighbours})\\
\text{path:}\quad & v_i \neq v_j \;\text{ for all } 0\le i<j\le n\\
\text{lasso:}\quad & v_0,\dots,v_{n-1} \text{ distinct and } v_n\in\{v_0,\dots,v_{n-1}\}
\end{aligned}
```

Both patterns describe a walk that starts at r. The two conditions are needed: the pattern for one x says nothing about the other vertices. The repeated x may be r itself.

**Lasso**: a complete walk under this rule, a tail followed by one loop. A loop of length 1 is a stay, length 2 is a step back, and longer loops go round a cycle. The term is used this way in model checking.

**Replacement rule:** the walk `r -> v1 -> ... -> vn` becomes the path `(r,0) - (v1,1) - ... - (vn,n)`. Equal pairs are the same node. Lassos are enough, because every path can be extended to one.

![Three lassos on a square and the paths they become](../figures/lasso.svg)

## 2. Unfolding

**Unfolding G about r turns every lasso into a straight path, then merges equal (vertex, depth) pairs.** Write U(G, r) for the result, the unfolding up to repetition.

![Unfolding a square: its 22 paths and lassos form a tree, and merging equal (end, depth) pairs leaves 15 nodes](../figures/rule.svg)

Repeating this from a single vertex builds a new graph each step. Below, the next root is always the origin, the node (r,0) (the stationary history 0^ω, Section 6). Each graph has a copy of the one before along the shortest paths from its origin. In the diagrams, depth goes down the page. Their arrows are birth arrows (Section 5), so some point up.

![The stationary history from G1 to G4, laid out by previous vertex across and depth down. Orange edges are the copy of the previous graph and the thick ring is the next root.](../figures/stationary.svg)

The sizes run 1, 2, 5, 12 nodes and 0, 1, 4, 13 edges. The next step, G5, already has 59 nodes and 79 edges.

- A **vertex** lives in G. A **node** lives in U(G, r) and is a pair (vertex, depth).
- A node’s **depth word** is its vertex’s word followed by its depth: vertex `00` at depth 2 is `002`. Use dots if a depth reaches 10. This document names nodes by depth words, because its arguments are about depths. The node’s **label**, its standard name in the [total unfolding](total-unfolding.md), is a list of times; in each graph the two differ by one vector ([names](notation.md#names-lists-of-times)).

```latex
\begin{aligned}
S_d &= \{\, v : \text{a path of length } d \text{ ends at } v \,\}\\
E\big(U(G,r)\big) &= \big\{\, \{(u,d),\,(w,d+1)\} : u\in S_d,\; w\in N[u] \,\big\}
\end{aligned}
```

## 3. Projection

**Projecting U(G, r) along depth gives back G, the graph it came from. It can land on G itself, or on the copy of G inside U(G, r).**

**Projecting a graph along some of its coordinates**: the map π\_J drops the coordinates in J. It sends each node to the vertex with the remaining word, and each edge to an edge or a single vertex. Here λ\_i(x) is the i-th coordinate of x’s word. Depth is the last coordinate, and π projects U(G, r) along it, giving G. A **section** ι goes back, with π ∘ ι = identity: it sends each vertex of G to its copy node. So P = ι ∘ π also projects along depth, but onto the copy of G: it moves (v,d) to (v, dist(r,v)), and P ∘ P = P. The section keeps edges because every graph in a history is two-colourable, so neighbours sit at distances from r that differ by exactly 1.

```latex
\begin{aligned}
\pi_J &: G \twoheadrightarrow G/{\sim_J}, \qquad x\sim_J y \iff \lambda_i(x)=\lambda_i(y)\;\; \forall i\notin J\\
\pi(v,d) &= v, \qquad \iota(v) = \big(v,\operatorname{dist}_G(r,v)\big), \qquad \pi\circ\iota = \mathrm{id}_G\\
P &= \iota\circ\pi, \qquad P\circ P = P
\end{aligned}
```

Any graph whose vertices carry coordinate labels can be projected along any of those coordinates. Call a labelling **compatible** if every edge changes a final run of coordinates by ±1 each. Unfoldings are compatible, and projecting a compatible graph along some coordinates gives a compatible graph (proved).

| Operation | Result | Status |
| --- | --- | --- |
| Project U(G, r) along depth (its last coordinate) | G, with the copy as section | proved |
| Project U(G, r) along an earlier coordinate | not the previous graph | checked: `0^ω` history, up to G6 |
| Project U(G, r) along depth, then unfold again | the same graph if r is remembered; projection alone forgets r | follows from the rule |

So unfolding G and then projecting along depth returns G. In the other order, unfolding again after projecting returns the same graph only with the same root, which the projection forgets. Whether U(G, r) **without labels** still determines G and r is open.

## 4. Node kinds and parity

**A node’s kind says how walks reach it.** Its **delay** is its depth minus the distance from r to its vertex.

```latex
\delta(v,d) = d - \operatorname{dist}_G(r,v) \;\ge\; 0
```

| Kind | Made by | Delay |
| --- | --- | --- |
| Alive | a path, so walks continue from it | even |
| Stay | only lassos with a loop of length 1 | odd |
| Echo | only lassos with longer loops | even, 2 or more |

The **copy** nodes are those with delay 0, all of them alive. Stay and echo nodes are dead: no walk continues from them.

![A forked tree and its unfolding, with each node marked as copy, stay or echo.](../figures/glossary.svg)

**Parity** means odd or even. Every unfolding can be coloured in two colours so that neighbours always differ: colour by depth, since each edge changes depth by 1. So let G be a graph in a history. Then:

1. Each move flips the colour. A stay does not.
2. So the colour of v tells whether a walk to v made an odd or even number of moves. That matches the distance from r.
3. A stay ends a walk, so a walk has at most one.
4. So the delay is odd exactly when the walk ended with a stay.

```latex
d \equiv \begin{cases} \operatorname{dist}(r,v) \pmod 2 & \text{if the walk never stayed}\\ \operatorname{dist}(r,v)+1 \pmod 2 & \text{if it ended by staying} \end{cases}
```

Therefore every odd-delay node is a dead end with a single neighbour (proved).

## 5. Edges and their signatures

**An edge has no direction of its own, but it has a signature, and an arrow is one way of reading it.** The signature lists how each coordinate λ2 … λk changes: `0`, `+` or `−`. Reversing the edge swaps `+` and `−`; both spellings are the same edge.

Every signature is some zeros followed only by `+` and `−` (proved, for every history). The proof takes one line: a new edge either changes depth alone, or extends the signature of an older edge by one place.

```latex
\sigma(a,b) = \lambda(b)-\lambda(a) \in \{0\}^{\,j-2}\times\{-1,+1\}^{\,k-j+1}, \qquad \sigma(b,a) = -\sigma(a,b)
```

| Reading | Arrow points where | Meaning |
| --- | --- | --- |
| Birth arrow | the first coordinate that changes increases | direction inherited from when the edge appeared |
| Causal arrow | the last coordinate (depth) increases | which end is reached first in this graph |
| Level-i arrow | coordinate λi increases | the direction as seen at level i |

The **birth level** is where the signature first becomes non-zero. For example, `0022 – 0111` has signature `+−−`. Its birth arrow runs `0022 → 0111`, and its causal arrow runs the other way.

![G4 of the always-0 history with every edge's signature, arrows read at birth](../figures/signature.svg)

**Birth node (proved, for every history):** the longest common prefix x of an edge's two endpoints is the vertex that first made the edge, by staying. If the birth level is j, then x has j−1 digits, so it is a node of G\_{j−1}, and the edge was born in Gj. In the example, `0022 – 0111` shares only `0`, and it descends from `00 – 01`, born when `0` stayed.

Proof, by induction along the history. An edge of U(G, r) is (u,d) – (w,d+1) with w in N[u]. If w = u, it is new, and its words `ud` and `u(d+1)` share exactly u. If w ≠ u, it lifts the edge u – w of G, and `ud` and `w(d+1)` share exactly what u and w share. So lifting never changes the prefix.

Cutting both endpoints to j digits gives the birth edge itself, (x,d) – (x,d+1), so the words also say at which depth x stayed. In the tree of words, where π steps to the parent, x is the lowest common ancestor of the two ends.

```latex
x = \operatorname{lcp}(a,b), \qquad j = |x|+1, \qquad \{a_1\ldots a_j,\; b_1\ldots b_j\} = \{xd,\; x(d{+}1)\}, \quad d=\min(a_j,b_j)
```

![G4 of the always-0 history, each edge labelled by its birth node and coloured by the graph it was born in](../figures/birth.svg)

For the stationary history, counted by computer on G5:

| Born in | Birth nodes | Edges of G5 |
| --- | --- | --- |
| G2 | `0` | 16 |
| G3 | `00`, `01` | 6 + 10 = 16 |
| G4 | `000`, `001`, `011`, `002`, `012` | 2 + 4 + 4 + 6 + 6 = 22 |
| G5 | the 12 nodes of G4 | 25 |

The rule was also checked by computer against births tracked step by step: every choice of roots up to G5, and G6 of `0^ω` and `01^ω`.

## 6. Histories

**A history is the sequence of chosen roots, a path through the space of graphs.** G1 is one vertex, and each next graph unfolds Gk about a root rk. The root is a node of Gk, so its depth word has k digits.

```latex
G_1 = \bullet, \qquad G_{k+1} = U(G_k, r_k), \qquad r_k \in V(G_k)
```

There are three ways to write one:

| Form | Example | Meaning |
| --- | --- | --- |
| List | `0 → 00 → 002` | every root, in order |
| Rule | rk = `0 1^(k−1)` | a formula for the k-th root |
| Word | `(01)^ω` | rk is the first k letters of an endless word |

Here `x^n` repeats x n times and `x^ω` repeats it forever. The word form only fits **anchored** histories, where each root is the old root plus one digit.

| Informal name | Word | Roots |
| --- | --- | --- |
| always 0 | `0^ω` | 0, 00, 000, … |
| always 1 | `01^ω` | 0, 01, 011, … |
| 01 repeating | `(01)^ω` | 0, 01, 010, … |

The first digit is always 0, the single starting vertex.

![All root choices up to G4. Colour links a root on G3 to the graph it produces.](../figures/space.svg)

One step further there are 39 distinct G5: 10, 9, 9 and 11 new ones from the four G4 above.

## 7. Copies, replays, diamonds

**The old graph always reappears as a copy, and often a second time as a replay.**

- **Copy (always, proved):** the delay-0 nodes form an exact copy of the old graph, with r at the new origin. It is the image of the section ι, so P = ι ∘ π projects the whole unfolding onto it.
- **Replay (conditional):** suppose Gk contains a copy of Gk−1 that puts the new root rk where the old root rk−1 was. Unfolding that part rebuilds Gk inside Gk+1, a second appearance besides the copy. This works because unfolding part of a graph gives part of its unfolding.

```latex
\begin{aligned}
\text{copy:}\quad & v \mapsto \big(v,\ \operatorname{dist}_G(r,v)\big)\\
\text{replay:}\quad & H\subseteq G,\; r\in H \;\Rightarrow\; U(H,r)\subseteq U(G,r)
\end{aligned}
```

A replay is not guaranteed. Of the 39 distinct histories that produce G5, 29 have one and 10 do not.

![History 0, 00, 002: copy in orange, replay in blue, merge in purple](../figures/seq_002.svg)

**Diamond rule (proved):** let a path end at w after m steps, with two unvisited neighbours u1 and u2. The unfolding then contains the 4-cycle `(w,m) – (u1,m+1) – (w,m+2) – (u2,m+1)`. A branch unfolds into a diamond.

## 8. Causal structure

**The causal graph has the events as its nodes: each edge made by a step, and each jump.** A step is caused by the walk to its tip and, unless it stays, by the edge it walks in the graph before ([the note on causal order](causal.md), section 1). What follows is the same order counted by the nodes the events make.

**A node can be built once its causes exist: the vertex it projects to, and any one living neighbour one depth earlier.** The root node (r,0) needs only r. \
\
A **merge** is a node with two or more neighbours one depth earlier, so two or more possible causes. A node (v,d) needs its **projection** π(v,d) = v in the old graph, and any one of those neighbours. Causes of this “all of these, and any one of those” kind are called or-causality in the theory of event structures.

```latex
\text{cause}(v,d) \;=\; v \;\wedge \bigvee_{u\,\in\, N[v]\cap S_{d-1}} (u,d-1) \qquad (d\ge 1)
```

![The causal graph of one random walk: the edges and jumps it cannot be made without](../figures/causal/walk-causal.svg)

[The note on causal order](causal.md), "The causal graph of a walk", explains this figure.

A node of Gk is at level k. A cause is always at an earlier level, or at the same level and an earlier depth, so there are no causal loops. For the stationary history more is true: t = level − 1 + depth, the last entry of a node’s label, puts every cause strictly earlier (proved), so all nodes with the same t can be built in parallel. This is the **asynchronous property**. For other histories the clock needs one correction: each step adds the depth of its root. [The note on causal order](causal.md) has the theorem, what follows from it, and edge signatures.

## 9. The limit of 01^ω

**The history `01^ω` settles to a limit around its moving origin (proved).** The new root is a dead end hanging off the old origin. A walk of R+1 steps from it therefore gets no farther than R from the old origin. So radius R+1 of the next graph, with its new root marked, depends only on radius R of this one with its root marked, and each step fixes one more radius.

![The always-1 history from G2 to G6. The settled part is orange.](../figures/settle.svg)

In every unfolding each edge changes depth by 1, so a node’s distance from the origin is its depth. In this history a ball of radius R in the next graph is therefore built from the ball of radius R−1 in this one, by a fixed map F. Call the limit G∞ and the stay leaf at its origin ℓ.

```latex
\begin{aligned}
B_R(G_{k+1}) &= F\big(B_{R-1}(G_k)\big)\\
B_{k-2}(G_k) &\cong B_{k-2}(G_{k+1}) \qquad (B_R = \text{ball of radius } R \text{ about the origin})\\
G_\infty &\cong U(G_\infty, \ell)
\end{aligned}
```

- **Convergence (proved):** this is convergence in the local topology of rooted graphs, where two graphs are close when they agree on a large ball.
- **Locally finite (proved):** every ball of G∞ is a ball of some finite Gk. The degrees are unbounded (proved): a copy node has all the neighbours its vertex had, plus its stay, and G∞ contains a copy of itself (below). Within radius 10, excluding the boundary, the largest degree is 43.
- **Fixed point (proved):** unfolding G∞ about ℓ gives G∞ back, because both are locally finite and have the same ball of every radius.
- **Self-similar (proved):** so by the copy theorem G∞ contains a copy of itself, with ℓ at the copy’s origin and the old origin one depth later. Projecting along depth also maps G∞ onto itself.

The number of nodes at each depth, checked by computer:

| Depth | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Nodes | 1 | 2 | 3 | 5 | 9 | 15 | 27 | 55 | 108 | 210 | 421 |

The growth rate is exactly 2 (proved): see [the note on the limit graph](limit.md), which
also has the terms to depth 16 and a conjectured closed form.

## 10. What we know

| Result | Status |
| --- | --- |
| Every history nests: each graph contains a copy of the one before | proved |
| Size at least doubles at every step | proved |
| An edge's birth node is the longest common prefix of its endpoints | proved |
| A tree with n ≥ 2 vertices and L non-root leaves unfolds to cycle rank L−1, delays at most 2 | proved |
| A delay of 3 or more needs a cycle in the old graph | proved |
| Distinct root choices giving G2 … G6: 1, 1, 4, 39, 1412, all different graphs | checked by computer |
| Root and old graph recoverable from the unlabelled unfolding: all 276 connected rooted two-colourable graphs up to 7 vertices | checked by computer |

```latex
\text{tree:}\quad |V| = 2n+I, \quad |E| = 3n-2, \quad \beta_1 = L-1 \qquad (I = \text{vertices with children},\; L = n-I)
```

## 11. Framework: depth words

**A node is a word of depths, and three numbers give all its children when its path lengths have no gaps (not so at every root). The bullets below are for 0^ω; moving origins follow further down.**

- The node x in Gk at depth d gives the node xd in Gk+1. Its name is the list of depths taken so far.
- π deletes the last letter. ι repeats it. So π ∘ ι = identity.
- The last letter e of a node is its distance from the origin (proved). The [picture of G1 to G4](#2-unfolding) shows these words.

### One step as one equation

Let P and L count paths and lassos by end vertex, with z marking length, and let A be the adjacency matrix of G. Every walk is a path extended by one step, so:

```latex
P + L = \delta_r + z\,(I + A)\,P
```

Here δ\_r is 1 at the root and 0 elsewhere. The same step can be read with different arithmetic:

| Arithmetic | What the step tells you |
| --- | --- |
| true / false | which depths occur at each vertex |
| ordinary counting | how many walks end at (v, d) |
| max-plus | the deepest node over each vertex |
| min-plus | the distance from r |

The equation relates paths to lassos. It does not by itself say which walks are paths.

### The letter rule

For x in Gk, let D(x) be the set of lengths of paths from the origin to x, and ℓ the largest. It is never empty, because a shortest path reaches x. **Gap-free:** D(x) = {e, e+2, …, ℓ}. This was conjectured for every graph and root; it is **false** in general from G6 on (checked in Lean with `native_decide`; [`gap-free.md`](gap-free.md)), and open for D measured from the origin. Let M be 1 plus the largest ℓ among the neighbours of x.

**If D is gap-free, then (proved)** xd is a node exactly when d is one of e, e+2, …, M, or one of e+1, e+3, …, ℓ+1. Proof: the second range is D(x) shifted by one (walks that end by staying). The first is the union of the neighbours’ sets shifted by one, and each of those starts at e or e+2, with at least one starting at e. At the root, d = 0 is the node itself.

![Node 0022 in G4: e = 2, ℓ = 6, M = 8 (The letter rule on one node)](../figures/letter_rule.svg)

- **Evidence:** no gaps in any of the 1457 (graph, root) pairs, counted up to symmetry, with graphs G1 to G5 of any history (all paths enumerated). G6 of 0^ω has none from its origin ([`path-lengths.md`](path-lengths.md)). In G6 of 01^ω, none below length 320 (each length has an explicit path).
- **Special to this setting:** not every unfolding is gap-free. Unfolding a hexagon leaves a gap.
- **False:** unfolding does not preserve gap-freeness (the domino), and G6 has gaps from some roots.

### Moving origin

For 01^ω the root of the next unfolding is the stay leaf on the origin. Words still record depths, now measured from that root.

- A walk from the leaf must pass through the origin first. So every path length is one more than from the origin, and e = last letter + 1 (e = 0 at the root itself).
- The letter rule is unchanged, with D(x) measured from the root. Its two-range form needs D(x) to have no gaps from that root, which is open.
- Define Φ by sending 0 to 01 and xd to Φ(x)d. It inserts a 1 after the leading 0. Because U acts on root-keeping embeddings, each Φ is such an embedding, by induction.
- The colimit along Φ is the limit graph G∞, and unfolding it about its root gives it back (every path is finite). This is the initial algebra of the step (G, r) → (U(G, r), stay leaf). Local finiteness still needs the ball argument of Section 9.

![The map Phi embeds G2 into G3 root to root (Φ for the history 01^ω)](../figures/phi.svg)

### Where the difficulty goes

The deepest letter in Gk+1 is 1 plus the longest path in Gk (proved). The longest paths in G1 … G6 are 0, 1, 2, 7, 24 and 493 ([path lengths](path-lengths.md)). So the rule is short, but its numbers are longest-path lengths, which we have no shortcut for. G7 therefore has depth 494 and about 566,000 nodes, about 283,000 of them living.

For 01^ω the longest paths from the root in G1 … G6 are 0, 1, 3, 7, 17 and at least 141.

### Functorial facts

Section 2 draws the first two steps. The third is that (vertex, depth) pairs sit inside
G° × ℕ.

- U acts on embeddings that keep the root. It does not extend to all graph homomorphisms.
- π commutes with those embeddings. ι does so when they also preserve distances.
- (U, π) is a copointed endofunctor. The comonad law U(π) ∘ δ = id cannot even be stated, because π does not keep paths as paths, so U(π) is undefined: at G4 of 0^ω, U has a path longer than any node of the graph before allows.
- The tree of walks alone never creates a cycle when iterated. Every cycle comes from gluing.
- For 0^ω the origin gains a neighbour at every step, so there is no locally finite limit. The colimits along ι and along Φ (inserting 0 after the leading 0) both exist; they are not isomorphic ([structure](structure.md), section 2). An earlier version of this section called the ι colimit the limit graph. Endless words along π form a Cantor set (short argument, not formalised).

## 12. Terms to decide and open questions

| Idea | Proposed | Alternatives |
| --- | --- | --- |
| Old-graph element / new-graph element | vertex / node | one word for both |
| Old graph reappearing | copy and replay | two kinds of embedding |
| The whole operation | unfolding up to repetition | merged unfolding |
| Fold | keep the graph theory meaning: if N(u) ⊆ N(v) with u ≠ v, send u to v. This projects G onto G − u | “simple fold”, another established use: identify any two vertices at distance 2 |

“Unfolding” in computer science usually means expanding a graph into a tree with no merging. This rule merges equal (vertex, depth) pairs, so the document should say so wherever the name is introduced.

- [ ] Can two different (graph, root) pairs unfold to the same graph? If never, histories never merge.
- [ ] Exactly which histories have a replay?
- [ ] Which histories settle?
- [ ] What survives if the stopping pattern changes (second repeat, no stays)?
- [x] Is every graph in every history gap-free from every node? No, from G6 on.
- [ ] Is every graph of every history gap-free from its origin?
- [x] For 0^ω, are the colimits along ι and Φ isomorphic? No ([structure](structure.md)).
- [ ] How does ℓ change from a word to its children?
