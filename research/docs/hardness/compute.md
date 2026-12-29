# Can a choice of roots compute?

2026-12-29. Question 4 of the [plan](../plan.md). **Answer so far: not near the root, if each
next root is the origin or its stay leaf and what is read there is first-order or only grows
with the graph. There the history is stored and never processed beyond what a finite automaton
does. Far from the root, and for other roots, it is open.**

## 1. What would count

The only input is the choice of roots. The rule does the rest, so "the roots compute" can
only mean that **reading something off the graph answers a question that writing the roots
down did not**. In the usual terms of a [reduction](https://en.wikipedia.org/wiki/Reduction_(complexity)):

> A family of histories and an **observable** O *compute* a problem A if an **encoder** e,
> much weaker than A, turns each instance x into a finite history e(x) with x ∈ A exactly
> when O holds of its last graph.

Three conditions keep it from being empty.

- **The encoder is weaker than the problem** (say log-space for a P-complete problem).
  Otherwise it solves x and writes down one of two histories.
- **O is a property of the rooted graph, or a query "is this word a node?"** It may not
  read the history off the names: a [label](../rule/notation.md) is already a running sum
  of root depths, so reading it would count the naming as computing.
- **O is weak and fixed before the problem**, or O solves x itself. Along 0^ω the ball of
  radius 2 has k(k+1)/2 − 1 nodes (section 3), so "|B_2(G_k)| is such a number for some k
  in S" would "compute" any set S of numbers, with the encoder writing zeros. A node query,
  a [first-order](https://en.wikipedia.org/wiki/First-order_logic) sentence, or a property
  that only grows with the graph will not do this.

[Universality](https://en.wikipedia.org/wiki/Universal_Turing_machine) is the unbounded
version: a computable endless history per machine, and O holds of some G_k exactly when the
machine halts. A bounded machine is the finite version above, with A = circuit values, say.

```mermaid
flowchart LR
  x["instance x"] -->|"encoder e<br/>(weak)"| r["roots r_1 … r_(k−1)"]
  r -->|"the rule, k steps"| G["(G_k, r_k)"]
  G -->|"observable O"| a["x ∈ A ?"]
```

## 2. The setting

Take a word w ∈ {0,1}^(k−1): each next root is the origin (0) or its stay leaf (1), as in
[structure](../rule/structure.md). Put a = 0w, so a_i is the depth of the i-th root in G_i.
For a node x of G_k (a depth word x_1 … x_k) let **e_i(x)** be the distance in G_i from the
root to the image of x. B_R(G_k) is the ball of radius R about the root.

**Lemma** (by hand). e_i = x_i + a_i, except that e_i = 0 when the image is the root. And
The image is the
root exactly when x_1 … x_i = a_1 … a_i; x_i = a_i alone does not say it. And
e_i ≤ e_(i+1) − a_(i+1) whenever e_(i+1) > 0: **going back through a history, a node only gets
closer to the root**, by at least one at each leaf step.

*Proof.* A depth is a distance from the origin, and the stay leaf is one edge from it.
Projecting a shortest walk from the origin of G_(i+1) to the image of x gives a walk in G_i
from r_i, so e_i ≤ x_(i+1), which is e_(i+1) − a_(i+1). ∎

**So a node near the root is a few positions in the history.** 0 = e_1 ≤ e_2 ≤ … ≤ e_k ≤ R,
and these with w give x. Hence

> |B_R(G_k)| ≤ C(k−1+R, R),

polynomial in k, while |G_k| is doubly exponential.

## 3. Repeating a letter only adds

**Theorem 1** (Lean: `stutter`, `stutter_ball` in
[`Stutter.lean`](../../lean/Unfolding/Stutter.lean)). *One more origin step anywhere in w gives
a graph that contains the old one, root to root.*

*Proof.* The copy v ↦ (v, dist v) embeds X in the next graph, root to origin, and a step
keeps root-keeping embeddings. Apply the copy where the 0 is inserted, and carry it through
the rest of the word. ∎

In words: a node keeps its letters and gets one more, e_i, after column i. Edges go along.

![Every node within distance 2 of the origin repeats one of four words](../../figures/compute/seeds.svg)

**Along 0^ω, within distance 2** (by hand, matching the figure): the nodes are the words
0…0 1…1 2…2, except 00…0 2…2 with a single 0. They are the repeats of 0, 01, 002 and 012,
and |B_2(G_k)| = k(k+1)/2 − 1 from k = 2. *Proof.* The letters are the e_i, so they never fall,
and G2 has nothing at distance 2; that allows k(k+1)/2 − 1 words. One step keeps the ball, and adds the new
stay leaf, one pendant (u, 2) under each of the k−1 neighbours u of the root, and from the
second graph on the node (root, 2). So |B_2(G_(k+1))| = |B_2(G_k)| + k + 1. ∎

## 4. So near the root it is a finite automaton

**Theorem 2** (by hand). *Fix R. The pairs (w, x) with x a node of G(w) within distance R of
the root, written letter by letter side by side, form a
[star-free](https://en.wikipedia.org/wiki/Star-free_language) language.*

*Proof.* By [forgetting](../rule/structure.md) (Lean, `forgets_seed`) only the part of w from
its R-th last 1 matters. In that part write column i as (a_i, e_i). It is (0, e_(i−1)), a repeat,
except where e rises (at most R places) or a_i = 1 (R places). Between those are runs of one column. So
there are finitely many shapes, each with a bounded list of run lengths, and by Theorem 1 the
set of accepted lengths is closed upwards. By
[Dickson's lemma](https://en.wikipedia.org/wiki/Dickson%27s_lemma) it has finitely many
minimal elements: it is a finite set of thresholds "this run is at least c". ∎

This is the argument of [well-structured systems](https://en.wikipedia.org/wiki/Well-structured_transition_system):
a monotone step over a well-quasi-order.

**Theorem 3** (by hand). *Fix R and a property P of finite rooted graphs that root-keeping
embeddings preserve, such as "contains H". Then {w : B_R(G(w)) has P} is star-free.* The same
proof, with the run lengths of w. Boolean combinations follow.

**Theorem 4** (by hand). *Fix R and a first-order sentence φ about rooted graphs. Then
{w : B_R(G(w)) satisfies φ} is star-free.*

*Proof.* A node is fixed by e, so by the R positions of w where e first reaches 1, …, R
(some may be missing). Theorem 1 keeps edges too, so the argument of Theorem 2, on columns
(a_i, e_i(x), e_i(y)), shows that "x, y is an edge" is star-free, like "x is a node".
Star-free is [first-order over words](https://en.wikipedia.org/wiki/Star-free_language)
(McNaughton, Papert). So the ball is a first-order
[interpretation](https://en.wikipedia.org/wiki/Interpretation_(model_theory)) in w, and φ
becomes a first-order sentence about w. ∎

Theorem 4 covers properties such as degrees that are lost when the graph grows.

**Consequences.**

- **A shortcut near the root.** Membership within distance R takes time linear in k with
  constant memory. Dickson's lemma shows the automaton exists but not how to find it. Without
  it, building the balls one after another takes time (k+R)^(O(R²)), polynomial in k.
- **No counting.** The observables of Theorems 2 to 4 cannot tell an even number of steps
  from an odd one. The size of the ball can (section 1), and is not one of them.
- **Nothing is computed by them.** Star-free languages are in
  [AC⁰](https://en.wikipedia.org/wiki/AC0). With an AC⁰ encoder they cannot decide parity
  (Furst, Saxe, Sipser); with a log-space encoder they are not P-hard unless L = P.
- **A simulation must look far out.** With node queries at distance R, cost (k+R)^(O(R²))
  rules out NP-hardness for polylogarithmic R unless NP is in quasi-polynomial time. Under
  the [exponential time hypothesis](https://en.wikipedia.org/wiki/Exponential_time_hypothesis),
  an encoder from 3SAT on n variables with k polynomial in n needs R = Ω(√(n / log n)).

```mermaid
flowchart TD
  q{"where is it read?"} -->|"within a fixed distance"| a["a finite automaton<br/>(Theorems 2 to 4)"]
  q -->|"distance polylog in k"| b["quasi-polynomial time"]
  q -->|"far: longest walks"| c["open: the only place left"]
```

## 5. Seeds, computed

A node can be had from a shorter history in two ways: by forgetting (drop the part before
the R-th last 1) or by deleting a repeated column (Theorem 1). A **seed** is a node that
neither way reduces. So a seed's word has at most R ones. Over all such words
([`check_shallow.mojo`](../../mojo/check_shallow.mojo)):

| R | words checked to length | longest seed history |
| --- | --- | --- |
| 1 | 12 | 2 |
| 2 | 12 | 4 |
| 3 | 11 | 6 |
| 4 | 11 | 8 |

A second program, written apart from this one (2026-12-29), found the same four lengths for
words to length 13, 13, 12 and 11, and the same lengths for edges.

**Conjecture:** every seed comes from a word of length at most 2R, that is, has no column to
spare. Forgetting is needed: the root of G(1…1) has no repeated column at any length. It would give the automaton effectively. It is not true that any repeated column can be
dropped: 002 needs both its 0s.

Along 0^ω alone, to k = 12 (computed, R ≤ 5; only R ≤ 2 is proved):

| R | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| seeds found | 2 | 4 | 7 | 18 | 39 |

The same program counts these, and checks that the balls are those of the built graphs to G5, the lemma, the
node bound, and Theorem 1 on every node and edge.

## 6. What is left

| Open | What is known |
| --- | --- |
| queries far from the root | building the graph one step from an arbitrary G is NP-hard ([`shortcut.md`](shortcut.md)); no gadget inside a history |
| deeper roots | an inserted origin step still only adds (same proof, later roots carried along), but the letters are unbounded, so no well-quasi-order |
| properties neither first-order nor preserved by embeddings, such as the parity of the ball's size | they can read k; which bounded ones are weak enough to count |
| universality | nothing; it needs observables at unbounded distance |

**Reading of this** (interpretation). Near its root an unfolding is a memory: it records the
history, and by Theorem 1 never rewrites it. Computing needs state that can be undone, and if
there is any, it is out where the long walks are.
