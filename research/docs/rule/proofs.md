# Causal pasts as proofs

2026-12-29. From Max: each edge crossed in the current graph adds a rule that walks can use
to build the next one. Those rules form a logic program, and a causal past of a walk
([causal](causal.md), "Minimal enablings") is a proof of it.

| Result | How known |
| --- | --- |
| An event is in every causal past exactly when some move cannot be derived without it | Lean: `avoidable_iff` in [`Horn.lean`](../../lean/Unfolding/Horn.lean) |
| The pasts found this way are those of the library that builds every graph | checked, every walk to `G5`, and the counts of walks with two to `G6` |
| The must events are what one pass over the past cones gives | Lean: `needs_iff`; the pasts built on it are those found by derivation, every walk to `G6` of at most 10 moves |
| All pasts of a walk can be counted without listing them | method below; checked against brute force on random families, and each of 595 listed pasts is minimal |
| How deep random walks can be traced | measured, table below |

## The program

```
edge (u,d)-(w,d+1) of G_(k+1)  <-  the jump into G_(k+1), the edge uw of G_k (unless u = w),
                                   and for ONE path of length d to u in G_k:
                                   its steps in G_(k+1) and the edges of G_k it crosses
jump into G_(k+2)              <-  the jump into G_(k+1), and ONE step into its root
```

It is a [Horn](https://en.wikipedia.org/wiki/Horn-satisfiability) program (Datalog without
negation) with events for atoms. A clause is an "and", the choice of clause an "or". Every
cause is earlier than its effect, so the program has no cycles. A causal past is a smallest
set holding the walk's moves in which every event has a clause.

[`proofs.mojo`](../../mojo/unfolding/proofs.mojo) makes clauses only for events asked
about, looking up paths with the [lazy walker](../../mojo/unfolding/lazy.mojo), so no graph
is built whole. [`prove.mojo`](../../mojo/prove.mojo) prints the proof of a random walk, and
with `all` counts its pasts.

## Three questions, three costs

| Question | How it is answered | Cost |
| --- | --- | --- |
| one past | a first proof of each event, then leave out whatever can be left out | one path search per event, then a pass of checks per event |
| which events are in **every** past (must) | one pass over the past cones of the circuit | the circuit, then one pass |
| **all** pasts, so which are in some (may) | compile the circuit below | polynomial in the diagram, which can be large |
| minimal enablings | any of these with `lifts` off | the same |

So knowing where a walk can go is finding one proof. Knowing all its causes is finding every
proof, a different size of question.

![One walk of 9 moves with two causal pasts](../../figures/causal/proofs.svg)

The figure is the shortest kind of walk with two. Everything is shared but the way to make one
node of `G5`, which the edge walked by move 9 steps from: one event in the one past, five in
the other.

## The provenance circuit

The clauses reachable backwards from the moves form an and/or graph: the walk's
**provenance circuit** ([Deutch, Milo, Roy, Tannen](https://www.math.tau.ac.il/~milo/projects/bpq/papers/icdt14b.pdf)).
Its value in the free distributive lattice (families of sets, `or` = union, `and` = pairwise
unions, both keeping only the smallest) is exactly the family of causal pasts: each listed set
is a past, and every past is listed. Because the program has no cycles, one bottom-up pass
computes it.

**Paths are not listed whole.** A clause per path repeats the beginnings paths share. Two more
kinds of free atom avoid that: "a path has led to node `a`", once for all the edges leaving
`a`, and "a path from the root to `v` over exactly the vertices `S`", whatever its order. These
are the states of [Held and Karp](https://en.wikipedia.org/wiki/Held%E2%80%93Karp_algorithm):
each is reached from a smaller one over one edge of the graph before and one step.

**Past cones** (Max). Give every atom the set of events that all its proofs hold:

```
must(a) = {a} ∪  ⋂ over clauses c of a  ( ⋃ over b in c  must(b) )
must(walk) = ⋃ over its moves  must(move)
```

with `{a}` left out for a free atom. One pass, causes first, with no search. It is exact, not a
bound (Lean: `needs_iff`), because there are no cycles and a union of pasts is a past. These
are the forced nodes of the and/or graph.

The family is then kept as a [zero-suppressed decision diagram](https://en.wikipedia.org/wiki/Zero-suppressed_decision_diagram)
([`zdd.mojo`](../../mojo/unfolding/zdd.mojo), [`horn.mojo`](../../mojo/unfolding/horn.mojo)):
shared parts are stored once, and the pasts are counted without being listed. Two things keep
it small:

1. **Must events first.** They are in every past, so they are constants, not variables. Only
   what the pasts choose between is stored. When one past holds only must events, it is the
   only one and the diagram is empty.
2. **Absorption.** An atom with a clause that costs nothing has its other clauses skipped.

The first is what makes it work: with only the events of single clauses as constants, a
20-move walk ran past 4 000 000 nodes.

**Against listing paths whole and finding the must events by derivation** (one derivation of
the moves without each event of one past, the method before this one), 30 walks at each length,
on those both finished within 10 s. Both gave the same sets on every walk to `G6` of at most 10
moves and on 56 walks of 20 and 30 moves (2026-12-29):

| Moves | Median speed-up | Range | Total time, before / now |
| --- | --- | --- | --- |
| 20 | 1.0 | 0.5 to 5 | 0.51 s / 0.46 s |
| 30 | 1.8 | 0.2 to 7 | 4.1 s / 3.0 s |
| 40 | 2.2 | 1 to 13 | 3.8 s / 1.2 s |
| 60 | 4.8 | 0.9 to 84 | 15 s / 4.6 s |

## The unconstrained lattice

With no stopping rule ([causal](causal.md), section 6) a walk can pad its path with stays, so `(u, d)`
is a node of `G_(k+1)` exactly when `d ≥ dist(r, u)`, and that distance is read off the two
depth words ([lattice](lattice.md), "Distance"). The same program applies, with one change:
a path need not avoid itself, so its clauses split into one per edge,

```
edge (a -> b)  <-  a reached, and the edge walked (unless a stay)
a reached      <-  ONE edge into a        (a root: the jump into its graph)
```

**No search is needed at all**, and the circuit is polynomial in the part of the graphs below
the walk ([`free.mojo`](../../mojo/unfolding/free.mojo), for any labels, including walks that
repeat). But that part is large: every predecessor counts, not one path. The walks of the
table above, read as lattice walks, 10 s each
([`lattice_pasts.mojo`](../../experiments/lattice_pasts.mojo)):

| Moves | Circuit built | Must events | All pasts | Median events in the circuit | Largest |
| --- | --- | --- | --- | --- | --- |
| 20 | 30 | 30 | 28 | 117 | 14 557 |
| 30 | 28 | 24 | 21 | 7 646 | 660 792 |
| 40 | 17 | 15 | 12 | 6 847 | 819 515 |
| 60 | 0 | 0 | 0 | | |

The medians are over the circuits that were built, so they fall where large ones drop out.
A walk needs no more here than under its own rule, since every past there is still one here.
It can have more pasts (45 against 1 for one 30-move walk) or fewer (1 against 7 for one of
40), where one small past lies inside all the others.

## How deep

30 random walks at each length, every open move equally likely, each given 10 seconds
([`proof_depth.mojo`](../../experiments/proof_depth.mojo), one machine, 2026-12-29). The
middle columns count walks that reached each stage.

| Moves | Median graphs | Median events in one past | Walked | One past | All pasts | with more than one | most pasts |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 20 | 10 | 28 | 30 | 30 | 30 | 5 | 618 |
| 30 | 14 | 50 | 30 | 30 | 26 | 9 | 85 744 |
| 40 | 17 | 76 | 30 | 30 | 20 | 9 | 36 208 |
| 60 | 25 | 125 | 23 | 21 | 14 | 9 | 119 408 |

The medians are over the walks that reached that stage. What stops a walk is one search: paths
of an exact length without repeats. The walker does it to find where it can go, and the circuit
does it again to find every way an event could have happened.

## Ideas to try

None of these is built or tested here.

| Idea | What it could speed up | Source |
| --- | --- | --- |
| Merge path states that have the same futures, forgetting vertices that can no longer matter (frontier-based search, Knuth's Simpath) | the circuit, whose states remember every vertex passed; the walker's negative searches | [Sugaya and others](https://proceedings.mlr.press/v73/teruji-sugaya17a.html) |
| One sweep of the paths of a graph for all its nodes at once | the circuit, which searches from the root again for each node an edge leaves | |
| [Color coding](https://www.tau.ac.il/~nogaa/PDFS/colpr.pdf) (Alon, Yuster, Zwick): find a path of length d in time exponential in d, not in the graph | finding paths, at random or derandomised. It cannot show cheaply that none exists | the paper |
| Past cones as sparse sets or dominator trees, in place of one bit per event | the cones, whose memory grows as atoms times events | [AND/OR graph slides](https://ai.dmi.unibas.ch/_files/teaching/hs20/po/slides/po-c03.pdf) |
| In the lattice, build a node's clauses only until one is absorbed, or start from a shortest path read off the labels | the lattice circuit, most of which no smallest past uses | |
| [Linear-time Horn satisfiability](https://en.wikipedia.org/wiki/Horn-satisfiability) (Dowling, Gallier): a counter per clause | the passes that check what a set can still do | |
| Keep one circuit as the walk grows, adding only the new move's clauses | pasts after every move, which fits the asynchronous property: the next level starts before this one ends | |
| SAT solvers on the clauses, as for Datalog why-provenance | listing pasts when the diagram is too large. Ruled out here unless written in Mojo | [Calautti and others](https://arxiv.org/abs/2303.12773) |

**What to expect in general.** For Horn programs as a whole, counting the minimal proofs is
#P-complete, and whether they can be listed in time polynomial in input plus output is open:
it is at least as hard as listing minimal transversals of a hypergraph
([Peñaloza and Sertkaya](https://iccl.inf.tu-dresden.de/w/images/4/4f/PeSe09.pdf)). Whether
the programs of this rule are any easier is not known.
