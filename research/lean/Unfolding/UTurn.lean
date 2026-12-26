import Unfolding.Basic

/-!
The U-turn lemma. Take two paths p and q of a graph X. A path
of U(X) can follow p from depth 0 down to depth D, turn at one node of depth
D + 1, and follow q back up to depth d:

    (p₀,0) … (p_D,D) → (m,D+1) → (q_D,D) … (q_d,d).

It is a path as soon as p and q are at different vertices at every index from d
to D. Its length is 2D + 2 − d, so two long paths of X give paths of U(X) of
every large length of one parity to the same node.
-/

namespace Unfolding
open Graph

theorem uturn (X : Graph)
    (p q : Nat → X.V) (m : X.V) (d D : Nat) (hd : d ≤ D)
    (sp : X.start (p 0)) (sq : X.start (q 0))
    (stepp : ∀ i, i < D → X.adj (p i) (p (i + 1)))
    (stepq : ∀ i, i < D → X.adj (q i) (q (i + 1)))
    (injp : ∀ i j, i ≤ D → j ≤ D → p i = p j → i = j)
    (injq : ∀ i j, i ≤ D → j ≤ D → q i = q j → i = j)
    (apart : ∀ i, d ≤ i → i ≤ D → p i ≠ q i)
    (mp : X.Next (p D) m) (mq : X.Next (q D) m)
    (node : X.Node (q d) d) :
    X.unfold.forget.HasPath (⟨(q d, d), node⟩ : X.unfold.V) (2 * D + 2 - d) := by
  have hp : ∀ i, i ≤ D → X.HasPath (p i) i := fun i hi =>
    hasPath_of_seq p i sp (fun j hj => stepp j (by omega))
      (fun j k hj hk e => injp j k (by omega) (by omega) e)
  have hq : ∀ i, i ≤ D → X.HasPath (q i) i := fun i hi =>
    hasPath_of_seq q i sq (fun j hj => stepq j (by omega))
      (fun j k hj hk e => injq j k (by omega) (by omega) e)
  -- the three parts of the path, as nodes of U(X)
  let down : (i : Nat) → i ≤ D → X.unfold.V := fun i h => ⟨(p i, i), (hp i h).node⟩
  let turn : X.unfold.V := ⟨(m, D + 1), Or.inr ⟨p D, D, rfl, hp D (Nat.le_refl _), mp⟩⟩
  let up : (i : Nat) → i ≤ D → X.unfold.V := fun i h => ⟨(q i, i), (hq i h).node⟩
  let f : Nat → X.unfold.V := fun k =>
    if h : k ≤ D then down k h
    else if k = D + 1 then turn
    else up (min (2 * D + 2 - k) D) (Nat.min_le_right _ _)
  have f1 : ∀ k, k ≤ D → (f k).val = (p k, k) := fun k h => by simp [f, h, down]
  have f2 : (f (D + 1)).val = (m, D + 1) := by
    simp [f, turn, show ¬ D + 1 ≤ D by omega]
  have f3 : ∀ k, D + 2 ≤ k → k ≤ 2 * D + 2 - d →
      (f k).val = (q (2 * D + 2 - k), 2 * D + 2 - k) := fun k h _ => by
    simp [f, up, show ¬ k ≤ D by omega, show k ≠ D + 1 by omega,
      show min (2 * D + 2 - k) D = 2 * D + 2 - k by omega]
  have last : f (2 * D + 2 - d) = ⟨(q d, d), node⟩ := by
    apply Subtype.ext
    rw [f3 _ (by omega) (Nat.le_refl _)]
    simp [show 2 * D + 2 - (2 * D + 2 - d) = d by omega]
  rw [← last]
  refine hasPath_of_seq (G := X.unfold.forget) f _ ?_ ?_ ?_
  · show (f 0).val.2 = 0
    rw [f1 0 (Nat.zero_le _)]
  · -- every step is an edge
    intro k hk
    show X.unfold.adj (f k) (f (k + 1)) ∨ X.unfold.adj (f (k + 1)) (f k)
    by_cases h1 : k + 1 ≤ D
    · left
      refine ⟨?_, ?_, ?_⟩
      · rw [f1 k (by omega), f1 (k + 1) h1]
      · rw [f1 k (by omega)]; exact hp k (by omega)
      · rw [f1 k (by omega), f1 (k + 1) h1]; exact Or.inr (stepp k (by omega))
    by_cases h2 : k = D
    · subst h2
      left
      refine ⟨?_, ?_, ?_⟩
      · rw [f1 k (Nat.le_refl _), f2]
      · rw [f1 k (Nat.le_refl _)]; exact hp k (Nat.le_refl _)
      · rw [f1 k (Nat.le_refl _), f2]; exact mp
    by_cases h3 : k = D + 1
    · subst h3
      right
      have e := f3 (D + 1 + 1) (by omega) (by omega)
      rw [show 2 * D + 2 - (D + 1 + 1) = D by omega] at e
      refine ⟨?_, ?_, ?_⟩
      · rw [e, f2]
      · rw [e]; exact hq D (Nat.le_refl _)
      · rw [e, f2]; exact mq
    · right
      have e := f3 k (by omega) (by omega)
      have e' := f3 (k + 1) (by omega) (by omega)
      have s : 2 * D + 2 - k = 2 * D + 2 - (k + 1) + 1 := by omega
      refine ⟨?_, ?_, ?_⟩
      · rw [e, e']; exact s
      · rw [e']; exact hq _ (by omega)
      · rw [e, e', s]
        exact Or.inr (stepq _ (by omega))
  · -- no node is used twice
    intro i j hi hj eq
    have part : ∀ k, k ≤ 2 * D + 2 - d →
        (k ≤ D ∧ (f k).val = (p k, k)) ∨
        (k = D + 1 ∧ (f k).val = (m, D + 1)) ∨
        (D + 2 ≤ k ∧ (f k).val = (q (2 * D + 2 - k), 2 * D + 2 - k)) := by
      intro k hk
      by_cases h1 : k ≤ D
      · exact Or.inl ⟨h1, f1 k h1⟩
      by_cases h2 : k = D + 1
      · exact Or.inr (Or.inl ⟨h2, by subst h2; exact f2⟩)
      · exact Or.inr (Or.inr ⟨by omega, f3 k (by omega) hk⟩)
    have v := congrArg Subtype.val eq
    rcases part i hi with ⟨a, x⟩ | ⟨a, x⟩ | ⟨a, x⟩ <;>
      rcases part j hj with ⟨b, y⟩ | ⟨b, y⟩ | ⟨b, y⟩ <;>
      rw [x, y] at v <;> have w := congrArg Prod.fst v <;>
      have z := congrArg Prod.snd v <;> simp only at w z
    · exact z
    · omega
    · exact absurd (z ▸ w) (apart _ (by omega) (by omega))
    · omega
    · omega
    · omega
    · exact absurd (z ▸ w).symm (apart _ (by omega) (by omega))
    · omega
    · omega

end Unfolding
