# Notation: unfolding in one line

**The definition of U was agreed with Max on 2026-12-26. The function form of section 7 stands beside it (2026-12-26). The rest is a proposal (section 6).**

**Definition.** Let **D(u)** be the set of lengths of the self-avoiding paths from the
root to u. Then the edges of the next graph are

> **ud — w(d+1), for every d ∈ D(u), where w is u or a neighbour of u.**

In words: join ud to w(d+1) whenever a path of length d reaches u, and w is u or a neighbour
of u. That line is the whole rule. The nodes are the ends of the edges, and `ud` is the node over u
at depth d. Edges have no direction in this rule. Drawings show **birth arrows** (the first
entry that differs increases), which record how an edge was born; walks ignore them.

![One step, from G3 to G4](../figures/notation/one-line.svg)

It is the part of the time-expanded graph (G × the path 0 → 1 → 2 → …) whose edges leave u
at a time in D(u). It is also the definition already in Lean.

## Names: lists of times

A node has two names, one for each way of counting.

| Name | Entries | Example | Used in |
| --- | --- | --- | --- |
| **label** | the time at which each level of the node is reached | [2, 3, 4] | the standard name, as in the [total unfolding](total-unfolding.md) |
| **depth word** | the depth in each graph, after the `0` of G1 | `0110` | proofs, Lean, the store, `draw.mojo`'s root arguments and `--words`, figures where depth is the point |

The root of G1 is [], at time 0. A walk that reaches the root r_k at time T jumps there, so
the root of G_{k+1} is [r_k, T+1], and its node `vd` is [label of v, T+1+d].

**Translation (proved).** Write `0 d₂ … d_k` for the depth word of a node of G_k. Its label is

> **[c₂ + d₂, …, c_k + d_k]**, with c₂ = 1 and c_{i+1} = c_i + (depth of the root r_i in G_i) + 1.

The numbers c_i depend on the history and not on the node. So **the labels of G_k are its
depth words, all shifted by one vector**, the clock of [`causal.md`](causal.md), section 2.
*Proof.* By induction: the root r_i has the label's last entry T = c_i + (its depth), with
c_1 = 0 for G1, and `vd` gets the new entry T + 1 + d. ∎

Everything that depends only on differences between two nodes of one graph is therefore the
same for both names: edges, signatures, birth levels, birth arrows, and the lex and colex
orders. A birth node's label is the entries the two ends share. No theorem changes.

| History (depth of each root's last letter) | Roots by label | The walk jumps |
| --- | --- | --- |
| 0^ω | [], [1], [1, 2], [1, 2, 3] | every tick |
| 01^ω | [], [2], [2, 4], [2, 4, 6] | every second tick |
| (01)^ω | [], [2], [2, 3], [2, 3, 5] | after 2 ticks and after 1, in turn |

For an anchored history the gap between two jumps is the root's letter plus 1. The names
0^ω, 01^ω and (01)^ω stay: they say how far each walk goes before it jumps.

**Checked** ([`test_total.mojo`](../mojo/test_total.mojo)): every history to G4 has labels
that are its depth words plus one vector, and merged by label the 14 graphs are exactly the
total unfolding to label length 3 (1, 2, 7, 39 nodes, with the same arrows).

## 1. All the definitions

From here on, a word such as `010` is a depth word: the arguments are about depths, and the
translation above gives the labels.

| Symbol | Definition |
| --- | --- |
| G, r | a graph and its root |
| u ≃ w | w is u or a neighbour of u (a step, staying included) |
| D(u) | { n : some self-avoiding path from r to u has n edges } |
| U(G, r) | the edges ud — w(d+1) with u ≃ w and d ∈ D(u) |
| history | G_{k+1} = U(G_k, r_k), from one vertex, [] (depth word `0`), with r_k a node of G_k |

U means the current rule. Where the rule must be named, write **U_ur**: undirected and rooted.
The variant that keeps directions, rooted, is then U_dr. No letter is chosen for rootless.

π deletes the last letter of a word. Three things are derived from D:

| Symbol | Meaning |
| --- | --- |
| C(x) = { d : xd is a node } | the children of x. C(x) = 1 + ⋃_{u ≃ x} D(u), plus 0 at the root |
| e(x), ℓ(x) | min D(x) (distance) and max D(x) (detour distance) |
| D_d = { u : d ∈ D(u) } | the same relation read by depth (today's S_d) |

The variants change one thing each:

| Variant | Change |
| --- | --- |
| rootless | paths start at every vertex |
| directed (kept) | u ≃ w becomes u → w or u = w, and the next walk follows edges only to greater depth |
| no stays | w must be a neighbour of u (list the root node by hand) |
| other stopping rules | D(u) = lengths of the walks to u that are still running |

### The two switches in the line

| Change | Effect |
| --- | --- |
| drop "w = u" | no stays; from one vertex nothing ever happens |
| paths and steps may not go against a birth arrow | binomial trees along 0^ω |
| neither: every edge both ways, about a root | the structure we study: 1, 2, 5, 12, 59, 1189 |

So the edges walked backwards, from a later letter to an earlier one, are what make the
structure more than a tree. An edge's signature says how each letter changes along it, and
walking it backwards reads it with the signs swapped.

Proof of the middle row. Suppose every edge of G is born pointing one depth later, away
from the root, and G is a tree. A path from the root to u then has one length, the depth of
u. So the new edges are the stay, ud — u(d+1), and ud — w(d+1) for each child w of u. Both
are born pointing from ud, and the result is again such a tree, with one new leaf under each
node. ∎ So along 0^ω, "not against the birth arrow" and "only to greater depth" (the
directed variant above, Theorem A) are the same rule.

```mermaid
flowchart LR
  a["edges both ways<br/>paths can turn back"] --> b["many path lengths<br/>cycles, G4 to G6: 12, 59, 1189"]
  c["birth arrows only"] --> d["one path to each vertex<br/>binomial tree: 8, 16, 32"]
```

One variant does not fit: **loop-closing**. There the arrow that ends a lasso goes back to
the first visit, which depends on the individual walk, not on D. It needs the walks one at a
time, which section 7 gives.

### Naming graphs

**A graph is named by its whole list of roots,** G⟨r₁, …, r_k⟩ = U(G⟨r₁, …, r_(k−1)⟩, r_k).

The last root alone is not enough, even by its label. For example, [1, 4] is a node of the
third graph whether the second root was [1] or [2], and the two fourth graphs differ:

| Roots | Where [1, 4] sits in G3 | Nodes of G4 (checked) |
| --- | --- | --- |
| [], [1], [1, 4] | a leaf | 13 |
| [], [2], [1, 4] | a vertex of degree 3 | 12 |

It is enough only when each root is the one before plus a letter (0^ω, 01^ω, (01)^ω), and
there the word of the history already says so.

All nodes of a history form one tree of words. Level k is V(G_k), an edge of this tree is π
read backwards, and a child letter set is C(x). Here C(00) = {0,1,2} and C(01) = {1,2}.

```mermaid
flowchart TD
  a["0 (G1)"] --- b["00"]
  a --- c["01"]
  b --- d["000"]
  b --- e["001"]
  b --- f["002"]
  c --- g["011"]
  c --- h["012"]
```

## 2. The test: restating the theorems

| Result | In this notation | Shorter or easier? |
| --- | --- | --- |
| Birth node, signature, projection, two-colouring | one induction, below | **yes, much** |
| Theorem A (rooted, kept) | D(x) = {last letter of x} | **yes** |
| Theorem B (rootless, kept) | D(x) = {0, …, last letter of x} | **yes** |
| Sizes of one step | below | **yes, new as formulas** |
| Copy | x ↦ x·e(x) keeps edges | yes |
| Doubling | C(x) ⊇ {e(x), e(x)+1} | yes |
| Deepest letter | max of G_{k+1} = 1 + max of ℓ on G_k | same |
| Letter rule | C(x) = 1 + ⋃ D(N(x)) always; if D is gap-free this collapses | cleaner split of exact and conditional |
| Monotonicity | more edges or starts ⇒ larger D ⇒ larger U | yes, slightly |
| Theorem C (snake) | a path of length L gives one of length (L+1)(⌊L/2⌋+1) | **no** |
| Theorem D, lattice lemma | every G_k with large k contains L(80x, 16x) | **no** |
| Detour lemma | each free neighbour adds 2 to an element of D | **no** |
| Lifts, local lifts | σ(xd) = (σx)d | **no** |
| Limit of 01^ω | G∞ ≅ U(G∞, ℓ) | same |
| Limit: far vertices | C(v) ⊇ {t, t+1, …, 2t−5} for t = e(v) ≥ 5 | yes, slightly |

The pattern: notation helps wherever the argument is about **which edges exist**, and not
where it is about **building long paths**. The second is where the hard problems are.

### The proofs that become short

**Birth and signature.** By the definition, if a and b are joined in G_{k+1} then their last
letters differ by 1 and πa, πb are joined or equal in G_k. Repeat on πa, πb until they are
equal. So a and b share a prefix, the *birth node*, after which **every** letter differs
by ±1. Taking one step of this shows π sends each edge to an edge or a single vertex, and the parity of
the last letter is a two-colouring.

```mermaid
flowchart LR
  a["0022 — 0111<br/>letters differ by 1"] -->|"π"| b["002 — 011<br/>differ by 1"]
  b -->|"π"| c["00 — 01<br/>differ by 1"]
  c -->|"π"| d["0 = 0<br/>birth node"]
```

**Theorems A and B.** In the directed variants every edge goes one depth later. A path from the
root to `xd` therefore has exactly d arrows: D(xd) = {d}. If paths may start anywhere, the
last n arrows of a path to `xd` are a path too: D(xd) = {0, …, d}. Put either into
C(x) = 1 + ⋃ D(u):

| | D(x), with a = last letter of x | C(x) | so G_k is |
| --- | --- | --- | --- |
| rooted, kept | {a} | {a, a+1} | binary words, 2^(k−1) |
| rootless, kept | {0, …, a} | {0, …, a+1} | Catalan words |
| undirected | **not a function of a** | | |

So the line between the tame and the wild worlds reads: *can D(x) be read off the name of x?*

```mermaid
flowchart LR
  K["directed<br/>D(x) read from the name"] --> T["succession rule<br/>binomial, Catalan"]
  F["undirected<br/>D(x) is a path problem"] --> W["doubly exponential"]
```

**Sizes.** For the current rule, with N(x) the neighbours of x
including x:

- edges of G_{k+1}: Σ_u |D(u)| · |N(u)|
- nodes of G_{k+1}: 1 + Σ_x |⋃_{u ∈ N(x)} D(u)|

So G7 can be *counted* from D on G6 without ever being built.

**Copy.** In a two-colourable graph, neighbours x, y have e(y) = e(x) ± 1. If it is +1 then
e(x) ∈ D(x), so xe(x) — y e(y) is an edge of U. ∎

**What the letter rule becomes.** C(x) = 1 + ⋃ D(N(x)) (plus 0 at the root) is the
definition, so it needs no hypothesis. The three numbers (e, ℓ, M) are a compression of it
that needs D to be gap-free. That **fails for general roots** ([`gap-free.md`](gap-free.md)). With the root at the origin it is still open. So the notation
carries whole sets D(x), and the three numbers are at most a shorthand for a special case.

The one-step equation P + L = δ_r + z(I+A)P stays as it is.

### Checked by computer

[`../experiments/notation.mojo`](../experiments/notation.mojo) implements only the one line,
independently of the Mojo library.

| Check | Scope |
| --- | --- |
| reproduces all four variant sequences | to G8 (kept), G6 and G4 (forgotten) |
| D(x) is as in Theorems A and B | the graphs used to build those |
| both size formulas, the signature statement, the copy | 139 (history, root) steps up to G5, and 0^ω up to G6 |

## 3. Alternatives rejected

```mermaid
flowchart LR
  W["walk tree<br/>paths and lassos"] -->|"glue equal (end, length)"| U["edges ud — w(d+1)"]
  X["time-expanded graph G × ω"] -->|"keep edges leaving u at d∈D(u)"| U
  U -->|"name the nodes"| Y["depth words"]
  U -->|"count"| M["matrix equation"]
```

| Alternative | What it is good for | Why not the definition |
| --- | --- | --- |
| Walk tree, then gluing: U_L = image of T_L → G × ω | explains *why* this rule; all stopping rules; functoriality | two steps, and the tree is huge (1,901,900 walks to build G6) |
| Current form: G°, edges {(u,d), (w,d+1)} | familiar | the same thing; the word form is shorter |
| Time-expanded graph | the right picture | it *is* the recommendation, said as edges |
| Delay words (letter = d − distance) | copy is "append 0"; under 0^ω they are the differences of depth words | π stays easy, but edges and birth no longer read off the letters |
| Semiring matrices | counting, distances, longest paths | the equation does not say which walks are paths |
| Nilpotent (zeon) algebra, Schott–Staples | does say it, algebraically | elements of size 2^\|V\|; no proof gets easier |
| Event structures, or-causality | what can be built in parallel | describes the construction order, not the graph |
| Categorical: U as an endofunctor with π : U ⇒ Id | monotonicity and limits | U(π) is undefined; for what it does give see [`structure.md`](structure.md) |

Orbits of a choice function were on this list as "rooted only". That was wrong: a rootless
unfolding is the union over every start. They are now section 7.

**Established terms.** Time-expanded graph, self-avoiding walk tree,
detour distance (our ℓ). Note that detour literature writes D(u, v) for our ℓ; here D is the
set. We found no standard name for the set; "length set" is what this proposal calls it.

## 4. Fit with stored results and code

**Key:** the rule (directed or not, starts, stays, stopping rule) and the list of roots. Roots
that an automorphism exchanges give isomorphic graphs (lift theorem), so take the earliest
in colex order.

**Content:** the relation D for each step, one bit set per vertex. Everything else (words,
edges, both size formulas) follows from the line. A bit set for G6 is at most
1189 × 1189 bits, about 180 KB, and it determines G7. *Computing* it is the hard part. A
true bit can carry its path as a certificate; a false bit is only "not found" unless the
search was exhaustive.

```mermaid
flowchart LR
  g1["G_k"] -->|"search for paths<br/>(expensive)"| D["D on G_k<br/>(stored)"]
  D -->|"one line<br/>(linear)"| g2["G_{k+1}"]
  D -->|"size formulas"| n["counts"]
```

| Here | Lean (`Unfolding/`) | Mojo (`unfolding/graph.mojo`) |
| --- | --- | --- |
| d ∈ D(u) | `HasPath u d` | `path_lengths(g, r)[u][d]` |
| d ∈ C(x) | `Node x d` | the nodes of `Unfolding` |
| u ≃ w | `Next u w` | `has_edge`, or u = w |
| U_dr; U_ur | `unfold`; `unfold` then `forget` | `unfold` (does U_ur) |
| root r; rootless | `at_ r`; `everywhere` | argument `r`; not offered |
| node `xd` | pair (x, d) | `vertex[i]`, `depth[i]`, numbered in colex order |

Neither library needs a change.

## 5. Old to new

| Now | Proposed | Note |
| --- | --- | --- |
| N[u], closed neighbourhood | u ≃ w | |
| (v, d) | `vd` | word form, already in use |
| S_d | D_d | one letter for one relation |
| D(v) | D(v) | unchanged |
| node set of U | C(x), children of x | new |
| U(G, r) | U(G, r), or U_ur when it must be named | unchanged |
| graph by its roots | G⟨r₁, …, r_k⟩ | new |
| (e, ℓ, M) | e, ℓ from D; M = max C(x) | M is not needed |
| π, ι, δ, σ, copy, replay, birth node, history words, birth arrows | unchanged | |

## 6. Where it stands

| Question | Max, 2026-12-26 | Now |
| --- | --- | --- |
| Arrows in the definition | edges are undirected in this rule; arrows in drawings are birth arrows, as settled | followed |
| Name for the rule | leave U implicit; U_ur if needed | followed |
| Name a graph by its last root | not enough information | agreed for general histories; the full list instead |
| The line **ud — w(d+1), d ∈ D(u), u ≃ w** as the official definition | a good definition of U | **agreed** |

## 7. Lassos as one function applied again and again

Max's idea. Max, 2026-12-26: it is an important feature and lives alongside the other
definitions for now, to be explored further whenever appropriate. So the line above stays,
and this is a second description of the same graph.

A **choice function** f sends each vertex to itself or to a neighbour; F(G) is the set of
them. The orbit r, f(r), f²(r), … first repeats at time τ_f. Then

> **U(G, r) = the edges f^d(r)·d — f^(d+1)(r)·(d+1), over every f in F(G) and every d < τ_f.**

In words: let every function run from the root until it repeats, draw each run against
time, and take the union.

![Four functions on G2, their orbits, and the union G3](../figures/notation/orbits.svg)

**Exactly the same graph.** Given a path r = v₀, …, v_d = u and a w equal or next to u, set
f(vᵢ) = vᵢ₊₁ and f(u) = w. The vertices are distinct, so nothing clashes. Conversely an
orbit that has not yet repeated is a path. ∎

| How known | Scope |
| --- | --- |
| Lean, `unfold_adj_iff_orbit` in [`Choice.lean`](../lean/Unfolding/Choice.lean) | every graph with one start, arrows kept or forgotten |
| computer, [`choice.mojo`](../experiments/choice.mojo): every f enumerated | every connected graph up to 5 vertices and every root, and G1 to G4 of 0^ω, with and without stays |

### What each form is good for

| | ud — w(d+1), d ∈ D(u) | union of orbits |
| --- | --- | --- |
| Objects to run over | one set D(u) per vertex | ∏ (deg v + 1) functions: 442,368 on the 12 vertices of G4 |
| Computing, storing | what the code and the stored results do | the same graph, repeated many times over |
| Lean core | `HasPath` is an induction on the path | adds a theorem; the path-to-function direction uses classical choice |
| Probability | has to be added | f uniform is the walk, at once ([`walks.md`](walks.md)) |
| Loop-closing | cannot be said | one more arrow per orbit |
| Symmetry | the lift theorem | an automorphism σ sends the orbit of r under f to the orbit of σr under σfσ⁻¹ |

No existing proof that I checked gets shorter: monotonicity, the growth theorems and the
detour lemma all build paths, and building one function for each path only adds a step.

It does explain the rule. A lasso is what any single-valued dynamics on G does before it
returns to a state: after that it can only repeat itself, so the place to stop is forced.
U is all such histories together.

**Merging is forgetting the past.** Take two functions at the same time d. A tree of walks
identifies them when they agree at every time up to d; U identifies them when they agree at
time d. That is panel 4.

### The variants

| Variant | In this form | How known |
| --- | --- | --- |
| rootless | union over every start r | by hand, same proof |
| arrows kept | f(v) is v or follows an arrow out of v | Lean, the same theorem |
| no stays | f(v) is a neighbour (a vertex with none has no f, so list the root node by hand) | computer, scope above |
| no merging | the node is the whole initial piece (r, f r, …, f^d r) | by definition |
| loop-closing | each orbit also gets the arrow from (f^τ r, τ) back to (f^μ r, μ), where f^μ r = f^τ r | computer: 2, 5, 13, 34 nodes for G2 to G5, as [`variants.md`](variants.md) proves |

### Other repeat rules

A walk that stops at its first repeat of a **state** is the orbit of a function on the
states. So a rule fits this form as it stands exactly when what counts as the repeat determines
where the walk can go next.

| What counts as the repeat | State | A plain orbit? |
| --- | --- | --- |
| a vertex (current rule) | the vertex | yes |
| a directed edge | the directed edge (the states of non-backtracking walks) | yes |
| an undirected edge | the directed edge, compared without its direction | no: the stop test is coarser than the state |
| a vertex more than m times | (vertex, visit number) | yes, with a choice per visit (Wilson's stacks) |

Which states are then merged into one node is a separate choice.
