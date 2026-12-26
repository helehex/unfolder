# Notation: unfolding in one line

**A proposal, 2026-12-26. Max chooses; nothing is renamed yet.**

**Recommendation.** Let a graph be *reflexive*: every vertex has an arrow to itself, so
staying is just a step. Let **D(u)** be the set of lengths of the self-avoiding paths from a
start to u. Then

> **U = { ud → w(d+1) : u → w, d ∈ D(u) }**

That line is the whole rule. The nodes are the ends of the arrows, and a node is named by
a word, `ud` = the name of u followed by the depth d.

![One step, from G3 to G4](../figures/notation/one-line.svg)

It is the part of the time-expanded graph (G × the path 0 → 1 → 2 → …) whose arrows leave u
at a time in D(u). It is also, symbol for symbol, the definition already in Lean.

## 1. All the definitions

| Symbol | Definition |
| --- | --- |
| G, S | a reflexive directed graph and its set of start vertices; u → w includes u = w |
| D(u) | { n : some self-avoiding path from S to u has n arrows } |
| U_S G | the arrows ud → w(d+1) with u → w and d ∈ D(u); the starts of U are its depth-0 nodes |
| F G | G with every arrow also reversed (arrows **f**orgotten) |
| history | G_{k+1} = F U_{r_k} G_k, from one vertex named `0`, with r_k a node of G_k |
| G⟨w⟩ | the graph unfolded about w, when every root is the previous one plus a letter: G⟨w⟩ = F U_w G⟨πw⟩, G⟨ε⟩ = one vertex |

π deletes the last letter of a word. So G_{k+1} = G⟨r_k⟩, a single word names both the
graph and all its roots, and G6 of the always-0 history is G⟨00000⟩. A history that is not
of this kind is written as its list, G⟨r_1, …, r_k⟩.

Three things are derived from D, not defined separately:

| Symbol | Meaning |
| --- | --- |
| C(x) = { d : xd is a node } | the children of x. C(x) = 1 + ⋃_{u → x} D(u), plus 0 if x ∈ S |
| e(x), ℓ(x) | min D(x) (distance) and max D(x) (detour distance) |
| D_d = { u : d ∈ D(u) } | the same relation read by depth (today's S_d) |

The variants are switches on the same line:

| Variant | Change |
| --- | --- |
| rooted / rootless | S = {r} / S = every vertex |
| arrows kept / forgotten | U / F U |
| no stays | drop the arrows u → u (list the root node by hand) |
| other stopping rules | D(u) = lengths of the walks to u that are still running |

One variant does not fit: **loop-closing**. There the arrow that ends a lasso goes back to
the first visit, which depends on the individual walk, not on D. It needs the walk tree.

### Naming graphs

```mermaid
flowchart TD
  a["0 (G1)"] --> b["00"]
  a --> c["01"]
  b --> d["000"]
  b --> e["001"]
  b --> f["002"]
  c --> g["011"]
  c --> h["012"]
```

All nodes of a history form one tree of words. Level k is V(G_k), an edge of this tree is π
read backwards, and a child letter set is C(x). Here C(00) = {0,1,2} and C(01) = {1,2}.

## 2. The test: restating the theorems

| Result | In this notation | Shorter or easier? |
| --- | --- | --- |
| Birth node, signature, projection, two-colouring | one induction, below | **yes, much** |
| Theorem A (rooted, kept) | D(x) = {last letter of x} | **yes** |
| Theorem B (rootless, kept) | D(x) = {0, …, last letter of x} | **yes** |
| Sizes of one step | below | **yes, new as formulas** |
| Copy | x ↦ x·e(x) keeps arrows | yes |
| Doubling | C(x) ⊇ {e(x), e(x)+1} | yes |
| Deepest letter | max of G_{k+1} = 1 + max of ℓ on G_k | same |
| Letter rule | C(x) = 1 + ⋃ D(N(x)) always; if D is gap-free this collapses | cleaner split of exact and conditional |
| Monotonicity | more arrows or starts ⇒ larger D ⇒ larger U | yes, slightly |
| Theorem C (snake) | a path of length L gives one of length (L+1)(⌊L/2⌋+1) | **no** |
| Theorem D, lattice lemma | every G⟨w⟩ with large w contains L(80x, 16x) | **no** |
| Detour lemma | each free neighbour adds 2 to an element of D | **no** |
| Lifts, local lifts | σ(xd) = (σx)d | **no** |
| Limit of 01^ω | G⟨01^ω⟩ is a fixed point of F U about a leaf | name only |
| Limit: far vertices | C(v) ⊇ {t, t+1, …, 2t−5} for t = e(v) ≥ 5 | yes, slightly |

The pattern: notation helps wherever the argument is about **which arrows exist**, and not
where it is about **building long paths**. The second is where the hard problems are.

### The proofs that become short

**Birth and signature.** By the definition, if a and b are joined in G_{k+1} then their last
letters differ by 1 and πa, πb are joined or equal in G_k. Repeat on πa, πb until they are
equal. So a and b share a prefix, the *birth node*, after which **every** letter differs
by ±1. Taking one step of this shows π is a morphism of reflexive graphs, and the parity of
the last letter is a two-colouring.

```mermaid
flowchart LR
  a["0022 — 0111<br/>letters differ by 1"] -->|"π"| b["002 — 011<br/>differ by 1"]
  b -->|"π"| c["00 — 01<br/>differ by 1"]
  c -->|"π"| d["0 = 0<br/>birth node"]
```

**Theorems A and B.** With arrows kept every arrow goes one depth later. A path from the
root to `xd` therefore has exactly d arrows: D(xd) = {d}. If paths may start anywhere, the
last n arrows of a path to `xd` are a path too: D(xd) = {0, …, d}. Put either into
C(x) = 1 + ⋃ D(u):

| | D(x), with a = last letter of x | C(x) | so G_k is |
| --- | --- | --- | --- |
| rooted, kept | {a} | {a, a+1} | binary words, 2^(k−1) |
| rootless, kept | {0, …, a} | {0, …, a+1} | Catalan words |
| arrows forgotten | **not a function of a** | | |

So the line between the tame and the wild worlds reads: *can D(x) be read off the name of x?*

```mermaid
flowchart LR
  K["arrows kept<br/>D(x) read from the name"] --> T["succession rule<br/>binomial, Catalan"]
  F["arrows forgotten<br/>D(x) is a path problem"] --> W["doubly exponential"]
```

**Sizes.** For a rooted history with arrows forgotten, with N(x) the neighbours of x
including x:

- edges of G_{k+1}: Σ_u |D(u)| · |N(u)|
- nodes of G_{k+1}: 1 + Σ_x |⋃_{u ∈ N(x)} D(u)|

So G7 can be *counted* from D on G6 without ever being built.

**Copy.** In a two-colourable graph, neighbours x, y have e(y) = e(x) ± 1. If it is +1 then
e(x) ∈ D(x), so xe(x) → y e(y) is an arrow of U. ∎

**What the letter rule becomes.** C(x) = 1 + ⋃ D(N(x)) (plus 0 at the root) is the
definition, so it needs no hypothesis. The three numbers (e, ℓ, M) are a compression of it
that needs D to be gap-free. That **fails for general roots** (a counterexample in G6 of
the always-0 history at a deep root, found by the gap-free thread; Lean check in progress
at the time of writing). With the root at the origin it is still open. So the notation
carries whole sets D(x), and the three numbers are at most a shorthand for a special case.

The one-step equation P + L = δ_r + z(I+A)P also shortens to P + L = δ_r + z A P, since A
now includes the stays.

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
  W["walk tree<br/>paths and lassos"] -->|"glue equal (end, length)"| U["arrows ud → w(d+1)"]
  X["time-expanded graph G × ω"] -->|"keep arrows leaving (u, d∈D(u))"| U
  U -->|"name the nodes"| Y["depth words"]
  U -->|"count"| M["matrix equation"]
```

| Alternative | What it is good for | Why not the definition |
| --- | --- | --- |
| Walk tree, then gluing: U_L = image of T_L → G × ω | explains *why* this rule; all stopping rules; functoriality | two steps, and the tree is huge (1,901,900 walks to build G6) |
| Current form: G°, N[u], edges {(u,d), (w,d+1)} | familiar | reflexive graphs make G° and N[·] unnecessary |
| Time-expanded graph | the right picture | it *is* the recommendation; said with arrows it needs no new names |
| Delay words (letter = d − distance) | copy is "append 0"; under 0^ω they are the differences of depth words | π stays easy, but edges and birth no longer read off the letters |
| Semiring matrices | counting, distances, longest paths | the equation does not say which walks are paths |
| Nilpotent (zeon) algebra, Schott–Staples | does say it, algebraically | elements of size 2^\|V\|; no proof gets easier |
| Orbits of a choice function f(v) ∈ N(v) | a neat description of lassos | rooted only |
| Event structures, or-causality | what can be built in parallel | describes the construction order, not the graph |
| Categorical: U as an endofunctor with π : U ⇒ Id | monotonicity and limits | holds only for embeddings, and U(π) is undefined; a remark, not a foundation |

On the categorical side the reflexive graphs help once: π collapses some arrows to stays, so
it is a morphism without the extra G°.

**Established terms.** Reflexive graph, time-expanded graph, self-avoiding walk tree,
detour distance (our ℓ). Note that detour literature writes D(u, v) for our ℓ; here D is the
set. We found no standard name for the set; "length set" is what this proposal calls it.

## 4. Fit with stored results and code

**Key:** the switches (arrows, starts, stays, stopping rule) and the list of roots. Roots
that an automorphism exchanges give isomorphic graphs (lift theorem), so take the earliest
in colex order.

**Content:** the relation D for each step, one bit set per vertex. Everything else (words,
arrows, both size formulas) follows from the line. A bit set for G6 is at most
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
| u → w, stays included | `Next u w` | `has_edge`, or u = w |
| U_S, F | `unfold`, `forget` | `unfold` (does both) |
| S = {r}, S = V | `at_ r`, `everywhere` | argument `r`; not offered |
| node `xd` | pair (x, d) | `vertex[i]`, `depth[i]`, numbered in colex order |

Neither library needs a change. Both keep stays out of the adjacency and add them in `Next`,
which is the same thing.

## 5. Old to new

| Now | Proposed | Note |
| --- | --- | --- |
| graph G, plus G° | reflexive graph G | G° disappears |
| N[u], closed neighbourhood | u → w; N(u) includes u | |
| (v, d) | `vd` | word form, already in use |
| S_d | D_d | one letter for one relation |
| D(v) | D(v) | unchanged |
| node set of U | C(x), children of x | new |
| U(G, r) with arrows forgotten | F U_r G | |
| the four variants in words | U or F U, with S = {r} or V | |
| G_{k+1} = U(G_k, r_k) | G⟨r_k⟩ = F U G⟨πr_k⟩ | G_k still fine |
| limit graph G∞ of 01^ω | G⟨01^ω⟩ | |
| (e, ℓ, M) | e, ℓ from D; M = max C(x) | M is not needed |
| δ_r (indicator in the step equation) | unchanged | clashes with delay δ, as now |
| π, ι, e, ℓ, δ, σ, copy, replay, birth node, history words | unchanged | |

## 6. For Max to choose

1. **Stays as arrows of the graph** (reflexive graphs) instead of G° and N[·]. Recommended.
2. **The arrow form** ud → w(d+1) as the definition, with "paths and lassos, merged" as its
   explanation. Recommended.
3. **F U for the current rule.** It keeps the two switches visible. The alternative is to
   let U mean the forgotten rule and mark the kept one, which is shorter in most notes.
4. **The name G⟨w⟩.**
