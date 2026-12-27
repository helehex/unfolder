# The total unfolding

Max's name (2026-12-26) for the infinite set of infinite walks that the lasso rule allows,
starting from nothing. It is the standard unfolder, U, with one change: a walk that would
repeat goes on, one graph further, instead of ending.

## The walks

A node's label is a list of **times**: the step of the walk at which that much of the label was
reached. A walk starts at [0] and takes one step per tick, for ever. It runs along its graph G
without repeating a node. When it would repeat one, by staying or by stepping back, it jumps
instead from the node u where it stands to [u, t], the root of U(G, u), t being its step count.
There, node (v, d) of U(G, u) is labelled [v, t + d].

    [0] → [0, 1] → [0, 2] → [0, 2, 3] → [0, 2, 4] → …

A stay is always open, so no walk has to stop, and no node is dead.

## The walks merged by label

Drawing all the walks at once, with one node for each label, gives a graph with 1, 2, 7, 39
nodes at label lengths 1 to 4 (checked). Every step goes one tick later, so it is a
[Bratteli diagram](https://en.wikipedia.org/wiki/Bratteli_diagram). It is the union over
histories on the causal clock ([`higher-order.md`](higher-order.md), section 1): a jump from u
starts U(G, u) at c_(k+1) = t(u) + 1.

It has more paths than there are walks: [0, 1, 2] → [0, 2, 3] → [0, 1, 4] → [0, 1, 5] is a
path, but its first and last steps lie in no one graph. "Total unfolding" means the walks.

## Signatures

A label that is one entry short repeats its last entry, so [0, 2] stands for [0, 2, 2, …].
Then the signature of any step, along a graph or jumping up, is the change of each entry after
the first: zeros, then `+` or `−` ([`causal.md`](causal.md), section 4). A jump reads `0…0+`:
it is a stay, one graph further on.

**Proof** (by hand). A step along U(G, u) goes from [v, s] to [w, s + 1] with w equal or next
to v. The time u was entered, and so t, cancels: the last entry changes by one and the others
change as v to w does in G, which by induction is a signature. A jump changes u into [u, t]
with t one more than u's last entry. ∎

So signatures are the same with times as with depths, and times need no change of convention.

Arrows in the drawings point the way the edge was born (the first entry that differs
increases), so some point back up in time.

![the total unfolding to label length 3](../figures/higher/jumps.svg)

![the total unfolding to label length 4](../figures/higher/jumps4.svg)

## Reproduce

From `research/`: `mojo run -I mojo mojo/draw_jumps.mojo` (`mojo/figures/levels.mojo` builds
the union).
