# Random choices: what a walker sees

2026-12-27. Max's starting points: every lasso is one single-valued function applied again
and again; pairs of walks; distributions inside the graphs; what motion might mean.
It builds on [`complexity.md`](../hardness/complexity.md) 4, which has the law of a walk and the entropy of where it
ends. Symbols: deg v is the degree, N[v] the closed neighbourhood, D(u) the path lengths to u.

| Result | How known |
| --- | --- |
| The edges of U(G, r) are the orbit steps of the root under all choice functions | Lean, `unfold_adj_iff_orbit` |
| A uniform choice function gives the walk "step uniformly in N[v], stop at the first repeat" | by hand |
| E ∏_cycles (1 − z^λ) = det(I − zP) | by hand; checked to G4 |
| On G_k the walk is short: E[τ] ≤ 2^(k−1) + 1/2 = O(log \|G_k\|), though paths of \|G_k\|^(1−o(1)) edges exist | by hand, from two proved results |
| Along 0^w, τ → ∞ in probability, so E[τ] is unbounded | by hand |
| Along 01^w, the law of τ converges to a proper law | open; numerics |
| Walk-driven histories have no stationary law on rooted graphs; E[c] ≤ 0.139 | by hand; computed |
| Merging walks by (vertex, time) keeps the law at every time, not the law of whole walks | by hand; shares sampled |
| On G_k, a simple random walk never drifts up at an alive node and always does at a dead one | by hand; checked to G6 |

Programs: [`../mojo/walks.mojo`](../../mojo/walks.mojo) (numbers and checks),
[`../mojo/walk_length.mojo`](../../mojo/walk_length.mojo), [`../mojo/observer.mojo`](../../mojo/observer.mojo),
[`../mojo/draw_walks.mojo`](../../mojo/draw_walks.mojo) (figures).

## 1. A lasso is an orbit

A **choice function** f sends each vertex to a member of N[v]. F(G) is the set of them,
with |F(G)| = ∏ (deg v + 1). The orbit r, f(r), f²(r), … has a tail of length μ and then a
loop of length λ (Knuth's names), and first repeats at time τ = μ + λ. A stay is λ = 1.

**Theorem** (Lean: [`Choice.lean`](../../lean/Unfolding/Choice.lean)). *(u, d) → (w, d+1) is an
edge of U(G, r) exactly when some f in F(G) reaches u at time d < τ and f(u) = w.*

Proof. Given a path r = v₀, …, v_d = u and w ∈ N[u], set f(vᵢ) = vᵢ₊₁ and f(u) = w. The
vertices are distinct, so the assignments do not clash. Conversely an orbit that has not
repeated is a path. ∎

So unfolding is the union of the orbits of the root, each drawn against time:

![A lasso on G4 is a descending path of G5](../../figures/walks/choices.svg)

## 2. The distribution

Take f uniform in F(G), so each vertex chooses independently and uniformly. Up to τ no
vertex is asked twice, so

> P(the orbit begins v₀ … v_d) = ∏_{i<d} 1/(deg vᵢ + 1), for v₀ … v_{d−1} distinct.

That is the simple random walk with stays, **killed at its first self-intersection**. With
q(v, d) = P(f^d(r) = v and τ > d),

- the edge (u, d) → (w, d+1) is walked with chance q(u, d)/(deg u + 1);
- these chances are a **unit flow** down U(G, r) from the origin: what enters a node
  either goes on in equal shares to all its children, or stops there.

![Chance of each edge of G5](../../figures/walks/mass.svg)

**Stays and returns.** While the walk is going at time d ≥ 1, staying and stepping back
are one choice each. So exactly

> P(it ends by staying) = 1/(deg r + 1) + P(it ends by stepping back).

**Cycles have a determinant, lassos do not.** Let P be the transition matrix of the walk.
The rows of I − zM_f, with M_f the matrix of f, are independent, so the expectation of the
determinant is the determinant of the expectation; and det(I − zM_f) = ∏ (1 − z^λ) over
the cycles of f. Hence

> E ∏_{cycles C of f} (1 − z^|C|) = det(I − zP).

This is the matrix-tree theorem for cycle-rooted spanning forests (Forman 1993; Kenyon
2011). The node weights q are sums over self-avoiding paths, and counting those is
#P-complete (Valiant 1979), so no such formula is expected for them.

**The same randomness gives spanning trees.** Wilson's algorithm (1996) gives each vertex
a stack of independent choices and removes cycles until none is left. Our lasso is what
the top layer of the stacks shows from r, stopped at the first cycle. Loop-erased walks
erase that cycle and go on; unfolding records it as a dead end.

## 3. A walker sees almost nothing

**Theorem.** *In every history, on G_k from any root, E[τ] ≤ 2^(k−1) + 1/2.*

Proof. A node (v, d) of U(G, r) has parents (u, d−1) and children (w, d+1) with
u, w ∈ N[v], so its degree is at most 2(deg v + 1). Hence the largest degree Δ_k of G_k
is at most 2^k − 2. After time 0, two of the choices at u (stay, step back) stop the
walk, so P(τ > d+1) ≤ ρ P(τ > d) with ρ = (Δ_k − 1)/(Δ_k + 1). Summing,
E[τ] ≤ 1 + (Δ_k + 1)/2. ∎ (k = 1 is trivial.)

Now set this against two results in [`findings.md`](../findings.md): log₂|G_k| ≥ 0.019 · 2^k
for large k, and every node of G_k starts a path of |G_k|^(1−o(1)) edges. So

> E[τ] = O(log |G_k|), and P(τ > L) ≤ exp(−2(L−1)/(Δ_k+1)) = exp(−|G_k|^(1−o(1)))
> for L = |G_k|^(1−o(1)).

The long paths that make the growth doubly exponential are, for a random walker, not
there. **Growth is a statement about which histories exist, not about which are likely.**
The expected number of nodes of G_(k+1) that one f visits is E[τ] + 1.

E[τ] on G_k, root r_k (all paths followed down to weight 10⁻¹¹; the digits shown are
within the rigorous bounds the program prints):

| history | G1 | G2 | G3 | G4 | G5 | G6 |
| --- | --- | --- | --- | --- | --- | --- |
| 0^w | 1 | 1.5 | 1.83 | 2.14 | 2.46 | 2.79 ± 0.01 |
| 01^w | 1 | 1.5 | 1.75 | 1.796 | 1.8034 | 1.805 |
| (01)^w | 1 | 1.5 | 1.83 | 1.95 | 2.03 | 2.02 |

On G6 of 0^w (longest path 493), P(τ > 8) = 0.012.

**Along 01^w the law settles.** P(τ > d) depends only on the ball of radius d about the
root, and that ball stops changing ([`structure.md`](../rule/structure.md), `forgets_seed`). So
for each d, P(τ > d) on G_k is eventually constant: it is the value on the limit graph G∞.

For comparison, on a complete graph with stays τ is the birthday problem, τ ~ √(πn/2)
(random mappings, Flajolet and Odlyzko 1990).

### 3.1 Along 0^w the walk gets arbitrarily long

**The neighbours of the origin** of G_k have degrees 1, 3, 5, …, 2k−3. (The neighbours of
the origin in G_(k+1) are (w, 1) with w in N[origin of G_k]. The origin itself gives a leaf.
Any other w gives a node with one parent and deg w + 1 children.) Hence

> P(τ > 1) = (k−1)/k and P(τ > 2) = (k−1−H_(k−1))/k, where H_n = 1 + 1/2 + … + 1/n.

**Theorem.** *Along 0^w, for every m, P(τ > m on G_k) → 1 as k → ∞. So E[τ] is unbounded.*

Proof. Write π for dropping the last letter of a node, so π^j x lies in G_(k−j). Call x
**J-alive** when x, πx, …, π^(J−1)x are all alive.

1. An alive x has |N[πx]| children, so a J-alive x has degree at least J.
2. Let x be alive at depth e. Its parents are alive. A child (w, e+1) is dead only if w
   lies on one chosen path of length e to πx. So at most e+1 neighbours of x are dead.
3. Let z be a uniform neighbour of an alive x. Each u in N[πx] lies under at most two
   neighbours of x, and x has at least |N[πx]| of them. So the law of πz is at most twice
   the uniform law on N[πx]. The same count for a uniform member of N[y], with y alive,
   gives at most three times uniform on N[πy]. By induction, for J-alive x, the law of
   π^j z is at most 3^j times uniform on N[π^j x], for j < J.

Now induct on the number of steps i: for every J, with probability → 1 the walk has not
stopped by time i and is at a J-alive node X_i. At i = 0 it is at the origin, which is
J-alive for k > J. For the step, take J′ and a much larger J. The next choice stops the walk
only if it is one of at most i+1 visited members of N[X_i], so with chance at most
(i+1)/(J+1). By 2 and 3, π^j X_(i+1) is dead, for some j < J′, with chance at most
Σ_(j<J′) 3^j (i+1)/(J−j+1). Both tend to 0 as J grows. ∎

![Longer than m steps](../../figures/walks/tail.svg)

Computed from balls about the origin, which is all that P(τ > m) depends on
([`../mojo/walk_length.mojo`](../../mojo/walk_length.mojo), exact up to rounding):

| k | 6 | 10 | 20 | 40 | 80 | 200 |
| --- | --- | --- | --- | --- | --- | --- |
| P(τ > 2) | 0.453 | 0.617 | 0.773 | 0.869 | 0.926 | 0.966 |
| P(τ > 3) | 0.225 | 0.413 | 0.618 | 0.760 | 0.852 | |
| P(τ > 4) | 0.125 | 0.292 | 0.510 | 0.675 | | |
| P(τ > 6) | 0.037 | 0.155 | 0.368 | | | |

So the values of E[τ] above keep growing. The proof gives only a very slow rate. **Conjecture:**
τ/k converges in law to a positive limit, so that E[τ] ~ ck. Upper bound: 2^(k−1) + 1/2.

### 3.2 Along 01^w

The values P(τ > m) are fixed once k > m (on G∞):

| m | 2 | 4 | 6 | 8 | 10 | 12 |
| --- | --- | --- | --- | --- | --- | --- |
| P(τ > m) | 0.167 | 0.0238 | 0.0031 | 0.00061 | 0.00015 | 0.000046 |

It falls, but the ratio between successive entries drops too (7, 7.6, 5.1, 3.9, 3.4).
**Open:** does P(τ > m) → 0 on G∞? A walk on G∞ could escape if degrees along it grew fast
enough.

### 3.3 Where the probability sits in G_(k+1)

The walk ends on a node (f^τ(r), τ) of G_(k+1).

- **0^w: no limit object.** By the theorem, the probability of ending within any fixed depth
  tends to 0. It moves out for ever.
- **01^w: each node settles.** The chance of ending at a given node of G∞ is eventually
  constant in k. The constants add up to 1 exactly when the open question of 3.2 has a yes.
  If so, for every ε a fixed finite set of nodes holds 1 − ε of the probability in all G_k.
- **Every history:** how few nodes hold 1 − ε, as k grows, is open. The bound on E[τ] is
  too weak to show that they are a vanishing power of |G_(k+1)|.

## 4. Pairs of walks

**One f.** Two walkers that are ever at the same vertex at the same time stay together,
since f is a function. They can merge and never separate.

**Two independent f, g.** They share a prefix, differ, and may meet again. Meeting at the
same node of U(G, r) means same vertex and same time. Exactly those meetings are glued.
The expected number of common nodes below the origin is Σ p(x)², where p(x) is the chance
of visiting x. On G6 it is 0.25 (0^w), 0.59 (01^w), 0.57 ((01)^w).

**Gluing is a Markov projection.** Define a walk on U(G, r): at x it goes on with
probability q(x)/p(x), to a uniform child, and otherwise stops.

*It has the same p(x) and q(x) as the random lasso.* Proof by induction on depth: both
send q(u, d)/(deg u+1) along each edge out of (u, d). ∎

It forgets how it got to x, so it can join one walk's past to another's future. The result
may pass a vertex of G twice and keep going:

![A walk down G5 that no lasso on G4 makes](../../figures/walks/spliced.svg)

This is the discrete form of Gyöngy's mimicking theorem (1986): a Markov process with the
same one-time laws as a process with memory. **U(G, r) is the state space of that process.**
The share of its walks that are no lasso (10⁶ samples each, standard error below 0.0004).
A lasso stops exactly when it first repeats. About half of these walks go on after a repeat,
and the other half stop before one.

| walk down G_(k+1), read on G_k | G3 | G4 | G5 | G6 |
| --- | --- | --- | --- | --- |
| 0^w | 0 | 0.066 | 0.118 | 0.165 |
| 01^w | 0 | 0.0013 | 0.0025 | 0.0027 |
| (01)^w | 0 | 0.033 | 0.021 | 0.039 |

## 5. Motion

**A speed limit.** G_k is two-coloured by depth, so every step changes depth by exactly
±1. Depth moves at speed at most 1, and speed 1 is a walk along causal arrows, deeper at
every step: the lifted walks of section 1. (Birth arrows point both up and down, and a walk
along them has at most k − 1 steps in G_k: [`causal.md`](../rule/causal.md).)

**A push downwards.** *At an alive node of G_(k+1) other than the origin there are at
least as many children as parents. At a dead node there are no children.* Proof: an alive
(v, d), with d ∈ D(v), has the child (w, d+1) for every w ∈ N[v]; its parents are some of
the (u, d−1) with u ∈ N[v]. ∎ So for the simple random walk the expected change of depth
is ≥ 0 on alive nodes and −1 on dead ones. The graph pushes a walker down, and the dead
leaves send it back.

| G_k of 0^w | G3 | G4 | G5 | G6 |
| --- | --- | --- | --- | --- |
| dead nodes | 3 of 5 | 7 of 12 | 34 of 59 | 614 of 1189 |
| share of time on them | 0.38 | 0.35 | 0.27 | 0.16 |
| mean depth of the walker | 1.0 | 1.6 | 3.7 | 13.4 |
| largest degree | 3 | 5 | 10 | 21 |

Both walks of this note live on the same graph and behave very differently: the random
lasso of G_k dies after a few steps, and the simple random walk on G_(k+1), which may
revisit, goes on for ever and spends its time around the middle depths.

**What might move.** Within one graph we have found no localised thing that persists and
travels; a random walker only spreads. Across steps there is the observer of section 6.

## 6. The observer that moves by its own walk

Let the next root be where a uniform random lasso ends: r_(k+1) = (f^τ(r_k), τ), a node of
G_(k+1). This makes the history random, a Markov chain on rooted graphs.

![The first steps of the chain](../../figures/walks/observer.svg)

**It has no stationary law on rooted graphs**, because |G_k| at least doubles at every step.
The question that can have an answer is about the ball of radius R about the observer.

**What the past has to say.** The ball of radius R about r_(k+1) is built from the ball of
radius R+τ about r_k, or R+τ−2 if the walk ended by staying. (A path of U(G_k) near the new
root comes from paths of G_k from r_k at most that long.) Only when τ = 1 and the walk
stayed does the radius shrink, as in `forgets_seed`. On average it grows, since
E[τ] − 2 P(stays) is positive from G3 on. So this argument does **not** show that the
observer forgets its past.

**Numbers** ([`../mojo/observer.mojo`](../../mojo/observer.mojo); exact up to (G5, r5), over all
histories, with paths cut at weight 10⁻¹¹; G6 from 20,000 sampled histories):

| | G1 | G2 | G3 | G4 | G5 | G6 |
| --- | --- | --- | --- | --- | --- | --- |
| E[τ], observer | 1 | 1.5 | 1.771 | 1.892 | 1.997 | 2.12 ± 0.01 |
| E[τ], origin | 1 | 1.5 | 1.833 | 2.145 | 2.463 | 2.79 |
| P(walk ends by staying) | 1 | 0.75 | 0.75 | 0.743 | 0.733 | 0.726 ± 0.003 |

A walk that ends by staying puts the observer on a leaf, so this happens about three times
in four.

**Growth constant.** c_k = log₂(|G_k| + 1)/2^k never increases
([`growth-constant.md`](../growth/growth-constant.md), Lean), so c_6 bounds c from above on every
history. Over all 705 histories to G6, |G_6| runs from 324 to 874 (origin: 1189; 01^w: 365),
and **E[c] ≤ E[c_6] = 0.1389**. The limit c is a random variable, at least 0.0195 always.
Whether it is almost surely constant is open. Early roots affect it as well as late ones, so
my guess is that it is not.
