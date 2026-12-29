import Unfolding.Start
import Unfolding.Growth

/-!
**Each step almost squares the size**, in every history (`docs/growth/rooted-growth.md`).

Theorem D gives 2^(2^(k-517)) ≤ |G_k|, and one unfolding gives at most
|G| (|G| + 1) nodes. So log₂ (|G_k| + 1) / 2^k never increases and stays above a
positive bound, and only boundedly many steps can fall short of the power
2 - 1/q.
-/

namespace Unfolding
namespace Graph

/-- Every G_k is finite. -/
theorem Rooted.finite {k G} (h : Rooted k G) : ∃ N, HasSize G.V N := by
  induction h with
  | point =>
    exact ⟨1, [()], ⟨show [()].Nodup by simp, fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩
  | @step k G _ r ih =>
    obtain ⟨n, s⟩ := ih
    obtain ⟨N, s', _⟩ := unfold_size (G := G.at_ r) s
    exact ⟨N, s'⟩

/-- Steps before `n` at which the size fails to reach the power 2 - 1/q. -/
def slow (N : Nat → Nat) (q n : Nat) : Nat :=
  ((List.range n).filter fun k => decide ((N (k + 1) + 1) ^ q ≤ (N k + 1) ^ (2 * q - 1))).length

theorem slow_succ (N : Nat → Nat) (q n : Nat) :
    slow N q (n + 1) =
      slow N q n + if (N (n + 1) + 1) ^ q ≤ (N n + 1) ^ (2 * q - 1) then 1 else 0 := by
  simp only [slow, List.range_succ, List.filter_append, List.length_append]
  by_cases h : (N (n + 1) + 1) ^ q ≤ (N n + 1) ^ (2 * q - 1) <;> simp [h]

theorem slow_mono (N : Nat → Nat) (q : Nat) {m n : Nat} (h : m ≤ n) : slow N q m ≤ slow N q n := by
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih => rw [slow_succ]; omega

/-- Bernoulli's inequality, in the form used here. -/
theorem bernoulli (b F : Nat) : b ^ F * (b + F) ≤ (b + 1) ^ F * b := by
  induction F with
  | zero => simp
  | succ F ih =>
    have step : b * (b + (F + 1)) ≤ (b + F) * (b + 1) := by
      simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one, Nat.mul_comm F b]
      omega
    calc b ^ (F + 1) * (b + (F + 1))
        = b ^ F * (b * (b + (F + 1))) := by rw [Nat.pow_succ, Nat.mul_assoc]
      _ ≤ b ^ F * ((b + F) * (b + 1)) := Nat.mul_le_mul_left _ step
      _ = b ^ F * (b + F) * (b + 1) := by rw [Nat.mul_assoc]
      _ ≤ (b + 1) ^ F * b * (b + 1) := Nat.mul_le_mul_right _ ih
      _ = (b + 1) ^ (F + 1) * b := by
          rw [Nat.pow_succ, Nat.mul_assoc, Nat.mul_assoc, Nat.mul_comm b (b + 1)]

section
variable {G : Nat → Graph} {N : Nat → Nat} (start : G 0 = point)
  (next : ∀ k, ∃ r, G (k + 1) = (G k).grow r) (size : ∀ k, HasSize (G k).V (N k))
include start next

theorem rooted_history (k : Nat) : Rooted k (G k) := by
  induction k with
  | zero => rw [start]; exact .point
  | succ k ih =>
    obtain ⟨r, e⟩ := next k
    rw [e]; exact .step ih r

include size

omit start in
/-- One step at most squares: |G_{k+1}| + 1 ≤ (|G_k| + 1)². -/
theorem step_le_square (k : Nat) : N (k + 1) + 1 ≤ (N k + 1) ^ 2 := by
  obtain ⟨r, e⟩ := next k
  obtain ⟨M, s, le⟩ := unfold_size (G := (G k).at_ r) (size k)
  have s' : HasSize (G (k + 1)).V M := by rw [e]; exact s
  have : N (k + 1) = M := (size (k + 1)).unique s'
  have expand : (N k + 1) ^ 2 = N k * (N k + 1) + (N k + 1) := by
    rw [Nat.pow_two, Nat.add_mul, Nat.one_mul]
  omega

/-- The potential: every slow step costs a factor (2q - 1) / 2q. -/
theorem potential (q n : Nat) :
    (N n + 1) ^ (2 * q) ^ slow N q n ≤ 2 ^ (2 ^ n * (2 * q - 1) ^ slow N q n) := by
  induction n with
  | zero =>
    have one : HasSize (G 0).V 1 := by
      rw [start]
      exact ⟨[()], ⟨show [()].Nodup by simp, fun _ => List.mem_singleton.mpr rfl⟩, rfl⟩
    have : N 0 = 1 := (size 0).unique one
    simp [slow, this]
  | succ n ih =>
    rw [slow_succ]
    generalize hF : slow N q n = F at ih ⊢
    by_cases h : (N (n + 1) + 1) ^ q ≤ (N n + 1) ^ (2 * q - 1)
    · rw [if_pos h]
      calc (N (n + 1) + 1) ^ (2 * q) ^ (F + 1)
          = ((N (n + 1) + 1) ^ q) ^ (2 * (2 * q) ^ F) := by
            rw [← Nat.pow_mul]; congr 1
            rw [Nat.pow_succ, Nat.mul_comm, Nat.mul_assoc, Nat.mul_left_comm]
        _ ≤ ((N n + 1) ^ (2 * q - 1)) ^ (2 * (2 * q) ^ F) := Nat.pow_le_pow_left h _
        _ = ((N n + 1) ^ (2 * q) ^ F) ^ (2 * (2 * q - 1)) := by
            rw [← Nat.pow_mul, ← Nat.pow_mul]; congr 1
            ac_rfl
        _ ≤ (2 ^ (2 ^ n * (2 * q - 1) ^ F)) ^ (2 * (2 * q - 1)) := Nat.pow_le_pow_left ih _
        _ = 2 ^ (2 ^ (n + 1) * (2 * q - 1) ^ (F + 1)) := by
            rw [← Nat.pow_mul]; congr 1
            rw [Nat.pow_succ 2 n, Nat.pow_succ (2 * q - 1) F]
            ac_rfl
    · rw [if_neg h, Nat.add_zero]
      calc (N (n + 1) + 1) ^ (2 * q) ^ F
          ≤ ((N n + 1) ^ 2) ^ (2 * q) ^ F :=
            Nat.pow_le_pow_left (step_le_square next size n) _
        _ = ((N n + 1) ^ (2 * q) ^ F) ^ 2 := by
            rw [← Nat.pow_mul, ← Nat.pow_mul, Nat.mul_comm]
        _ ≤ (2 ^ (2 ^ n * (2 * q - 1) ^ F)) ^ 2 := Nat.pow_le_pow_left ih _
        _ = 2 ^ (2 ^ (n + 1) * (2 * q - 1) ^ F) := by
            rw [← Nat.pow_mul]; congr 1
            rw [Nat.pow_succ 2 n]
            ac_rfl

set_option exponentiation.threshold 600 in
/-- **At most 2^517 (2q - 1) slow steps**, whatever the roots. -/
theorem slow_le (q : Nat) (pos : 1 ≤ q) (n : Nat) : slow N q n ≤ 2 ^ 517 * (2 * q - 1) := by
  -- enough to bound it late in the history
  suffices late : ∀ j, slow N q (518 + j) ≤ 2 ^ 517 * (2 * q - 1) from
    Nat.le_trans (slow_mono N q (Nat.le_add_left n 518)) (late n)
  intro j
  have P := potential start next size q (518 + j)
  have low : 2 ^ 2 ^ (j + 1) ≤ N (518 + j) + 1 := by
    have D := theorem_D_size j (G (518 + j)) (rooted_history start next _) _ (size _)
    have e : 2 ^ 2 ^ (j + 1) = 2 ^ (2 ^ j) * 2 ^ (2 ^ j) := by
      rw [Nat.pow_succ 2 j, Nat.mul_two, Nat.pow_add]
    omega
  generalize slow N q (518 + j) = F at P ⊢
  have both := Nat.le_trans (Nat.pow_le_pow_left low ((2 * q) ^ F)) P
  rw [← Nat.pow_mul] at both
  have exps := (Nat.pow_le_pow_iff_right (by omega : 1 < 2)).mp both
  have split : 2 ^ (518 + j) = 2 ^ (j + 1) * 2 ^ 517 := by
    rw [← Nat.pow_add]; congr 1; omega
  rw [split, Nat.mul_assoc] at exps
  have key := Nat.le_of_mul_le_mul_left exps (Nat.two_pow_pos _)
  -- (2q)^F ≤ C (2q-1)^F forces F ≤ C (2q-1)
  generalize (2 : Nat) ^ 517 = C at key ⊢
  obtain ⟨b, hb⟩ : ∃ b, b = 2 * q - 1 := ⟨_, rfl⟩
  have b1 : 2 * q = b + 1 := by omega
  rw [← hb]
  rw [← hb, b1] at key
  have B := bernoulli b F
  have le : b ^ F * (b + F) ≤ b ^ F * (C * b) := by
    refine Nat.le_trans B (Nat.le_trans (Nat.mul_le_mul_right b key) ?_)
    exact Nat.le_of_eq (by ac_rfl)
  have := Nat.le_of_mul_le_mul_left le (Nat.pow_pos (by omega : 0 < b))
  omega

/-- **Each step almost squares**: for every q, from some k on,
(|G_k| + 1)^(2q-1) < (|G_{k+1}| + 1)^q. So log |G_{k+1}| / log |G_k| → 2. -/
theorem eventually_almost_square (q : Nat) (pos : 1 ≤ q) :
    ∃ K, ∀ k, K ≤ k → (N k + 1) ^ (2 * q - 1) < (N (k + 1) + 1) ^ q := by
  apply Classical.byContradiction
  intro never
  -- otherwise there are as many slow steps as we like
  have many : ∀ m, ∃ n, m ≤ slow N q n := by
    intro m
    induction m with
    | zero => exact ⟨0, Nat.zero_le _⟩
    | succ m ih =>
      obtain ⟨n, hn⟩ := ih
      have : ∃ k, n ≤ k ∧ (N (k + 1) + 1) ^ q ≤ (N k + 1) ^ (2 * q - 1) := by
        apply Classical.byContradiction
        intro none
        exact never ⟨n, fun k hk => Nat.lt_of_not_le fun h => none ⟨k, hk, h⟩⟩
      obtain ⟨k, hk, h⟩ := this
      refine ⟨k + 1, ?_⟩
      rw [slow_succ, if_pos h]
      have := slow_mono N q hk
      omega
  obtain ⟨n, hn⟩ := many (2 ^ 517 * (2 * q - 1) + 1)
  have := slow_le start next size q pos n
  omega

end
end Graph
end Unfolding
