# The total unfolding of a single vertex

Max's name (2026-12-26) for the infinite set of infinite walks that the lasso rule allows,
starting from nothing. It is the standard unfolder, U, with one change: a walk that would
repeat goes on, one graph further, instead of ending.

## The walks

A node's label is a list of **times**. A walk starts at [], at time 0, and takes one step per
tick, for ever. It runs along its graph G without repeating a node, crossing edges either way. When it would repeat one,
by staying or by stepping back, it jumps instead from the node u where it stands to [u, t], the
root of U(G, u), where t is one more than the last entry of u. There, node (v, d) of U(G, u) is
labelled [v, t + d]. For a walk that only steps away from roots, these times are its own step
counts: each entry is the step at which that much of the label was reached. A walk that
steps back towards a root goes to an earlier time, so for it the two differ (below).

    [] → [1] → [2] → [2, 3] → [2, 4] → …

A stay is always open, so no walk has to stop, and no node is dead.

## The walks merged by label

Drawing all the walks at once, with one node for each label, gives a graph with 1, 2, 7, 39
nodes at label lengths 0 to 3 (checked). Every arrow goes one tick later, so it is a
[Bratteli diagram](https://en.wikipedia.org/wiki/Bratteli_diagram). It joins the graphs of every
history, each on its causal clock ([`causal.md`](causal.md), section 2): a jump from u starts
U(G, u) at c_(k+1) = t(u) + 1.

It has more paths than there are walks: [1, 2] → [2, 3] → [1, 4] → [1, 5] is a
path, but its first and last steps lie in no one graph, and no walk takes it (Lean,
`merged_path` and `no_walk`). "Total unfolding" means the walks.

## A walk can step back in time

In G4 a walk can go to depth 2 and then up again, so its sixth step ends at time 4:

![A walk whose last step goes back in time](../figures/total/walk-back.svg)

This changes nothing in the merge. Walks that only ever step later already give every
label and every arrow (`label_forward`, `Edge.forward`). Only the set of walks is larger
than "one tick a step" would suggest. The time of a walk's label is at most its number of
steps, with the same parity (`After.time`).

## In Lean

[`Total.lean`](../lean/Unfolding/Total.lean), standard axioms only. A history is any choice
of roots, and its graphs are those of the existing core, `Rooted`.

| Result | Lean |
| --- | --- |
| the states of the walks are exactly the self-avoiding paths from the roots of the graphs of all histories | `reach_iff` |
| every finite walk goes on for ever | `Reach.infinite` |
| the labels of length k are the nodes of the graphs G(k+1) of all histories, and in one graph the label names the node | `label_iff`, `Hist.injective` |
| the arrows of the merge are the edges of those graphs, pointed forward in time, and the jumps | `arrow_iff` |
| every edge and every step carries a signature, and a jump reads `0…0+` | `Hist.signature`, `Step.signature`, `jump_signature` |
| at most 2^(t−1) labels end at time t ≥ 1 | `labels_at_time` |
| the merge has a path that no walk takes | `merged_path`, `no_walk` |
| a walk can step back in time | `walk_steps_back` |

## Signatures

A label that is one entry short repeats its last entry, so [2] stands for [2, 2, 2, …] and
[] for [0, 0, 0, …]. Then the signature of any step, along a graph or jumping up, is the change of each entry: zeros, then `+` or `−` ([`causal.md`](causal.md), section 4). A jump reads `0…0+`:
it is a stay, one graph further on.

**Proof** (by hand). A step along U(G, u) goes from [v, s] to [w, s + 1] with w equal or next
to v. The time u was entered, and so t, cancels: the last entry changes by one and the others
change as v to w does in G, which by induction is a signature. A jump changes u into [u, t]
with t one more than u's last entry. ∎

So signatures are the same with times as with depths, and times need no change of convention.

Arrows in the drawings point the way the edge was born (the first entry that differs
increases), so some point back up in time.

![the total unfolding to label length 2](../figures/total/length-2.svg)

![the total unfolding to label length 3](../figures/total/length-3.svg)

## Random walks

A walk can be drawn at random in two ways, which give different walks. **Even choices**: at
each step take one of the open moves (a new neighbour, or the jump), each as likely as the
others. **Uniform walks**: make every walk of n steps as likely as every other.

Neither needs the graphs built. For even choices, neighbours are looked up on demand
([`lazy.mojo`](../mojo/unfolding/lazy.mojo)). For uniform walks they are counted exactly,
from C(G, n) = the paths of n steps from the root, plus C(U(G, x), n − 1 − l) for each path
of l < n steps ending at x ([`sample.mojo`](../mojo/unfolding/sample.mojo)): 2 153 294 walks
of 12 steps and 235 988 102 of 14.

An example, the first seeded pair in which a walk steps back where the figure shows true
coordinates. Walk 1 steps back twice, so after 16 steps it is at time 12.

![two walks, one stepping back in time](../figures/total/walk-pair.svg)

The figures and numbers below use even choices.

**Clock drift** grows in proportion to the steps (best guess). A walk has two
clocks: the jumps it has made and its label's time. The mean gap between two walks, fitted over
steps 10 to 20, is about 0.08 t + 0.09 in jumps and 0.10 t − 0.61 in time.

![clock drift of two walks](../figures/total/walk-clocks.svg)

- Over those steps a line fits far better than a multiple of √t plus a constant (the walk
  program prints both errors). √t is what independent equal steps would give; a line says
  that walks keep different jump rates.
- It is a fit to short walks, not a proof. The jump rate itself is still falling at 28 steps
  (0.55 a step by step 8, 0.42 by step 28), so the long-run law could be slower than a line.
- A check on 55 000 pairs to 28 steps gave mean gaps of 2.50 jumps and 2.35 in time,
  a little above those lines, so the slope is not yet settled (0.09 and 0.11 over steps 12 to 24).

**Spatial drift** is about half an edge a step. The distance is the fewest edges in the merge,
either way along each, so it may take paths that no walk takes. Fitted over steps 10 to 20,
the mean is about 0.46 t + 0.67. The increments are still falling slowly.

![distance between two walks](../figures/total/walk-distance.svg)

- The distance is even, and at least both clock gaps (by hand: an edge changes the time by
  one and the length of the label by at most one).
- A walk has stepped back in time at least once with probability 18.0% by 12 steps (every
  walk) and about 30% by 16 (20 000 walks).
- Raising the cut of the merge from 12 to 14 and 16 changed none of 26 000 distances at steps
  0 to 12, so shortest paths do not seem to need later times (conjecture).

### A rule for the edges of the merge

Unfolding every graph stops near time 16. The merge very nearly follows a rule that goes
further ([`merged.mojo`](../mojo/unfolding/merged.mojo), `by_rule`). Write a label of length
k + 1 as (a, s), with a of length k and s > t(a). Then (a, s) — (b, s + 1) when b is a or
joined to a, and s − t(a) is odd: level k + 1 is level k, allowed to stay, times a line of
time. s runs up to a bound M(a): 2 for [], 5 on length 1, 9 or 10 on length 2, and unbounded
as far as is used here beyond.

Checked at time 16: the rule has 44 298 labels and 141 976 edges against 44 290 and 141 694,
and 71 of 340 000 distances differ. It is not exact. The spatial drift uses it.

## Intervals: the total unfolding and the causal graph

A proposal, not yet adopted. The [causal graph](causal.md) has the same labels. Its arrows
join neighbours along a graph, pointing later, and go from every node to each node that lies
over it (a jump is the one-tick case). No path in it goes back in time.

![the two walks on the causal graph](../figures/total/walk-pair-causal.svg)

Read a jump as moving through time and a walked step as moving through space. Then:

- **Time-like** (x causes y): τ = the jumps between them, the difference of the label
  lengths. It is the same along every chain, and Δt = τ + (walked links).
- **Null**: τ = 0, a walk down one graph. Each graph is the light cone of its root, since
  depth is distance.
- **Space-like** (neither causes the other): the distance in the total unfolding, which may
  go up and down. Two walks at the same time, on different labels, are always space-like.

This is not Minkowski's interval: times add (t = τ + walked), they do not combine as
t² = τ² + x², and τ is a property of the two events, so there is no twin effect.

## Reproduce

The structure is built by [`total.mojo`](../mojo/unfolding/total.mojo): `total_unfolding(n)`
gives the labels of length below n, the arrows between them and the jumps.
[`test_total.mojo`](../mojo/test_total.mojo) checks it. To redraw, from `research/`:
`mojo run -I mojo mojo/draw_total.mojo`, and `mojo run -I mojo mojo/draw_walk_pairs.mojo`
(about a minute) for the random walks.
