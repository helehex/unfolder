# Categorical form, functional form and grammar

2026-12-26. Which of these earns a place? Notation as in [`notation.md`](notation.md).

## Recommendation

**Treat a step as one of two operators on rooted graphs, and a history as a fold of them.**
Use the categorical words *initial algebra* and *fixed point* for limits. Do not build
foundations on category theory beyond that.

- H₀ X: unfold about the root (edges undirected, as in the current rule), take the origin (r,0) as the next root.
- H₁ X: the same, but take the stay leaf (r,1).

Both are defined on every rooted graph. A word w ∈ {0,1}* is a history, the one whose roots
are the prefixes of 0w, and its last graph is the fold of H over w, starting from one vertex. So `0^ω` is H₀ forever, `01^ω` is H₁
forever, and `(01)^ω` alternates. Deeper roots are not covered by this form.

```mermaid
flowchart LR
  a["any rooted graph X"] -->|"H₁"| b["H₁X"] -->|"H₀"| c["H₀H₁X"] -->|"H₁"| d["…"]
```

| Approach | What it gave that we did not have |
| --- | --- |
| Fold of H₀, H₁, with balls | **a theorem** (section 1, Lean), and every periodic history has its limits |
| Initial algebra | settles an open question (section 2) |
| Functor on maps | U carries more maps than embeddings; no new growth result (section 3) |
| Comonad | nothing |
| Unfold with merging | a much smaller path search (section 4) |
| Grammar classes | two kinds of context-free description ruled out, one gap in the plan closed (section 5) |

## 1. The worked result: unfolding forgets its seed

**Theorem** (Lean: `forgets_seed` in [`../lean/Unfolding/Balls.lean`](../../lean/Unfolding/Balls.lean)).
*Let w contain R letters 1. For any two rooted graphs X and Y, w applied to X and w applied
to Y have the same ball of radius R about the root.*

So the neighbourhood of the next root is decided by the recent past. The single vertex we
start from leaves no trace in it.

Proof. A ball of radius S in H₀X is built from the ball of radius S in X, because a path of
length below S stays inside it. In H₁X the root is one step further out, on a leaf, so the
ball of radius S+1 needs only the ball of radius S in X. Balls of radius 0 are all one
point. Each letter keeps the radius of agreement (0) or raises it by one (1). ∎

```mermaid
flowchart LR
  X0["X, Y<br/>agree to radius 0"] -->|"1"| A["radius 1"] -->|"0"| B["radius 1"] -->|"1"| C["radius 2"] -->|"1"| D["radius 3"]
```

What follows (by hand from the theorem):

- **One limit for every reversed history.** Read a history backwards from the present, as
  v = …a₃a₂a₁. If v has infinitely many 1s, the balls of its finite suffixes settle to a
  locally finite graph L(v), with H_a L(v) = L(va). G∞ of [`limit.md`](../growth/limit.md) is
  L(…111).
- **Periodic histories.** For a period p containing a 1, H_p (the letters of p in turn) has
  **exactly one** fixed point. It is its initial algebra and the limit of the graphs after p, pp, ppp, …. Every
  fixed point has the same balls by the theorem, is connected because unfoldings are, and
  is locally finite because the balls are finite; König's lemma gives the isomorphism.
- So `(01)^ω` does not settle to one graph. It settles to **two**, one for odd and one for
  even steps.
- {H₀, H₁} behaves like an **iterated function system** on rooted graphs, with the distance
  2^(−radius of agreement): H₁ halves it and H₀ does not increase it. The limit graphs L(v)
  play the part of the fractal.
- It also shortens [`limit.md`](../growth/limit.md) section 1: the words "locally finite" and "leaf" in
  its uniqueness statement are automatic.

```mermaid
flowchart TD
  L["limit graphs L(v)"] --> a["v ends in 0: root has degree ≥ 2"]
  L --> b["v ends in 1: root is a leaf"]
  a -.->|"H₀ or H₁"| L
  b -.->|"H₀ or H₁"| L
```

**Open:** is L one-to-one? The last letter is visible (is the root a leaf?). Recovering the
earlier ones is the question whether (G, r) can be recovered from U(G, r), for infinite G.

## 2. Fixed points and the two colimits of 0^ω

"G∞ is an initial algebra" is precise, in the category of rooted graphs and root-keeping
embeddings: one vertex is initial, H₁ is a functor there and keeps unions of chains (paths
are finite), so Adámek's theorem applies.

The same holds for H₀. Its initial algebra A is the colimit along Φ (insert a 0 after the
leading 0). It is not locally finite. The other colimit, B, runs along the copy maps
ι: G_k → G_{k+1}.

**A and B are not isomorphic** (open question 4, answered).

- A ≅ H₀A, so A has the stay leaf (r,1): a leaf next to the root.
- B has no leaf at all. Any vertex of B appears as some ι(v) = (v, e(v)). If v is not the
  root, that node has a parent and its own stay child (v, e(v)+1). The root gains
  neighbours. ∎

So B is not a fixed point of H₀ either. In categorical terms ι makes H₀ a pointed
endofunctor that is not well-pointed (H₀ι ≠ ι at H₀), so the chain along ι need not reach
an algebra.

```mermaid
flowchart LR
  subgraph A["along Φ: the initial algebra"]
    a1["1"] -->|"!"| a2["H₀1"] -->|"H₀!"| a3["H₀²1"] --> a4["…A"]
  end
  subgraph B["along ι: no leaves"]
    b1["1"] -->|"ι"| b2["H₀1"] -->|"ι"| b3["H₀²1"] --> b4["…B"]
  end
```

**Open:** has H₀ other connected fixed points than A?

## 3. Which maps does U carry along?

U sends (v,d) to (fv,d), so f must not lose path lengths: D(x) ⊆ D(fx). For U(f) to be
carried again, the same must hold one level up, and so on.

**More than embeddings qualify.** Call f *pointwise an embedding* if every vertex x has a
root-keeping embedding g with fx = gx. Then (fx, d) = U(g)(x, d), so U(f) is again
pointwise an embedding. So U is a functor on all such maps. Folding one of two twins onto
the other is an example that is not one-to-one.

| Maps between the 219 rooted two-coloured graphs on up to 5 vertices | Count (checked) |
| --- | --- |
| not embeddings, with D(x) ⊆ D(fx) | 118,213 |
| of these, U(f) has the property too | 94,373 |
| of those, not pointwise an embedding | 64,413 |

So the property is lost for some maps at the second level, and pointwise embeddings are far
from all the survivors. **Open:** the largest category on which U is a functor.

```mermaid
flowchart LR
  E["embeddings"] --> P["pointwise embeddings<br/>(functor, proved)"] --> Q["the largest such category<br/>(unknown)"] --> R["maps keeping D, one level<br/>(not closed under U)"]
```

**The walk tree does not rescue a comonad.** Sending a walk w to f(w), cut at its first
repeat, makes the tree of paths a functor on *all* maps. But the cut moves the end of the
walk, so "take the end" is not natural. The comonad laws hold only where no path is cut,
which is the familiar path comonad on embeddings. This agrees with the plan: drop it.

## 4. Fold and unfold

- A history is a **fold** of H₀, H₁ over its word.
- The walk tree is an **unfold** from states (visited set, end).
- Gluing is **merging states with the same future**. Two walks have the same continuations
  if they end at the same vertex and can still reach the same set of unvisited vertices.

Folding over the merged states gives D exactly. This is dynamic programming in the style of
Held and Karp:

| Graph | Vertices | Paths from the origin | Merged states |
| --- | --- | --- | --- |
| G4 | 12 | 32 | 18 |
| G5 | 59 | 548,759 | 3,541 |

It agrees with plain enumeration on both. It is a faster way to get D, not a shorter proof.

**It does not reach G6** (checked on parts,
[`merged_states.mojo`](../../experiments/merged_states.mojo), 2026-12-27). H_m is the part of
G6 of 0^ω on its first m vertices by depth, searched on its largest block, trying only the
lower of two twins. Cycles means edges − vertices + 1.

| m | block | cycles | states |
| --- | --- | --- | --- |
| 20 | 8 | 6 | 44 |
| 30 | 18 | 15 | 411 |
| 40 | 21 | 20 | 2,599 |
| 50 | 23 | 24 | 8,934 |
| 59 | 35 | 40 | 308,994 |
| 73 | 39 | 46 | 1,511,360 |
| 77 | 41 | 47 | 1,918,032 |
| 78 | 43 | 50 | 6,207,617 |
| 80 | 45 | 55 | over 40,000,000 (stopped; 2.7 GB) |

D agrees with plain enumeration up to the block of 39 vertices. From 8 to 50 cycles the
states grow about 0.4 bits per cycle, and faster at the end. The main block of G6 has 584
vertices, so 9 GB would be exhausted by a block of about 50. That the whole of G6 is out of
reach is an extrapolation, not a proof.

The count depends on the graph only: this search has no vertex order to choose. A frontier
search (transfer matrix along an ordering) does, and was not tried; its cost grows with the
width of the ordering, and the best upper bound on the treewidth here is 47
([`shortcut.md`](../hardness/shortcut.md)). Also untried: splitting each region into its blocks.

```mermaid
flowchart LR
  s["(end, unvisited region)"] -->|"step to w"| t["(w, smaller region)"]
  s -.->|"collects"| D["lengths, as a bit set"]
```

## 5. Grammar: what can generate the histories?

All of these hold for **every** history.

| Kind of description | Can it give the G_k? | Why |
| --- | --- | --- |
| finitely many node types, D0L systems, regular trees | no | level sizes at most c^k |
| succession rules with at most 2^poly(k) children at level k | no | then \|G_k\| ≤ 2^poly(k) |
| context-free word language for the depth words, in any finite encoding | no | lemma A |
| hyperedge replacement graph grammar | no | treewidth is unbounded ([`complexity.md`](../hardness/complexity.md), section 1) |
| confluent vertex replacement (C-edNCE) graph grammar | no | lemma B and C |
| indexed (higher-order) grammars; rules like h → h² | **not ruled out** | they reach 2^(2^k) |

**Lemma A.** Write each letter of a depth word in any finite alphabet, with separators. If
this language were context-free, the words with k letters would have length O(k).
Proof. There are finitely many words with k separators. So no nonterminal derives
infinitely many separator-free strings, and no loop A ⇒ αAβ is separator-free, or pumping
would give infinitely many. A derivation tree then has O(k) nodes above separators, each
with bounded hanging parts. ∎ So there would be at most c^k nodes.

**Why hyperedge replacement was not the whole story.** The plan says no context-free
description exists. Treewidth rules out hyperedge replacement, but the other context-free
kind, confluent vertex replacement (C-edNCE), allows unbounded treewidth (cliques have it).
It bounds *clique-width* instead. Grammars without confluence are not context-free, and
nothing here rules them out.

**Lemma B.** If K_{t,t} ⊆ U(G) then K_{s,s} ⊆ G with s ≥ ⌈t/2⌉ − 2, for two-coloured G.
Proof. Each side lies over vertices of G. All neighbours of a node are one depth before or
after it, so one side of the biclique has a single depth, hence distinct vertices, and the
other has at most two depths, hence at least ⌈t/2⌉ distinct vertices. The two vertex sets
are joined or equal pairwise. Their overlap is a clique, so has at most 2. Remove it. ∎

Hence the largest K_{s,s} in G_k has s < 2^(k+1): bicliques grow only exponentially.

**C.** A graph of clique-width c without K_{t,t} has treewidth at most 3c(t−1) − 1
([Gurski and Wanke](https://en.wikipedia.org/wiki/Clique-width)). By Theorem D, G_k has
treewidth at least 8x, with x = 2^(2^(k−519)). So its clique-width is at least
8x / (3·2^(k+1)), which is unbounded. ∎

```mermaid
flowchart LR
  D["Theorem D:<br/>treewidth doubly exponential"] --> HR["no hyperedge replacement"]
  D --> CW["clique-width unbounded"]
  B["lemma B:<br/>bicliques only exponential"] --> CW
  CW --> VR["no vertex replacement"]
```

**What kind of grammar, then.** Theorem D is itself a rule of the surviving kind: a lattice
of side x gives one of side x². That suggests rules whose nonterminals carry a counter or a
size, as indexed grammars do, rather than finitely many shapes. This is a direction, not a
result. The plan's task B was not attempted here.

## 6. What to do next

1. Use H₀ and H₁ in the Lean and Mojo code when histories are words. It removes the root
   argument.
2. Study L(v): is it one-to-one, and do its shells obey recursions as G∞'s seem to?
3. Give the merged-state search to the path engine work.
4. Task B, with counters in the nonterminals.

## Checks

[`../experiments/structure.mojo`](../../experiments/structure.mojo) reproduces the map counts,
the leaves of G2 to G6 and the merged-state table. Sections 1 (theorem), 2 and 5 are
proofs; only the theorem of section 1 is in Lean.
