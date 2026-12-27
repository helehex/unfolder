# The total unfolding of a single vertex

Max's name (2026-12-26) for the infinite set of infinite walks that the lasso rule allows,
starting from nothing. It is the standard unfolder, U, with one change: a walk that would
repeat goes on, one graph further, instead of ending.

## The walks

A node's label is a list of **times**. A walk starts at [], at time 0, and takes one step per
tick, for ever. It runs along its graph G without repeating a node. When it would repeat one,
by staying or by stepping back, it jumps instead from the node u where it stands to [u, t], the
root of U(G, u), where t is one more than the last entry of u. There, node (v, d) of U(G, u) is
labelled [v, t + d]. For a walk that only steps away from roots, these times are its own step
counts: each entry is the step at which that much of the label was reached.

    [] → [1] → [2] → [2, 3] → [2, 4] → …

A stay is always open, so no walk has to stop, and no node is dead.

## The walks merged by label

Drawing all the walks at once, with one node for each label, gives a graph with 1, 2, 7, 39
nodes at label lengths 0 to 3 (checked). Every step goes one tick later, so it is a
[Bratteli diagram](https://en.wikipedia.org/wiki/Bratteli_diagram). It joins the graphs of every
history, each on its causal clock ([`causal.md`](causal.md), section 2): a jump from u starts
U(G, u) at c_(k+1) = t(u) + 1.

It has more paths than there are walks: [1, 2] → [2, 3] → [1, 4] → [1, 5] is a
path, but its first and last steps lie in no one graph. "Total unfolding" means the walks.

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

## Reproduce

The structure is built by [`total.mojo`](../mojo/unfolding/total.mojo): `total_unfolding(n)`
gives the labels of length below n, the arrows between them and the jumps.
[`test_total.mojo`](../mojo/test_total.mojo) checks it. To redraw, from `research/`:
`mojo run -I mojo mojo/draw_total.mojo`.
