# The total unfolding of a single vertex

Max's name (2026-12-26) for the infinite set of infinite walks that the lasso rule allows,
starting from nothing. It is the standard unfolder, U, with one change: a walk that would
repeat goes on, one graph further, instead of ending.

## The walks

A node's label is a list of **times**. A walk starts at [], at time 0, and makes one move per
tick, for ever. It runs along a graph G from a node x, as a path of G, and records itself in
H = U(G, x): it stands at the node (end of the path, its length). So **each step goes one row
down H, and no walk ever goes up**. It may move to a neighbour in G or stay. The first repeat
ends the path: the walk takes that step, onto a lasso node of H, and can step no further.

It can always **jump**: from the node y of H where it stands, to [y, t], the root of
U(H, y), where t is one more than the last entry of y. Then G is H and x is y. Jumping early
is allowed; after a repeat it is the only move. There, node (v, d) of U(H, y) is labelled
[v, t + d]. The first move is the jump from [] onto G1. **The time of a label is the number
of moves taken.**

    [] → [1] → [2] → [2, 3] → [2, 4] → …

A jump is always open, so no walk has to stop.

So it is the rule of U itself, walked one graph at a time: the repeat is counted on G, the
graph before the one the walk stands in. (An earlier version of this note counted it on H and
let a walk step either way there, which was wrong by one level.)

## The walks merged by label

**The set of walks is the source of truth.** The merged figure is only a way to see it, and is
not an accurate depiction of which walks exist.

Drawing all the walks at once, with one node for each label, gives a graph with 1, 2, 7, 39
nodes at label lengths 0 to 3 (checked). Every arrow goes one tick later, so it is a
[Bratteli diagram](https://en.wikipedia.org/wiki/Bratteli_diagram). It joins the graphs of every
history, each on its causal clock ([`causal.md`](causal.md), section 2): a jump from u starts
U(G, u) at c_(k+1) = t(u) + 1.

It has more paths than there are walks: [1, 2] → [2, 3] → [1, 4] → [1, 5] is a
path, but its first and last steps lie in no one graph, and no walk takes it (Lean,
`merged_path` and `no_walk`). "Total unfolding" means the walks.

The merge grows fast. One graph further, to `G5`, it has 386 more nodes, at times up to 19
where `G4` stops at 10. Names are left off: a node is its column's name followed by its time,
and the jumps are not drawn, since the jump from a node lands on the top of the column with its
name.

![the merged total unfolding to G5](../../figures/total/total-g5.svg)

## In Lean

[`Total.lean`](../../lean/Unfolding/Total.lean), standard axioms only. A history is any choice
of roots, and its graphs are those of the existing core, `Rooted`.

| Result | Lean |
| --- | --- |
| the walks are exactly the paths and lassos from the roots of the graphs of all histories | `reach_iff` |
| every move takes one tick, so the time of a label is the number of moves | `Step.tick`, `After.time` |
| every finite walk goes on for ever | `Reach.infinite` |
| the labels of length k are the nodes of the graphs G(k+1) of all histories, and in one graph the label names the node | `label_iff`, `Hist.injective` |
| the arrows of the merge are the edges of those graphs, pointed forward in time, and the jumps | `arrow_iff` |
| every edge and every step carries a signature, and a jump reads `0…0+` | `Hist.signature`, `Step.signature`, `jump_signature` |
| at most 2^(t−1) labels end at time t ≥ 1 | `labels_at_time` |
| the merge has a path that no walk takes | `merged_path`, `no_walk` |
| a list of labels can be tested: `check` says yes exactly when some walk takes them | `Check.check_iff` |

## Testing a walk

A walk through the [unfolding lattice](lattice.md) with no stopping rule is any list of labels
that only follows edges. [`Check.lean`](../../lean/Unfolding/Check.lean) says whether the lasso
rule allows it, from the labels alone:

    #eval Unfolding.Total.Check.check [[], [1], [1, 2], [1, 3], [1, 3, 4]]  -- true
    #eval Unfolding.Total.Check.check [[], [1], [1, 2], [1, 3], [1, 4]]     -- false

The list starts at [] and has one label for each tick. Each new label must be

- **the jump**, [y, t] from y with t one more than the last entry of y; or
- **a step** one tick on, where the node of G left is new to this stretch (the walk has not
  repeated yet) and the next is the same node or a neighbour in G.

The graph G is not built. It is named by the labels jumped from, and an edge of it is tested by
the definition of U: a path of one exact length in the graph before, found by search, and so on
down. That search is exponential in the worst case. It takes labels, not depth words.

## Signatures

A label that is one entry short repeats its last entry, so [2] stands for [2, 2, 2, …] and
[] for [0, 0, 0, …]. Then the signature of any step, along a graph or jumping up, is the change of each entry: zeros, then `+` or `−` ([`causal.md`](causal.md), section 4). A jump reads `0…0+`:
it is a stay, one graph further on.

**Proof** (by hand; `Step.signature` in Lean). A step along U(G, u) goes from [v, s] to [w, s + 1] with w equal or next
to v. The time u was entered, and so t, cancels: the last entry changes by one and the others
change as v to w does in G, which by induction is a signature. A jump changes u into [u, t]
with t one more than u's last entry. ∎

So signatures are the same with times as with depths, and times need no change of convention.

Arrows in the drawings point the way the edge was born (the first entry that differs
increases), so some point back up in time.

![the total unfolding to label length 2](../../figures/total/length-2.svg)

![the total unfolding to label length 3](../../figures/total/length-3.svg)

Each edge has a **birth node**: the longest prefix its two ends share, the node whose stay
made it (for a jump, the node left). [`draw_total.mojo`](../../mojo/draw_total.mojo) also draws the figure with every edge named by
its birth node and coloured by the `G_k` that node is in, to `G4` and `G5`, into `build/`.

## Random walks

[`draw_walk.mojo`](../../mojo/draw_walk.mojo) draws one walk with every open move equally likely
over the merged figure, each edge carrying its event, and why it could take each step.

A walk can be drawn at random in two ways, which give different walks. **Even choices**: at
each move take one of the open ones (a neighbour, a stay or the jump), each as likely as the
others. **Uniform walks**: make every walk of n moves as likely as every other.

Neither needs the graphs built. For even choices, neighbours are looked up on demand
([`lazy.mojo`](../../mojo/unfolding/lazy.mojo)). For uniform walks they are counted exactly:
with P(y, l) the paths and lassos of l steps that end at node y of U(G, x), the ways to make
n more moves are W(G, x, n) = Σ_y P(y, n) + Σ_{l<n} Σ_y P(y, l) W(U(G, x), y, n − 1 − l)
([`sample.mojo`](../../mojo/unfolding/sample.mojo), checked against every walk to 12 moves):
1 140 881 walks of 12 moves and 89 253 161 of 14.

### The walker is exact

The even-choice walker never draws a walk and then tests it. At each step it lists the open
moves and picks one. To list them it asks which paths exist in the graphs before, so what
has to be right is that list: every move of the rule, nothing else, and nothing twice.

[`Walker.lean`](../../lean/Unfolding/Walker.lean) is the walker as a Lean program, function
for function, with its node ids, interning tables and memos, proved against
`Total.Step`, the rule. Standard axioms only.

| Result | Lean |
| --- | --- |
| the open moves and the jump lead to distinct labels; each is a move of the rule, and every move of the rule is among them | `exact_moves` |
| every run of the walker is a walk of the rule, and every walk is a run | `run_exact`, `run_complete` |
| the words `random_ui64` keeps fall evenly into the n choices | `pick_even` |

So a walk has probability ∏ 1/(open moves) over its steps, given an even pick at each.

The proof does not reach:

- **The Mojo code.** It is a second copy of the program, matched by hand and checked by
  `mojo run tasks.mojo check-walker`: every walk of 10 moves and 300 of 30 give the same
  node ids in the same order (computer, that scope).
- **Numbers.** Lean's are unbounded, Mojo's 64 bits; they agree while node ids stay under
  2³¹ and times under 2³² (the walker raises at that time).
- **Randomness.** `random_ui64` is the Philox generator, pseudo-random: that its words are
  even is assumed, not proved. It skips words under 2⁶⁴ mod n, which `pick_even` shows
  leaves an even pick; no walk or move is thrown away.

The sampler of uniform walks (`sample.mojo`) is not covered.

An example, the first seeded pair.

![two walks of the total unfolding](../../figures/total/walk-pair.svg)

The figures and numbers below use even choices.

**Clock drift** grows in proportion to the moves (best guess). Two walks always agree on
their time, so the only clock that can differ is the jumps made, which is the length of the
label. The mean gap, fitted over moves 10 to 20, is about 0.07 t + 0.16.

![clock drift of two walks](../../figures/total/walk-clocks.svg)

- Over those moves a line fits better than a multiple of √t plus a constant (the walk
  program prints both errors). √t is what independent equal steps would give; a line says
  that walks keep different jump rates.
- It is a fit to short walks, not a proof. The jump rate itself is still falling at 28 moves
  (0.56 a move by move 8, 0.44 by move 28), so the long-run law could be slower than a line.
- A check on 10 000 pairs to 28 moves gave a mean gap of 2.23 jumps, a little above that
  line (2.12), so the slope is not yet settled.

**Spatial drift** is about half an edge a move. The distance is the fewest edges in the merge,
either way along each, so it may take paths that no walk takes. Fitted over moves 10 to 20,
the mean is about 0.46 t + 0.65. The increments are still falling slowly.

![distance between two walks](../../figures/total/walk-distance.svg)

- The distance is even, and at least the gap in jumps (by hand: an edge changes the time by
  one and the length of the label by at most one).
- Raising the cut of the merge from 12 to 14 and 16 changed none of 26 000 distances at moves
  0 to 12, so shortest paths do not seem to need later times (conjecture).

### Steps as space

Call t the moves made and x the steps among them, so that the label has k = t − x entries. A
move adds 0 or 1 to x.

Labels alone do not say which nodes are causally related: that takes their pasts
([causal](causal.md), "Spacetime").

In the merge, the distance from the node [1, …, t] of the walk that only jumps to a node of the same time t is
**2x** (by hand; also checked node by node to t = 16, and to t = 12 by
[`test_sample.mojo`](../../mojo/test_sample.mojo)).

- At least 2x: a jump edge keeps x, so x must be raised by x step edges, each going one later
  in time, and as many edges must go back.
- **A step and a jump commute.** For a step c → d one later, write c' = (c, t(c) + 1) for the
  node a jump from c reaches. Then c' → d' is a step: it is the step c → d recorded in U(H, c).
- So every label w of length k is x steps down from [1, …, k]. Say w lies in U(H, a). It is
  t − t(a) − 1 steps down from a'. By induction on k, a is t(a) − k + 1 steps down from
  [1, …, k − 1], and jumping commutes past them: a' is as many steps down from [1, …, k].
  The two counts add to t − k = x.
- At most 2x: go back x jumps from [1, …, t] to [1, …, k], then x steps down to w.

The two sides of a square end at one label but in different graphs, so this is a fact about the
merge and not about any one walk.

### A rule for the edges of the merge

Unfolding every graph stops near time 16. The merge very nearly follows a rule that goes
further ([`merged.mojo`](../../mojo/unfolding/merged.mojo), `by_rule`). Write a label of length
k + 1 as (a, s), with a of length k and s > t(a). Then (a, s) — (b, s + 1) when b is a or
joined to a, and s − t(a) is odd: level k + 1 is level k, allowed to stay, times a line of
time. s runs up to a bound M(a): 2 for [], 5 on length 1, 9 or 10 on length 2, and unbounded
as far as is used here beyond.

Checked at time 16: the rule has 44 298 labels and 141 976 edges against 44 290 and 141 694,
and 67 of 340 000 distances differ. It is not exact. The spatial drift uses it.

## Reproduce

The structure is built by [`total.mojo`](../../mojo/unfolding/total.mojo): `total_unfolding(n)`
gives the labels of length below n, the arrows between them and the jumps.
[`test_total.mojo`](../../mojo/test_total.mojo) checks it. To redraw, from `research/`:
`mojo run -I mojo mojo/draw_total.mojo`, and `mojo run -I mojo mojo/draw_walk_pairs.mojo`
(about a minute) for the random walks.
