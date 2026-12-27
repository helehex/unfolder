# The total unfolding of a single vertex

Max's name (2026-12-26) for the infinite set of infinite walks that the lasso rule allows,
starting from nothing. It is the standard unfolder, U, with one change: a walk that would
repeat goes on, one graph further, instead of ending.

## The walks

A node's label is a list of **times**: the step of the walk at which that much of the label was
reached. A walk starts at [], at time 0, and takes one step per tick, for ever. It runs along its graph G
without repeating a node. When it would repeat one, by staying or by stepping back, it jumps
instead from the node u where it stands to [u, t], the root of U(G, u), t being its step count.
There, node (v, d) of U(G, u) is labelled [v, t + d].

    [] → [1] → [2] → [2, 3] → [2, 4] → …

A stay is always open, so no walk has to stop, and no node is dead.

## The walks merged by label

Drawing all the walks at once, with one node for each label, gives a graph with 1, 2, 7, 39
nodes at label lengths 0 to 3 (checked). Every step goes one tick later, so it is a
[Bratteli diagram](https://en.wikipedia.org/wiki/Bratteli_diagram). It is the union over
histories on the causal clock ([`higher-order.md`](higher-order.md), section 1): a jump from u
starts U(G, u) at c_(k+1) = t(u) + 1.

It has more paths than there are walks: [1, 2] → [2, 3] → [1, 4] → [1, 5] is a
path, but its first and last steps lie in no one graph. "Total unfolding" means the walks.

## The histories inside it

A history's graphs are pieces of the total unfolding: G_k is the part at label length k−1
that lies over the jumps from r₁, …, r_(k−1). Its labels are its depth words shifted by one
vector ([`notation.md`](notation.md#names-lists-of-times)), and merging every history gives
the whole of it (checked to label length 3).

**One point to settle.** Along a graph every arrow here goes one tick later, and the merged
graph, the drawings and the proof below use only such steps. From G4 on, a graph has cycles,
so a path in it can also step back to a node it has not visited. Such a step would leave a
walk's clock ahead of the label it stands on. This note reads a walk as taking forward steps
only; the paths that turn back still count in building the next graph, where their lengths
are the new times.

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

![the total unfolding to label length 2](../figures/higher/jumps.svg)

![the total unfolding to label length 3](../figures/higher/jumps4.svg)

## Reproduce

From `research/`: `mojo run -I mojo mojo/draw_jumps.mojo` (`mojo/figures/levels.mojo` builds
the union).
