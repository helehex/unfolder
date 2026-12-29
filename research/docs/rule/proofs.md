# Causal pasts as proofs

2026-12-29. From Max: each edge crossed in the current graph adds a rule that walks can use
to build the next one. Those rules form a logic program, and a causal past of a walk
([causal](causal.md), "Minimal enablings") is a proof of it.

| Result | How known |
| --- | --- |
| An event is in every causal past exactly when some move cannot be derived without it | Lean: `avoidable_iff` in [`Horn.lean`](../../lean/Unfolding/Horn.lean) |
| The pasts found this way are those of the library that builds every graph | checked, every walk to `G5`, and the counts of walks with two to `G6` |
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
| which events are in **every** past (must) | derive the moves without each event of one past | one derivation per event |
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
unions, both keeping only the smallest) is exactly the family of causal pasts. Because the
program has no cycles, one bottom-up pass computes it.

The family is kept as a [zero-suppressed decision diagram](https://en.wikipedia.org/wiki/Zero-suppressed_decision_diagram)
([`zdd.mojo`](../../mojo/unfolding/zdd.mojo)): shared parts are stored once, and the pasts are
counted without being listed. Two things keep it small:

1. **Must events first.** They are in every past, so they are constants, not variables. Only
   what the pasts choose between is stored. When one past holds only must events, it is the
   only one and the diagram is empty.
2. **Absorption.** An event with a clause made of must events costs nothing more, and its
   other clauses are never looked at.

The first is what makes it work: with only the cheaply forced events as constants (those
with a single clause), a 20-move walk ran past 4 000 000 nodes. With the must events it takes
4368. Its 595 pasts were listed one at a time in about 9 s before, and are counted in under
half a second.

## How deep

30 random walks at each length, every open move equally likely, each given 10 seconds
([`proof_depth.mojo`](../../experiments/proof_depth.mojo), one machine, 2026-12-29). The
middle columns count walks that reached each stage.

| Moves | Median graphs | Median events in one past | Walked | One past | Must events | All pasts | with more than one | most pasts |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 20 | 10 | 28 | 30 | 30 | 30 | 30 | 5 | 618 |
| 30 | 14 | 50 | 30 | 30 | 28 | 26 | 9 | 85 744 |
| 40 | 17 | 76 | 30 | 30 | 22 | 19 | 8 | 36 208 |
| 60 | 25 | 125 | 23 | 21 | 15 | 13 | 8 | 119 408 |

The medians are over the walks that reached that stage. Three things now stop a walk, all of
them one search: a path of an exact length without repeats. The walker does it to find where
it can go, and the must events and the circuit's clauses do it again.

## Ideas to try

None of these is built or tested here.

| Idea | What it could speed up | Source |
| --- | --- | --- |
| A diagram of all paths of one length (Knuth's Simpath, frontier-based search) in place of listing them | the clauses of an event; the walker's negative searches | [Sugaya and others](https://proceedings.mlr.press/v73/teruji-sugaya17a.html) |
| [Color coding](https://www.tau.ac.il/~nogaa/PDFS/colpr.pdf) (Alon, Yuster, Zwick): find a path of length d in time exponential in d, not in the graph | finding paths, at random or derandomised. It cannot show cheaply that none exists | the paper |
| Must events as **forced nodes** of the and/or graph, or **landmarks** in planning: a fixpoint, linear in the circuit | the must events, without one derivation each. It needs the whole circuit, and misses nothing only where proofs have no cycles, as here | [AND/OR graph slides](https://ai.dmi.unibas.ch/_files/teaching/hs20/po/slides/po-c03.pdf) |
| [Linear-time Horn satisfiability](https://en.wikipedia.org/wiki/Horn-satisfiability) (Dowling, Gallier): a counter per clause | the passes that check what a set can still do | |
| Keep one circuit as the walk grows, adding only the new move's clauses | pasts after every move, which fits the asynchronous property: the next level starts before this one ends | |
| SAT solvers on the clauses, as for Datalog why-provenance | listing pasts when the diagram is too large. Ruled out here unless written in Mojo | [Calautti and others](https://arxiv.org/abs/2303.12773) |

**What to expect in general.** For Horn programs as a whole, counting the minimal proofs is
#P-complete, and whether they can be listed in time polynomial in input plus output is open:
it is at least as hard as listing minimal transversals of a hypergraph
([Peñaloza and Sertkaya](https://iccl.inf.tu-dresden.de/w/images/4/4f/PeSe09.pdf)). Whether
the programs of this rule are any easier is not known.
