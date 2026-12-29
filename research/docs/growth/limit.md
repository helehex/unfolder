# The limit graph of 01^ω

The history `01^ω` takes the stay leaf at the current origin as its next root. Its graphs
settle, ball by ball, to an infinite locally finite graph G∞ with **U(G∞, ℓ) ≅ G∞**, where ℓ
is that leaf (section 0). This note answers how fast
G∞ grows.

**Summary.**

| Statement | Status |
| --- | --- |
| a(n), the number of nodes at depth n, is κ·2ⁿ·(1 + O(2^(−n/2))) with 0.401 < κ ≤ 631/1536 = 0.410807…. So the growth rate is exactly 2 | proved below; the bounds on κ use computed terms |
| Detour lemma, the step everything rests on | proved, Lean ([`Detour.lean`](../../lean/Unfolding/Detour.lean)) |
| a(n) = a(0) + … + a(n−1) − 15 + [n even] for n ≥ 9 | ≤ proved; equality **conjectured**, checked to n = 16 |
| so a(n) = 2·a(n−1) + (−1)ⁿ for n ≥ 10 | **conjectured** (the ≤ above does not give an inequality here), checked to n = 16 |
| U-turn lemma: two paths of X that stay apart give U(X) every large length of one parity | proved, Lean ([`UTurn.lean`](../../lean/Unfolding/UTurn.lean)) |
| a vertex (u, d) of G∞ has a path of length d+1+2k if d ≥ 8 and some path of length ≥ d+k+1 has u at index d | proved (section 6) |
| G∞ is the only connected, locally finite graph with a leaf root ℓ that unfolds about ℓ to itself, with ℓ going to the stay leaf | proved |

![The ball of radius 4 of G∞, and the ball of radius 5 with a copy of it in orange](../../figures/limit/copy.svg)

![Nodes at each depth: each count is close to twice the one above](../../figures/limit/doubling.svg)

## 0. Why the limit exists

**The history `01^ω` settles to a limit around its moving origin (proved).** The new root is a dead end hanging off the old origin. A walk of R+1 steps from it therefore gets no farther than R from the old origin. So radius R+1 of the next graph, with its new root marked, depends only on radius R of this one with its root marked, and each step fixes one more radius.

![The always-1 history from G2 to G6. The settled part is orange.](../../figures/settle.svg)

In every unfolding each edge changes depth by 1, so a node’s distance from the origin is its depth. In this history a ball of radius R in the next graph is therefore built from the ball of radius R−1 in this one, by a fixed map F. Call the limit G∞ and the stay leaf at its origin ℓ.

```latex
\begin{aligned}
B_R(G_{k+1}) &= F\big(B_{R-1}(G_k)\big)\\
B_{k-2}(G_k) &\cong B_{k-2}(G_{k+1}) \qquad (B_R = \text{ball of radius } R \text{ about the origin})\\
G_\infty &\cong U(G_\infty, \ell)
\end{aligned}
```

- **Convergence (proved):** this is convergence in the local topology of rooted graphs, where two graphs are close when they agree on a large ball.
- **Locally finite (proved):** every ball of G∞ is a ball of some finite Gk. The degrees are unbounded (proved): a copy node has all the neighbours its vertex had, plus its stay, and G∞ contains a copy of itself (section 7). Within radius 10, excluding the boundary, the largest degree is 43.
- **Fixed point (proved):** unfolding G∞ about ℓ gives G∞ back, because both are locally finite and have the same ball of every radius.
- **Self-similar (proved):** so by the copy theorem G∞ contains a copy of itself, with ℓ at the copy’s origin and the old origin one depth later. Projecting along depth also maps G∞ onto itself.

## 1. The object, without the limit

G∞ is **the fixed point of unfolding**: the only connected, locally finite graph X with a leaf
ℓ such that U(X, ℓ) ≅ X with ℓ going to the stay leaf. Proof. A walk of R steps from ℓ first
goes to its neighbour o, then makes R − 1 steps from there. So the ball of radius R of
U(X, ℓ) about its origin (ℓ, 0), with the new root (ℓ, 1) marked, is determined by the ball of
radius R − 1 of X about o, with ℓ marked. By induction on R, any two fixed points have the
same balls. They are locally finite and connected, so by König's lemma they are isomorphic.
G∞ is one. ∎

It is the same kind of definition as an infinite word fixed by a substitution: the rule is a
contraction, and the object is its fixed point.

## 2. Terms

Shell n is the set of nodes at distance n from the origin.

| n | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| a(n) | 1 | 2 | 3 | 5 | 9 | 15 | 27 | 55 | 108 | 210 | 421 | 841 | 1683 | 3365 | 6731 | 13461 | 26923 |

From `research/`:

```sh
mojo build -I mojo mojo/limit_shells.mojo -o /tmp/limit_shells
/tmp/limit_shells 15     # about a minute; 14 takes seconds, 16 about half an hour
```

a(15) = 13461 and a(16) = 26923 were predicted from the recursion before they were computed.

A ball computed at stage R of the iteration has its last shell one node short of the limit.
The program always runs one stage further than the shells it prints.

## 3. The detour lemma

**Lemma.** Let x₀ … x_d be a path in X from the root. Suppose I is a set of indices i < d
such that x_i has a neighbour y_i not among x₀ … x_(i+1). Then U(X) has a path from its origin
to (x_d, d) of length d + 2·|I|.

Proof. Follow (x₀,0), (x₁,1), …, (x_d,d). At each i in I replace the edge
(x_i,i) → (x_(i+1),i+1) by

(x_i, i) → (y_i, i+1) → (x_i, i+2) → (x_(i+1), i+1).

All three edges exist, because a path of length i ends at x_i and one of length i+1 ends at
y_i. No node is used twice: at depth k the only nodes are (x_k,k), (y_(k−1),k) and
(x_(k−2),k), and these differ. ∎

![The detour lemma: two free neighbours give four extra steps](../../figures/limit/detour.svg)

It is the [diamond rule](../rule/basics.md) used many times along one path. It holds for
every graph and root, so for every history.

## 4. Every far vertex has every small delay

For a vertex v of G∞ let t = dist(ℓ, v), and call δ a **delay** of v when (v, t+δ) is a node
of U(G∞, ℓ).

**Theorem.** If t ≥ 5 then v has all the delays 0, 1, …, t − 5.

Proof. Read G∞ as X and as U(X, ℓ) at once. By parity it is enough to find paths from ℓ to v
of lengths t, t+2, …, t+2m with 2m ≥ t − 6, since a path of length t+2j gives the delays 2j
and, by a stay, 2j+1.

In U(X, ℓ) the vertex v is a node at depth t − 1. Let p be v if v is alive, and the parent of v
if v is dead. An alive node is (x_d, d) for a path x₀ … x_d of X from ℓ, so here d is t − 1 or
t − 2. Which x_i have a free neighbour?

- A node with a child is alive, and every alive node has a stay leaf as a child.
- A dead inner node of a path is an echo, and all its neighbours are one depth nearer the
  origin. So two consecutive inner vertices of a path are never both dead.
- For 2 ≤ i ≤ d − 2 the stay leaf of an alive x_i is free: it is not x₀ = ℓ, and a leaf
  cannot be an inner vertex of the path.

So at least ⌊(d − 3)/2⌋ indices in 2 … d−2 qualify. The detours reach depth at most d, so they
never touch v when v is dead. The lemma gives paths of every length d, d+2, …, up to
d + 2⌊(d−3)/2⌋; one step from ℓ to the origin, and one to v if v is dead, finish the job. ∎

## 5. The growth rate is 2

Write S(n) = a(0) + … + a(n−1).

**Upper bound.** A vertex has at most one node in each shell, and only vertices with t ≤ n can
have one. There are S(n) of those, and ℓ itself has none for n ≥ 3. So a(n) ≤ S(n) − 1, and by
induction a(n) ≤ 2ⁿ.

**Lower bound.** By the theorem, every v with (n+5)/2 ≤ t ≤ n has a node in shell n. For
t ≥ 3 there are a(t−1) such v. So with h = ⌈(n+3)/2⌉, for n ≥ 5,

**S(n) − S(h) ≤ a(n) ≤ S(n) − 1.**

**Conclusion.** Put E(n) = S(n) − a(n), so 1 ≤ E(n) ≤ S(h) < 2^h, and x(n) = S(n)/2ⁿ. Then
S(n+1) = 2·S(n) − E(n), so x(n+1) = x(n) − E(n)/2^(n+1). The corrections are O(2^(−n/2)),
so x(n) falls to a limit κ with x(n) − κ = O(2^(−n/2)), and
a(n)/2ⁿ = x(n) − E(n)/2ⁿ → κ.

For the constant: κ = x(16) − Σ_{n≥16} E(n)/2^(n+1), and x(16) = 26937/65536 is computed.
E(n) ≥ 14 + [n odd] (next section), so the sum is at least 43/(3·2^16), and κ ≤ 631/1536.
Equality holds exactly when the conjecture of the next section does. In the other direction, summing S(h)/2^(n+1) over n ≥ 16, with the computed S(h) and then
S(h) ≤ 0.425·2^h, gives κ > 0.401. ∎

So growth is exponential with rate exactly 2, the largest possible for any shell sequence
obeying a(n) ≤ S(n).

## 6. What is missing from a shell: a finite seed and a gateway

E(n) looks constant: 15 for odd n and 14 for even n, from n = 9 on.

![The finite part of G∞ and the gateway, with all path lengths](../../figures/limit/seed.svg)

This one is drawn as a tree, not in columns, so that the gateway stands apart.

**Proved.** Remove one vertex of degree 8 at t = 4, the **gateway**. This cuts off 14 vertices:
13 on the side of ℓ (ℓ included), and the gateway's own stay leaf (the program checks this:
their components stay inside the ball). Paths to those 14 are confined to a finite graph, so
their lengths are bounded and they have no node in far shells.
The gateway's own paths have lengths 4 and 6 only. Its neighbours beyond have odd t, so walks
that come back to it end at even depth. Hence

**a(n) ≤ S(n) − 14 − [n odd]** for n ≥ 9.

**Conjecture.** Every other vertex (t ≥ 5, beyond the gateway) has paths of every length
t, t+2, t+4, …. Then equality holds, a(n) = 2·a(n−1) + (−1)ⁿ, and

a(n) = (631·2^(n−9) + (−1)ⁿ) / 3, κ = 631/1536 = 0.410807….

Evidence: equality for n = 9 … 16; and a randomised search in the ball of radius 13 (a
throwaway script, not kept) found, for every such vertex with t ≤ 8, paths of every length of
the right parity below 200.

The theorem of section 4 stops at delay about t because a detour costs a free neighbour, and
a path of length t has about t of them. Arbitrarily long paths to a vertex near the gateway
have to go far out and come back by a different way. Section 6.1 finds that way for many
vertices, and 6.2 says what is left.

Split by delay, shell n is made of earlier shells:

![Shell n split by delay](../../figures/limit/delays.svg)

### 6.1 The U-turn

**Lemma** (Lean: `uturn`). Let p and q be paths of X from the root with p_i ≠ q_i for
d ≤ i ≤ D, and let m be p_D, q_D or adjacent to each of them in that sense (m ∈ N[p_D] ∩ N[q_D]).
Then U(X) has a path of length 2D + 2 − d from its origin to (q_d, d):

(p₀,0) → … → (p_D,D) → (m,D+1) → (q_D,D) → (q_(D−1),D−1) → … → (q_d,d).

Proof. The edges exist by the rule, going down p, turning, and going up q. Two nodes could
only coincide at the same depth, and there p and q differ. ∎

In G∞ there is a ready-made partner for every path. The gateway w is reached in 4 steps,
and also in 6 by way of two vertices beside it. So a long path q through w at index 4 has a
copy q̂ that runs two steps late, q̂_j = q_(j−2). A path never repeats a vertex, so
q_(j−2) ≠ q_j: **every long path stays apart from its own late copy.** (For q through w at
index 6 use the early copy instead.)

![Down the late copy, turn, back up the early one](../../figures/limit/uturn.svg)

**Theorem.** Let u be at index d ≥ 8 on a path of G∞ from ℓ of length at least d+k+1. Then
the vertex v = (u, d) of U(G∞, ℓ) ≅ G∞ has a path from ℓ of length d+1+2k.

Proof. k = 0 is the monotone lift. For k ≥ 1 apply the lemma with D = d+k−1, down the late
copy and up q (or down q and up the early copy), then add the first step from ℓ. ∎

So one long path through u settles **all** the lengths of (u, d) at once, with no bound on
them. The theorem of section 4 stopped at about twice the distance.

### 6.2 Why this does not finish the proof: blind alleys

The theorem asks for a long path **through u at index d**, and some vertices are not on
long paths late.

**Proved** (the program checks the component). Remove the gateway and its two copies at depths
4 and 6. A set of **27 vertices** is cut off from the rest, with no other way out. Call one of
them b, beside the depth-4 copy. A path that goes on for 28 steps after b must leave this set
through one of the three removed vertices. If it had been far away before reaching b, it has
already used all the ways out. So b has index at most 45 on such a path.

```mermaid
flowchart LR
  L["ℓ side<br/>13 vertices"] --- g(("gateway"))
  g --- B["blind alley<br/>27 vertices"]
  g --- w4(("copy at<br/>depth 4"))
  B --- w4
  B --- w6(("copy at<br/>depth 6"))
  w4 --- D["everything else<br/>(infinite)"]
  w6 --- D
```

Yet b itself seems to have every length (searched below 200), by going far out and coming back.
If so, (b, d) is a vertex of G∞ for every even d ≥ 6, and for large d the theorem says nothing
about its longer paths.
**The exact missing statement:** for u on no long path at index d, (u, d) still has paths of
every length d+1+2k. Such a path cannot be a lift along u. It must reach (u, d) from a
neighbour.

Evidence that it is true: equality of the counts to n = 16, and paths of every length below 80
to the children (b, 6), (b, 8), (b, 10) (randomised search, throwaway script).

A tempting induction fails. Carrying *two* long paths through u, to have one to come up and
one to go on, gives two paths in U(X) that cross next to the target, and needs four paths one
level down, then eight.

## 7. G∞ contains every graph of its history

Map the single vertex of G₁ to ℓ. If G_k sits inside G∞ with its root r_k on ℓ, then by
monotonicity U(G_k, r_k) sits inside U(G∞, ℓ) ≅ G∞ with (r_k, 1) = r_(k+1) on ℓ. So by
induction **every G_k of this history is a subgraph of G∞**, next root on ℓ. With
[Theorem D](rooted-growth.md), G∞ therefore contains the lattice L(64x, 32x) for arbitrarily
large x, and paths from ℓ of unbounded length.

The lemma of section 3 also says something about each single step, which Theorem D does not.
Apply it to a longest path, of length L, in any graph of any history. The argument of section
4 gives at least ⌊(L−3)/2⌋ free neighbours, so the unfolding has a path from its origin of
length at least **2L − 4**.

## 8. Open

1. Equality in section 6. By 6.1 it is enough to reach the vertices (u, d) where u is on no long
   path at index d (6.2).
2. A combinatorial reason for the Jacobsthal form a(n) = a(n−1) + 2·a(n−2).
3. Geometry at infinity: how many ends G∞ has, and whether it is hyperbolic. Balls of size
   about 2ⁿ rule out any finite dimension, and the lattices rule out bounded treewidth.

Figures: [`../mojo/draw_figures.mojo`](../../mojo/draw_figures.mojo) draws the first two and the U-turn; [`../mojo/draw_notes.mojo`](../../mojo/draw_notes.mojo) the others.
