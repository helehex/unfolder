# Unfolding an edge without stays

2026-12-26. Drop "w is u" from the definition and start from one edge:

> **U'(G, r)**: ud — w(d+1), for every d ∈ D(u), where w is a **neighbour** of u.

Max Haughton explored this rule before and found it "a little more tame". G'_1 is one edge and
G'_(k+1) = U'(G'_k, r_k). From one vertex nothing happens.

**Answer.** It is smaller at every step, but not a tamer kind of thing: it grows doubly
exponentially too, and it can be at most about nine steps behind the rule with stays.

| Statement | How it is known |
| --- | --- |
| U(G, r) is U'(G, r) with one leaf added on each node where a path ends (G two-coloured) | proved, Lean `stay_node_is_leaf`; the converse count by hand |
| So one step has the same gaps and the same hardness under both rules | proved |
| Every history has L(80x, 16x), x = 2^(2^j), in G'_(4130+j) | **proved, all of it in Lean**: `theorem_G` |
| Every history has L(64x, 32x), x = 2^(2^j), in G'_(10+j) | computer-checked start, then by hand |
| \|G_(k−9)\| ≤ \|G'_k\| ≤ \|G_(k+1)\| for k ≥ 10 | upper bound proved; lower bound uses the computer start |
| Some history has a gap already at G'_5 (with stays: none before G6) | checked, all roots |
| The always-origin history has no locally finite limit | proved |
| Gap-free from the origin along the always-origin history follows from `Missing` | proved from that conjecture |

## 1. The two rules differ by leaves

G is two-coloured, so all path lengths to u have the parity of dist(r, u). A step to a
neighbour keeps the right parity, a stay gives the wrong one. So a stay makes the node
u(d+1), its only edge goes to ud, and nothing else reaches it.

![G, then U'(G, r), then U(G, r): the last is the middle one with a leaf on each node where a path ends](../../figures/no-stay/split.svg)

Hence U'(G, r) ⊆ U(G, r), and by monotonicity **G'_k ⊆ G_(k+1)** for corresponding roots (the
edge is G_2). The other way, a path from the origin never passes through a leaf, so the
lengths to every node of U' are the same in both graphs, and the length to a leaf is one more
than to its neighbour. Hence:

- U(G, r) is gap-free from its origin exactly when U'(G, r) is;
- the statement `Missing` of [`gaps.md`](../paths/gaps.md) is **the same statement** with
  and without stays. Dropping them makes it no easier and no harder.

A leaf attached to G still matters at the next step, so the two *histories* do differ.

## 2. A start by hand

The lemmas after the start ([`rooted-growth.md`](../growth/rooted-growth.md), Lemmas 0 to 2) never use a
stay. All that is needed is one lattice, and three unfoldings turn a long geodesic into one.

![A geodesic unfolds to a comb, and a comb unfolds to a chain of squares](../../figures/no-stay/squares.svg)

```mermaid
flowchart LR
  P["paths get longer<br/>G'k has a path of k edges"] --> F["two vertices<br/>k/2 apart"]
  F --> C["a comb"]
  C --> S["a chain of squares"]
  S --> L["L(160, 32)"]
  L -->|"Lemma 2"| D["L(80x, 16x), x = 2^(2^j)"]
```

1. **Paths get longer.** Copy the longest path into U'(G, r) by v ↦ (v, dist(r, v)). Take an
   end v of it that is not r, and a neighbour p of v nearer to r. Then (p, dist(r, v) + 1)
   is a new neighbour of the copy of v. So G'_k has a path of k edges.
2. **Two far vertices.** From any root, half of that path can be followed, so some node of
   the next graph has depth at least k/2, and depth changes by one along each edge.
3. **Comb.** From any root one of the two is at distance M ≥ k/4, with a geodesic
   h_0 = r, …, h_M. The next graph has the spine (h_i, i) and, at each i ≥ 1, the **private
   tooth** (h_(i−1), i+1).
4. **Squares.** Take any root and a shortest path to the comb. Follow the longer side of
   the spine, x_0, x_1, …, with teeth y_i, from where it came in, at length s. Then
   (x_i, s+i), (x_(i+1), s+i+1), (x_i, s+i+2), (y_i, s+i+1) is a square. From one square to
   the next takes 1 step or 3.
5. **Lattice.** Enter the chain from any root. The h-th square on has paths of every length
   h, h+2, …, 3h more than the entry, so squares 96 to 256 share 32 of them. That is
   L(160, 32), by Lemma 0.

The constant 4130 is only what this bookkeeping gives. ∎

The same five steps do not improve Theorem D's hand start (k ≥ 519) for the rule with stays.

## 3. How much tamer

| Step | G'1 | G'2 | G'3 | G'4 | G'5 | G'6 | G'7 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| nodes, always-origin history | 2 | 3 | 5 | 8 | 18 | 91 | 3318 to 3751 |
| nodes, all histories | 2 | 3 | 4 to 5 | 7 to 9 | 14 to 29 | 41 to 348 | |
| longest path from the origin | 1 | 2 | 3 | 6 | 13 | at least 84 | |
| with stays, same number of steps (G_(k+1), history 0^ω) | 2 | 5 | 12 | 59 | 1189 | 566,182 to 566,198 | |

Both rules satisfy log₂log₂|G_k| = k + O(1). For the upper bound G'_k ⊆ G_(k+1) gives
|G'_k| < 2^(2^k). For the lower one, L(64x, 32x) has more than 1024x² nodes, so
|G'_k| ≥ 2^(2^(k−9)) > |G_(k−9)|.

So the difference is one of constants. The limit of log₂|G_k| / 2^k exists for both rules,
since a step at most squares the size. Along the always-origin history it is between 0.081 and
0.093 without stays and between 0.121 and 0.146 with them, so **the two differ**, and
|G_(k−1)| < |G′_k| < |G_k| for all large k ([`growth-constant.md`](../growth/growth-constant.md)).

## 4. Gaps come earlier

Among all 4580 pairs (G'_5, root), 44 have a gap. None of the 260 earlier pairs does. With
stays every root of every G5 is gap-free.

One of the smallest examples ends at the origin of G'_5:

![H = G'4 with the ringed root unfolds to G'5, where one node is reached in 4 and 8 steps from the origin but not 6](../../figures/no-stay/gap.svg)

The path lengths from the origin to that node are 2, 4, 8, 10, 12. By section 1 the same
happens to U(H, r), with stays. Here r splits H, which is what `Missing` forbids. So the
hypothesis is needed even for graphs made by unfolding (here without stays), not only for hand-made ones.

**The always-origin history.** Its origin is always a leaf, hanging on a vertex that does not split
the graph: in U'(G, r), with r a leaf on w, the neighbours of (w,1) that are not leaves all
meet at (w,3). So `Missing` implies that the whole always-origin history is gap-free from its origin.

## 5. Limit graph and shortcut

**No locally finite limit for the obvious history.** Along the always-origin history the graphs are
nested, but the neighbour (w,1) of the origin has degree deg(w) + 1: it grows by one each
step. The limit of 01^ω with stays is built by taking a leaf on the origin as the next root
([`limit.md`](../growth/limit.md)). Without stays no such leaf ever exists, since a neighbour (x,1) of
the origin is also joined to (r,2). Whether some other history has a locally finite limit
is **open**.

**No shortcut gained.** On two-coloured graphs both rules need the same sets D(u), and finding
them is NP-hard for arbitrary G: attach a leaf v to t. Then (v, |K|) is a node of
U'(K + v, r) exactly when K has a Hamiltonian path from r to t.

## Reproduce

From `research/`:

```
mojo run -I mojo experiments/no_stay.mojo                     # sections 1, 3, 4
mojo run -I mojo -I experiments experiments/no_stay_g7.mojo   # G'7
mojo run -I experiments experiments/no_stay_start.mojo        # the start from G'10
mojo run -I mojo mojo/draw_no_stay.mojo                       # figures
cd lean && lake build                                         # theorem_G
```
