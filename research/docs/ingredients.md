# What explosive growth needs

2026-12-26. Task C, and part of task F, of the [plan](plan.md). This tests the table of
its section 0 and asks what the four ingredients are.

**The pause only starts things. A memory, a meeting and a way back keep them going**, and
for the memory and the way back much less than the current rule asks is enough.

| Change | What happens | How it is known |
| --- | --- | --- |
| no pause, from one vertex | nothing | proved (by hand, one line) |
| no pause, from one edge | still doubly exponential, in every history | computer-checked start, then the lemmas of [`rooted-growth.md`](rooted-growth.md) by hand |
| no memory | G_k infinite from k = 2, nodes are the words 0 = d₁ ≤ … ≤ d_k | by hand; ball bound in Lean |
| no meeting | every G_k is a tree with (3^(k−1) + 1)/2 nodes, in every history | Lean |
| no way back | every step at most doubles, in every history | Lean; binomial trees by hand |
| a longer memory (any prefix-closed walk set containing all paths) | at least doubly exponential | Lean |
| way back on only some steps | set by the number m of those steps: log₂\|G_k\| between 2^(m−518) and k·2^m | lower bound Lean, upper bound by hand |

"Lean" means checked in [`../lean/Unfolding/`](../lean/Unfolding/) without `sorry` or
`native_decide`.

## 1. One criterion

The proof of Theorem D never looks at how a walk stops. It only needs each graph to
contain the unfolding of the one before. Call a graph **good** if it is connected, its
edges are two-way and two-coloured.

**Theorem E.** Let H₁, H₂, … be good graphs with H_(m+1) ⊇ U(H_m, r_m) for some root
r_m of H_m. Then H_(519+j) contains L(80x, 16x), x = 2^(2^j). (`theorem_E`)

```mermaid
flowchart LR
  A["H_m ⊇ X"] -->|"one lemma, any root"| B["U(H_m, r_m) ⊇ Y"]
  B -->|"inclusion"| C["H_(m+1) ⊇ Y"]
  C -->|"next lemma"| D["…"]
```

The lemmas are the ones of Theorem D: binomial trees, then a doubled tree, then a lattice,
then squaring. Each is about an arbitrary good graph, so whatever else H_(m+1) holds does
no harm.

### 1.1 Any longer memory

A **memory** says which walks may go on. Ask that it admits every self-avoiding path, and
that a walk it admits was admitted one step earlier. Merge by (end, length) as before.
Then every history is covered by Theorem E (`Remembered.grows`): G_(519+j) contains
L(80x, 16x). Examples are "no vertex more than m times", under either reading of a stay
(`visits`, `visitsMoving`), "no edge twice", and no memory at all.

![G3 inside the full lattice, with the edges each memory cuts](../figures/ingredients/memory.svg)

If admitted walks have at most λ steps then λ + 1 ≤ |U(G, r)| ≤ |G| (λ + 2)
(`size_le_of_bounded` for the upper bound; the lower one counts depths along a longest
walk). With at most m visits λ < m|G|, so the growth is doubly exponential, no faster.

How long walks must be is settled in [`cuts.md`](cuts.md): any fixed power of the size is
enough, with a large enough constant, and less than every power is not. Something is needed: if walks are cut after c steps, each step multiplies the size by at
most c + 2, so the growth is at most exponential.

### 1.2 Forgetting the arrows only sometimes

Let each step either forget the arrows (walks go both ways, about any root) or keep them
(walks follow birth direction, about the origin). Let m be the number of forgetting steps
before G_k.

A keeping step leaves a copy of the old graph inside the new one, each vertex at its own
depth. So only forgetting steps advance the index in Theorem E, and keeping steps are
"anything else H_(m+1) holds" (`Scheduled`, `theorem_F`):

**2^(m−518) ≤ log₂|G_k| ≤ k·2^m** (the lower bound for m ≥ 518).

For the upper bound let x = log₂|G_k|. A forgetting step gives at most 2x + 1, since
|U(G, r)| ≤ |G| (|G| + 1), and a keeping step at most x + 1 (`kept_at_most_doubles`).

So growth is doubly exponential in k exactly when m grows linearly in k, for example
when the arrows are forgotten every hundredth step: there is **no threshold fraction**.
With m = √k it is still 2^(2^Θ(√k)). With finitely many forgetting steps it is at most
exponential. When m tends to infinity more slowly than log k, these bounds do not decide
whether the growth is faster than exponential.

![log2 of the size against k for four schedules](../figures/ingredients/schedules.svg)

The lower bound needs keeping steps about the origin: about another root a keeping step
sees only what lies below it, and the graph can shrink. Keeping a fraction of the arrows
*within* one step is a different question, and open.

## 2. No pause

From one vertex nothing happens. From one edge, without stays, the sizes along the origin
history are 2, 3, 5, 8, 18, 91.

**Every history from one edge is doubly exponential**: G_(10+j) contains L(64x, 32x),
x = 2^(2^j).

```mermaid
flowchart LR
  E["one edge"] -->|"every choice of roots<br/>(computer)"| A["L(8, 4) by G7"]
  A --> B["L(12, 8) in G8"]
  B --> C["L(40, 24) in G9"]
  C --> D["L(128, 64) in G10"]
  D -->|"squaring lemma"| F["L(64x, 32x), x = 2^(2^j)"]
```

The first arrow is [`../experiments/no_pause.mojo`](../experiments/no_pause.mojo): it
follows every history until it has the lattice (22540 pairs of graph and root). Later
graphs keep it, since without stays U(G, r) still contains a connected G. The other steps
are facts B to D and Lemma 2 of [`rooted-growth.md`](rooted-growth.md), none of which uses
a stay. So the pause is needed only to get off a single point. This is not in Lean, and it
is checked for this seed and this memory only.

## 3. The tame cases

**No meeting** (`unmerged_tree_size`). Without merging a node is a walk. In a tree the walks
from r are its n paths, n stays and n − 1 steps back, so |G_(k+1)| = 3|G_k| − 1, and the
walks form a tree again.

```mermaid
flowchart LR
  subgraph T["tree G"]
    r((r)) --- v((v))
  end
  subgraph W["walks from r: 3·2 − 1 = 5"]
    a(("r")) --- b(("r r"))
    a --- c(("r v"))
    c --- d(("r v v"))
    c --- e(("r v r"))
  end
  T --> W
```

**No memory** (`forever_wait`). A walk can always wait, so (v, d) is a node exactly when
d ≥ dist(r, v).

**No way back** (`kept_at_most_doubles`, `theorem_A`). After any unfolding every arrow goes
one level down, so from any root each vertex has one length and at most two nodes. By hand:
every G_k is a binomial tree, since what lies below a node of a binomial tree is a binomial
tree, and a step adds a leaf under each of its vertices.

### A correction

Section 0.1 of the plan said that without memory a ball of radius R in G_k has at most
(R+1)^(k−1) nodes, whatever the roots. That holds along the origin history but not in
general. Take r = (10, 20) in G3, far from its sides: the ball of radius 5 about the origin
of U(G3, r) has 256 nodes, more than 6³ = 216
([`../mojo/draw_ingredients.mojo`](../mojo/draw_ingredients.mojo)). The right bound is
**(2R+1)^(k−1)** (`Remembered.balls`): over each vertex of a ball in G lie at most 2R+1
depths.

That bound holds **under every memory, the current rule included**. So G_k always looks
(k−1)-dimensional up close. It is large only because it is wide:
|G_k| ≤ (2·diameter + 1)^(k−1). A memory is what decides the diameter.

## 4. What the four are

A merged graph U(G, r) has one node for each vertex and each length at which it is
reached. So its size is the sum, over vertices, of the number of lengths.

| Ingredient | What it does to that sum | Without it |
| --- | --- | --- |
| pause | gives a lone vertex something to do | the sum stays 1 |
| memory | makes walks end, so the sum is finite; longer is as good | infinitely many lengths |
| meeting | keeps vertices few and joined in cycles | the graph is a tree, whose paths are short |
| way back | gives a vertex many lengths | one length per vertex |

```mermaid
flowchart LR
  M["meeting: cycles"] --> W["way back: walked either way"]
  W --> L["many lengths per vertex"]
  L --> M
  P["memory: walks end"] -.->|"keeps it finite"| L
```

**How general this is.** Theorem E is a sufficient condition for explosion, not a necessary
one. It says nothing about:

- merging rules other than (end, length): finer ones than "none" and coarser ones;
- memories that forbid some self-avoiding paths, except cuts by length
  ([`cuts.md`](cuts.md));
- forgetting only part of the arrows within a step;
- no pause with another memory or another seed.

## Reproduce

From `research/`: `mojo run -I experiments experiments/no_pause.mojo` (a few minutes),
`mojo run experiments/rooted_growth.mojo`,
`mojo run -I mojo -I experiments mojo/draw_ingredients.mojo`, and `lake build` in `lean/`.
