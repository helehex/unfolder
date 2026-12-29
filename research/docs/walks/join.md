# Walks on joined histories

2026-12-27. The [total unfolding](../rule/total-unfolding.md), merged by label, joins every history.
It has paths that no walk takes. This note says what the join looks like, and what walking it
again gives.

## 1. Every other time

Take a graph G in which every node x has a time t(x), one apart along every edge. A graph of
a history is such a graph. Start a walk at **every** root r, one tick after r, so that it ends
its d-th step at t(r) + 1 + d, and merge by (end vertex, time). Call the result Φ(G). It is
the join of U(G, r) over all r.

**Theorem** (the path statement in Lean, `every_other_time_of_roots`; the step to arrows by
hand). The arrows of Φ(G) from the copies of v go to every w equal or next to v, at exactly
the times

    t(v) + 1,  t(v) + 3,  t(v) + 5,  …,  a(v)

where a(v) − 1 is the largest t(r) + (length of a path from r to v).

*Proof.* Let x₀ = r, …, x_m = v be a path. Each of its last parts x_i, …, x_m is a path too,
from the root x_i. Its value t(x_i) + (m − i) is t(x_m) = t(v) at i = m, has the parity of
t(v) throughout, and from one i to the next changes by 0 or 2. So it takes **every** value
t(v), t(v) + 2, …, t(r) + m. An arrow leaves (v, d) for every neighbour of v and v itself. ∎

So Φ(G) is an unfolding of G in which the set D(v) of path lengths is replaced by the set of
values t(r) + length over all roots, and that set is {t(v), t(v) + 2, …, a(v) − 1}.
**One number for each vertex describes it.**

## 2. The join of the histories

The labels of length k are the union of Φ(G) over the graphs G = G_k of all histories.
Sets of times with the same start and step have the largest of them as union. So in the merge
the arrows from v to w, for labels v, w of length k with w equal or next to v, are at the
times t(v) + 1, t(v) + 3, …, a(v, w), with a(v, w) the largest a_G(v) over the G that hold
the edge vw. **The merge at one length is described by the merge below it and one number on
each directed edge, a stay counting as one.** The paths of the merge are the walks in time along
these arrows.

Checked to label length 5 ([`join.mojo`](../../experiments/join.mojo)):

| label length | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| nodes | 2 | 7 | 39 | 386 | 10870 |
| arrows | 1 | 6 | 48 | 631 | 22515 |
| latest time | 2 | 5 | 10 | 19 | 45 |

This is why the join fills only about half of the edges its columns allow
([`higher-order.md`](higher-order.md), section 1): an arrow needs the right parity.

## 3. A gap that one root has and all roots do not

[Gap-freeness is false](../paths/gaps.md) for one root. In G6 of 0^ω there are joined nodes b, t
with paths from b to t of 1 and 7 steps and none of 3 or 5 (Lean, `native_decide`). So in
U(G6, b) no arrow leaves t at time 32 or 34. (A lasso from b can still end on t at time 32, so
the node is there, but it is dead.) Paths that start further along the 7-step path reach t at
those times and go on.

![The nodes of one path of G6, and the time each reaches t when started there](../../figures/join/every-other-time.svg)

The theorem says this always happens: **over all roots no arrow time is ever skipped**,
whatever gaps single roots have. What is left unknown about Φ(G) is only where each column
of arrows ends.

**The top is still a longest-path problem** (by hand). For an arbitrary G with times, finding
a(v) is NP-hard: give a bipartite graph the times 0 and 1 by its two colours, chosen so that
the start of a path through every vertex ending at v would have time 1. Then a(v) = n + 1,
with n nodes, exactly when such a path exists, and deciding that is NP-complete
([Itai, Papadimitriou and Szwarcfiter 1982](https://doi.org/10.1137/0211056)). So two times, 0
and 1, are already enough. Nothing is known for graphs of histories.

## 4. Nodes

A label [v, s] is in the merge when s = t(v) + 1 (v was the root) or an arrow ends there.
The stay arrows give t(v) + 2, t(v) + 4, …, and arrows from the neighbours give the other
parity from t(v) + 1. So each parity has no holes (by hand), and the times over v can only
skip above the lower of the two ends. **No time is skipped up to label length 5** (checked).
Whether this holds for every length is open. It is not true of every graph: take a square with
times 2, 1, 0, 1 round it and hang a vertex with time 3 on the vertex with time 2. The nodes
over that vertex are at times 3 to 7 and 9, not 8 (checked). So a proof has to use something
about histories.

## 5. Walking the join again

Φ keeps every path of G, so Φ(merge) contains the next merge. It is strictly larger from the
second step on, as far as computed (k = 2 and 3):

| walk | the merge at length 1 | at 2 | at 3 |
| --- | --- | --- | --- |
| nodes of Φ(merge at k) | 7 | 43 | 816 |
| nodes of the merge at k + 1 | 7 | 39 | 386 |

Iterating Φ alone from one vertex, W₁ = point and W_(k+1) = Φ(W_k), is a rule with **no root
to choose**. Every G_k of every history sits in W_k (by hand: U(G, r) is inside Φ(G), which
is inside Φ of anything larger).

| k | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| nodes of W_k | 1 | 2 | 7 | 43 | 1051 |
| latest time | 0 | 2 | 5 | 11 | 33 |

**W grows doubly exponentially** (by hand). Below: it contains the histories, which do
([`rooted-growth.md`](../growth/rooted-growth.md)). Above: the latest time grows by at most |W_k| + 1
in a step, and |W_(k+1)| ≥ 2 |W_k|, so the latest time of W_(k+1) is at most 3 |W_k|. Each
vertex has at most that many copies, so |W_(k+1)| ≤ 3 |W_k|².

**The limit c_W = lim log₂|W_k| / 2^k exists.** The bound reads 3 |W_(k+1)| ≤ (3 |W_k|)², so
log₂(3 |W_k|) / 2^k never increases and is never negative (by hand). Since W_k contains G_k,
c_W is at least the constant of every history, so c_W ≥ 0.1219
([`growth-constant.md`](../growth/growth-constant.md)). From above, |W_6| ≤ 1051 · (33 + 1051 + 1), which
gives c_W < 0.340.

## Open

- Are the times over every node of the merge without holes at all lengths?
- Is a(v) computable without searching paths, on graphs of histories or of W? This is the
  [shortcut question](../hardness/shortcut.md) with one number in place of a set.
- What is c_W? Is it larger than the constant of every history, all of which are below 0.1614?

## Reproduce

From `research/`: `mojo run -I mojo experiments/join.mojo` (about a minute) and
`mojo run -I mojo mojo/draw_join.mojo`.
