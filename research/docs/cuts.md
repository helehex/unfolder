# How long must a walk be?

2026-12-26. Follows section 1.1 of [`ingredients.md`](ingredients.md).

**For every power of the size there is a constant such that walks cut at that multiple of
the power still give doubly exponential growth. Walks cut below every power do not.** For a
small constant the question is open.

The rule: a walk goes on only while it is self-avoiding **and** has at most c(G) steps.
Merge, forget arrows and root at the origin as before. Write G_k for this history,
N_k = |G_k| and c_k = c(G_k).

| Cut c(G) | Growth of N_k | How it is known |
| --- | --- | --- |
| a constant | at most exponential | proved (Lean, `size_le_of_bounded`) |
| \|G\|^o(1), for example (log \|G\|)^100 | not doubly exponential | by hand, one line |
| ⌈C \|G\|^β⌉, 0 < β ≤ 0.618, C large | log₂ log₂ N_k / k → log₂(1 + β) | by hand, below |
| the same, 0.618 < β ≤ 1 | doubly exponential, rate between log₂ 1.618 and log₂(1 + β) | by hand |
| none | rate 1 | [`rooted-growth.md`](rooted-growth.md) |

None of the hand proof is in Lean. The audit thread re-derived it independently on 2026-12-26
and found it sound for C large. The paths of its one new step are checked on small boxes.

![Rate against the exponent of the cut](../figures/ingredients/rate.svg)

**The upper bounds.** Each vertex has at most c_k + 2 depths, so
N_(k+1) ≤ N_k (c_k + 2). If c_k = N_k^o(1) then log N_(k+1) ≤ (1 + o(1)) log N_k, so
log log N_k = o(k). If c_k ≤ C N_k^β + 1 then log N_(k+1) ≤ (1 + β) log N_k + O(1). ∎

## Why two dimensions are not enough

Theorem D squares a flat lattice. Its walks cross the whole lattice, which a short walk
cannot. The way round is to keep every direction instead of two: each step adds a time
direction, and almost none of the old box is thrown away.

```mermaid
flowchart LR
  B["box in G_k<br/>volume V"] --> S["a quarter of it<br/>volume V/4"]
  S --> T["S × window in G_(k+1)<br/>volume about V · W"]
  C["cut c_k ≥ C V^β"] --> T
```

If the window W is about c_k ≥ V^β, then V becomes about V^(1+β).

## The box, and one step

Let B(s₁, …, s_d) be the points x with 0 ≤ x_j ≤ s_j and all x_j ≡ x₁ (mod 2), where x and
y are joined when every coordinate differs by one. All sides are even. B(M, H) is the
lattice L(M, H). Two facts:

- The distance between two points is the largest coordinate difference.
- |B(s)| ≥ s₁ ⋯ s_d / 2^(d−1).

**Step lemma.** Put θ = (1 − 2^(−β))/4. Let G_k contain a box with all sides at most θ c_k,
with sides s_a ≥ s_b ≥ 80 where s_a is the largest, and another side s_e ≥ 16. Then
G_(k+1) contains the box with s_e replaced by some s_e′ ≥ s_e/4, and one more side W, the
largest even number up to min(θ c_k, s_a s_b / 64).

![The walk: meander, step off, then a shortest way](../figures/ingredients/cut.svg)

**Proof.** Take a shortest path from the origin to the box. It has length t₀ and meets the
box only at its end z. Reflect so that z is in the lower half of every coordinate.

1. **Meander.** In the plane of axes a, b, Lemma 1 of
   [`rooted-growth.md`](rooted-growth.md) gives paths from z of every even length ℓ from 4n
   to 2nH, with n = ⌊s_a/16⌋ and H = s_b/2. The other coordinates alternate between z_j
   and z_j + 1.
2. **Step off.** Add one to every coordinate. The column is new.
3. **Walk.** Let the target y have y_e ≥ z_e + 2. Take a shortest path to y that stays in
   x_e ≥ z_e + 2 after its first move. It has some length m ≤ s_a. The meander has x_e
   equal to z_e or z_e + 1, so the whole walk is self-avoiding.

So y is reached with every length t₀ + ℓ + 1 + m of its parity. All targets share the
window from t₀ + 4n + 1 + s_a to t₀ + 2nH + 1, and 2nH − 4n − s_a ≥ s_a s_b / 64.

**The walks are short enough.** Depths in G_k are at most c_(k−1) + 1, so
t₀ ≤ c_(k−1) + 1 ≤ 2^(−β) c_k + 2 (see below). The longest walk used is
t₀ + 4n + 1 + s_a + W, at most 2^(−β) c_k + 3 + 3θ c_k ≤ c_k.

The targets form a box S with side s_e′ ≥ s_e/4 in direction e. Each of its points has
every length in the window, so U(G_k) contains S with a time direction of side W, as in
Lemma 0. ∎

**Sizes at least double.** Take C large. Suppose N_k ≥ 2N_(k−1). Then
c_k ≥ 2^β (c_(k−1) − 1) ≥ c_(k−1) + 1. So the shortest path to every vertex of G_k is
short enough to be walked, and with the stays N_(k+1) ≥ 2N_k. ∎

[`../experiments/cut_gadget.mojo`](../experiments/cut_gadget.mojo) builds and checks the
walks of steps 1 to 3 on boxes 18×8×8 (71450 paths) and 10×8×6×6 (61560 paths).

## The theorem

**Start.** Choose C so large that nothing is cut for as many steps as wanted. Those graphs
are the usual ones, so by Theorem D they contain large lattices. One more step gives a
three-dimensional box (the same walk, with a sheet of targets), and the step lemma then
applies, taking a and b to be the two newest directions and e the third newest. Each
direction is shortened only once.

**Induction.** Let w_k = log₂ of the new side made at step k. The sides only grow, so the
two newest are the largest. The lemma gives, for a constant K,

- w_k ≥ min(β L_k, w_(k−1) + w_(k−2)) − K, since c_k ≥ C N_k^β;
- L_(k+1) ≥ L_k + w_k − 3, where L_k = Σ_j log₂(s_j/2) over the sides of the box, so that L_k ≤ log₂ N_k.

Let ρ < min(1 + β, 1.618). Then w_k ≥ A ρ^k for a suitable A. For the second term of the
minimum this is ρ² < ρ + 1. For the first, L_k ≥ Σ_(j<k) (w_j − 3), which is about
A ρ^k / (ρ − 1), and β/(ρ − 1) > 1. The base cases are the uncut steps, where the w grow
like Fibonacci numbers. So log₂ log₂ N_k / k is eventually at least log₂ ρ. ∎

## What is open

- A small constant C. The start needs C so large that nothing is cut until the box exists,
  and the induction needs c_k ≥ c_(k−1) + 1. Neither is shown for, say, C = 1/100 and β
  small.
- The rate for 0.618 < β < 1. It should be log₂(1 + β): a meander through more directions
  would replace 1.618 by numbers approaching 2, but that needs a longer version of Lemma 1.
- Histories with other roots. The proof uses that the box is within c_(k−1) + 1 of the root.
- How large C must be. Here it is astronomically large, because it waits for Theorem D.
- Cuts between every power and every |G|^o(1), where β depends on k.
