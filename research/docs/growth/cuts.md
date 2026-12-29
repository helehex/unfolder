# How long must a walk be?

2026-12-26. Follows section 1.1 of [`ingredients.md`](ingredients.md).

**Walks cut at a multiple of any power b of the size still give doubly exponential growth,
at rate log₂(1 + min(b, 1)), if the constant is large enough. Walks cut below every power
do not.** For a small constant the question is open.

The rule: a walk goes on only while it is self-avoiding **and** has at most c(G) steps.
Merge, forget arrows and root at the origin as before. Write G_k for this history,
N_k = |G_k| and c_k = c(G_k).

| Cut c(G) | Growth of N_k | How it is known |
| --- | --- | --- |
| a constant | at most exponential | proved (Lean, `size_le_of_bounded`) |
| \|G\|^o(1), for example (log \|G\|)^100 | not doubly exponential | by hand, one line |
| ⌈C \|G\|^β⌉, β > 0, C large | log₂ log₂ N_k / k → log₂(1 + min(β, 1)) | by hand, below |
| none | rate 1, and N_(k+1) = N_k^(2 − o(1)), for every history | proved (Lean, `eventually_almost_square`) |

None of the hand proof for β < 1 is in Lean. The audit thread re-derived it on 2026-12-26,
for two directions and then for m. The walks of the step lemma are built and checked on
small boxes, and the audit built them again with separate code on boxes with sides of 80
and more.

**For β ≥ 1 none of this is needed.** A walk has at most |G| steps, so with C ≥ 2 nothing
is cut, and the uncut rule is covered in every history
([`rooted-growth.md`](rooted-growth.md), "Each step almost squares").

![Rate against the exponent of the cut](../../figures/ingredients/rate.svg)

**The upper bounds.** Each vertex has at most c_k + 2 depths, so
N_(k+1) ≤ N_k (c_k + 2). If c_k = N_k^o(1) then log N_(k+1) ≤ (1 + o(1)) log N_k, so
log log N_k = o(k). If c_k ≤ C N_k^β + 1 then log N_(k+1) ≤ (1 + β) log N_k + O(1). Also
N_(k+1) ≤ N_k (N_k + 1) whatever the cut, so the rate is never above 1. ∎

## Keep every direction

Theorem D squares a flat lattice. Its walks cross the whole lattice, which a short walk
cannot. The way round is to keep every direction instead of two: each step adds a time
direction, and almost none of the old box is thrown away.

```mermaid
flowchart LR
  B["box in G_k<br/>volume V"] --> S["a quarter of it<br/>volume V/4"]
  S --> T["S × window in G_(k+1)<br/>volume about V · W"]
  C["cut c_k ≥ C V^β"] --> T
```

If the window W is about c_k ≥ V^β, then V becomes about V^(1+β). To make the window that
long, the walk has to wander through several directions of the box.

## The box

Let B(s₁, …, s_d) be the points x with 0 ≤ x_j ≤ s_j and all x_j ≡ x₁ (mod 2), where x and
y are joined when every coordinate differs by one. All sides are even. B(M, H) is the
lattice L(M, H). Two facts:

- The distance between two points is the largest coordinate difference.
- |B(s)| ≥ s₁ ⋯ s_d / 2^(d−1).

## A long path through m directions

Lemma 1 of [`rooted-growth.md`](rooted-growth.md) makes paths in a flat lattice L(M, H).
Apply it again along its own output.

![A meander along a meander](../../figures/ingredients/fold.svg)

Fix a point z in the lower half of every coordinate, and m directions 1 … m with sides at
least 80, direction 1 the longest. Let q¹ go straight from z along direction 1, for
M₁ = s₁/2 steps. Given a path q of M steps in directions 1 … j−1, the pairs (q(i), z_j + y)
with i ≡ y (mod 2) are a copy of L(M, s_j/2) inside the box, because q(i ± 1) changes each
of those coordinates by one. Teeth of full depth in ⌊(M−1)/4⌋ blocks give a path of at
least M s_j / 5 steps. So after m−1 directions there is a path q of
M_(m−1) ≥ s₁ ⋯ s_(m−1) / (2·5^(m−2)) steps, and over it lies a lattice with H = s_m/2 in
which Lemma 1 gives every even length from 4n to 2nH, for any n ≤ (M_(m−1) − 1)/4.

## One step

**Step lemma.** Fix m ≥ 2 and put θ = (1 − 2^(−β))/4. Let G_k contain a box with all sides
at most θ c_k, with m sides at least 80 among which is the longest, and another side
s_e ≥ 16. Let P be the product of those m sides. Then G_(k+1) contains the box with s_e
replaced by some s_e′ ≥ s_e/4, and one more side W, the largest even number up to
min(θ c_k, P / (8·5^(m−1))).

![The walk: meander, step off, then a shortest way](../../figures/ingredients/cut.svg)

**Proof.** Take a shortest path from the origin to the box. It has length t₀ and meets the
box only at its end z. Reflect so that z is in the lower half of every coordinate.

1. **Meander.** Build q as above and take n = ⌈(W + s₁)/(2H − 4)⌉. Then 4n + 1 ≤ M_(m−1),
   and the lattice over q has paths from z of every even length ℓ from 4n to 2nH. The
   coordinates outside the m directions alternate between z_j and z_j + 1.
2. **Step off.** Go to (q(4n+1), z_m + 1), adding one to every other coordinate too. This
   column of the lattice is new.
3. **Walk.** Let the target y have y_e ≥ z_e + 2. Take a shortest path to y that stays in
   x_e ≥ z_e + 2 after its first move. It has some length D ≤ s₁. The meander has x_e
   equal to z_e or z_e + 1, so the whole walk is self-avoiding.

So y is reached with every length t₀ + ℓ + 1 + D of its parity. All targets share the
window from t₀ + 4n + 1 + s₁ to t₀ + 2nH + 1, which is at least W wide.

**The walks are short enough.** Depths in G_k are at most c_(k−1) + 1, so
t₀ ≤ c_(k−1) + 1 ≤ 2^(−β) c_k + 2 (see below). The longest walk used is
t₀ + 4n + 1 + s₁ + W, and 4n ≤ (W + s₁)/19 + 4, so it is at most
2^(−β) c_k + 7 + 3θ c_k ≤ c_k.

The targets form a box S with side s_e′ ≥ s_e/4 in direction e. Each of its points has
every length in the window, so U(G_k) contains S with a time direction of side W, as in
Lemma 0. ∎

**Sizes at least double.** Take C large. Suppose N_k ≥ 2N_(k−1). Then
c_k ≥ 2^β (c_(k−1) − 1) ≥ c_(k−1) + 1. So the shortest path to every vertex of G_k is
short enough to be walked, and with the stays N_(k+1) ≥ 2N_k. ∎

[`../experiments/cut_gadget.mojo`](../../experiments/cut_gadget.mojo) builds and checks the
walks of steps 1 to 3 for m = 2 on a box 18×8×8 (71450 paths), m = 3 on 20×8×6×6 (291840)
and m = 4 on 20×8×6×4×6 (343440).

## The theorem

It is enough to take β ≤ 1: a larger cut gives a larger graph at every step, so for β > 1
the rate is at least the rate at 1, and it is never above 1.

**Choose m.** Let φ_m be the positive root of x^m = x^(m−1) + ⋯ + 1, the growth ratio of
the m-step Fibonacci numbers: φ₂ = 1.618, φ₃ = 1.839, φ₄ = 1.928, rising to 2. Take any
ρ < 1 + β and then m with ρ < φ_m. For β ≤ 0.618 two directions are enough.

**Start.** Choose C so large, depending on β only, that nothing is cut until the lattices
of Theorem D are large. One more step gives a three-dimensional box (the same walk, with a
sheet of targets). Then apply the step lemma with two directions. This alone makes the
sides grow without bound, at a rate above 1. So for any m, go on until the sides are as
large as the induction below needs, and only then use m directions. The constant C never
depends on m.

**Induction.** Let w_k = log₂ of the new side made at step k. Make m + 1 more long sides, and then
let the m newest be the directions and shorten the (m+1)th newest. The new side is always
the longest, since it is at least twice the one before or as long as the cut allows. The lemma gives, for a constant K depending on m and β,

- w_k ≥ min(β L_k, w_(k−1) + ⋯ + w_(k−m)) − K, since c_k ≥ C N_k^β;
- L_(k+1) ≥ L_k + w_k − 3, where L_k = Σ_j log₂(s_j/2) over the sides of the box, so that L_k ≤ log₂ N_k.

Then w_k ≥ A ρ^k for a suitable A. For the second term of the minimum this is
ρ^(−1) + ⋯ + ρ^(−m) > 1, which says ρ < φ_m. For the first, L_k ≥ Σ_(j<k) (w_j − 3), which
is about A ρ^k / (ρ − 1), and β/(ρ − 1) > 1. The base cases are the last steps with two directions, and by
taking enough of those their w are as large as needed. So log₂ log₂ N_k / k is eventually at least log₂ ρ. ∎

## What is open

- A small constant C. The start needs C so large that nothing is cut until the box exists,
  and the induction needs c_k ≥ c_(k−1) + 1. Neither is shown for, say, C = 1/100 and β
  small.
- Histories with other roots. The proof uses that the box is within c_(k−1) + 1 of the root.
- How large C must be. Here it is astronomically large, because it waits for Theorem D.
- Cuts between every power and every |G|^o(1), where β depends on k. Here m would have to
  be chosen per step, and the constant K grows with m.
