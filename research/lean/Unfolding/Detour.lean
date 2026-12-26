import Unfolding.Basic

/-!
The detour lemma. Take a path x₀ … xₙ of a graph X with two-way arrows. If xᵢ
has a neighbour y off x₀ … xᵢ₊₁, the path of U(X) that follows x can spend two
extra steps there,

    (xᵢ, i) → (y, i+1) → (xᵢ, i+2) → (xᵢ₊₁, i+1),

and detours at different i never collide. So each such i that we pick adds
exactly 2 to the length, independently of the others.
-/

namespace Unfolding
open Graph

/-- A path of U(X), arrows forgotten, that ends at (xₙ, n) and takes the chosen
detours has length n + 2 · (number of detours). -/
theorem detour (X : Graph) (symm : ∀ a b, X.adj a b → X.adj b a)
    (x y : Nat → X.V) (n : Nat) (chosen : Nat → Bool)
    (start : X.start (x 0))
    (step : ∀ i, i < n → X.adj (x i) (x (i + 1)))
    (inj : ∀ i j, i ≤ n → j ≤ n → x i = x j → i = j)
    (side : ∀ i, i < n → chosen i = true →
      X.adj (x i) (y i) ∧ (∀ j, j ≤ i + 1 → y i ≠ x j))
    (node : X.Node (x n) n) :
    X.unfold.forget.HasPath (⟨(x n, n), node⟩ : X.unfold.V)
      (n + 2 * ((List.range n).filter chosen).length) := by
  -- the monotone path, and one step off it
  have along : ∀ m, m ≤ n → X.HasPath (x m) m := fun m hm =>
    hasPath_of_seq x m start (fun i hi => step i (by omega))
      (fun i j hi hj e => inj i j (by omega) (by omega) e)
  have aside : ∀ m, m < n → chosen m = true → X.HasPath (y m) (m + 1) := by
    intro m hm c
    obtain ⟨a, off⟩ := side m hm c
    have h := hasPath_of_seq (G := X) (fun j => if j ≤ m then x j else y m) (m + 1)
      (by simpa using start)
      (fun i hi => by
        by_cases h : i + 1 ≤ m
        · rw [if_pos (by omega : i ≤ m), if_pos h]
          exact step i (by omega)
        · have e : i = m := by omega
          subst e
          rw [if_pos (Nat.le_refl i), if_neg h]
          exact a)
      (fun i j hi hj e => by
        by_cases hi' : i ≤ m <;> by_cases hj' : j ≤ m <;> simp [hi', hj'] at e
        · exact inj i j (by omega) (by omega) e
        · exact absurd e.symm (off i (by omega))
        · exact absurd e (off j (by omega))
        · omega)
    simpa [show ¬ m + 1 ≤ m by omega] using h
  -- build the path of U(X) one index at a time
  suffices h : ∀ m (hm : m ≤ n) (hn : X.Node (x m) m),
      ∃ l, X.unfold.forget.IsPath ((⟨(x m, m), hn⟩ : X.unfold.V) :: l) ∧
        l.length = m + 2 * ((List.range m).filter chosen).length ∧
        ∀ a : X.unfold.V, a ∈ (⟨(x m, m), hn⟩ : X.unfold.V) :: l →
          a.val.2 ≤ m ∨ (a.val.2 = m + 1 ∧ ∃ i, i < m ∧ a.val.1 = x i) by
    obtain ⟨l, p, len, _⟩ := h n (Nat.le_refl _) node
    exact ⟨l, p, len⟩
  intro m
  induction m with
  | zero =>
    intro _ hn
    refine ⟨[], .start rfl, rfl, fun a ha => ?_⟩
    rw [List.mem_singleton.mp ha]
    exact Or.inl (Nat.le_refl _)
  | succ m ih =>
    intro hm hn
    have hm' : m < n := by omega
    obtain ⟨l, p, len, inv⟩ := ih (by omega) (along m (by omega)).node
    cases c : chosen m with
    | false =>
      refine ⟨_ :: l, .step p (Or.inl ⟨rfl, along m (by omega), Or.inr (step m hm')⟩) ?_,
        ?_, ?_⟩
      · intro h
        rcases inv _ h with h | ⟨_, i, hi, e⟩
        · simp at h; omega
        · have := inj (m + 1) i hm (by omega) e
          omega
      · show l.length + 1 = m + 1 + 2 * ((List.range (m + 1)).filter chosen).length
        rw [len]; simp [List.range_succ, List.filter_append, c]; omega
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | ha
        · exact Or.inl (Nat.le_refl _)
        · rcases inv a ha with h | ⟨h, _⟩
          · exact Or.inl (by omega)
          · exact Or.inl (by omega)
    | true =>
      obtain ⟨a, off⟩ := side m hm' c
      have Y := aside m hm' c
      -- the node we leave, and the two new nodes of the detour
      let r : X.unfold.V := ⟨(x m, m), (along m (by omega)).node⟩
      let s : X.unfold.V := ⟨(y m, m + 1), Y.node⟩
      let t : X.unfold.V := ⟨(x m, m + 2), Or.inr ⟨y m, m + 1, rfl, Y, Or.inr (symm _ _ a)⟩⟩
      have p1 : X.unfold.forget.IsPath (s :: r :: l) := by
        refine .step p (Or.inl ⟨rfl, along m (by omega), Or.inr a⟩) (fun h => ?_)
        rcases inv _ h with h | ⟨_, i, hi, e⟩
        · simp [s] at h; omega
        · exact off i (by omega) e
      have p2 : X.unfold.forget.IsPath (t :: s :: r :: l) := by
        refine .step p1 (Or.inl ⟨rfl, Y, Or.inr (symm _ _ a)⟩) (fun h => ?_)
        rcases List.mem_cons.mp h with h | h
        · have := congrArg (fun z : X.unfold.V => z.val.2) h
          simp [s, t] at this
        · rcases inv _ h with h | ⟨h, _⟩ <;> simp [t] at h <;> omega
      refine ⟨t :: s :: r :: l,
        .step p2 (Or.inr ⟨rfl, along (m + 1) hm, Or.inr (symm _ _ (step m hm'))⟩) (fun h => ?_),
        ?_, ?_⟩
      · rcases List.mem_cons.mp h with h | h
        · have := congrArg (fun z : X.unfold.V => z.val.2) h
          simp [t] at this
        rcases List.mem_cons.mp h with h | h
        · have e := congrArg (fun z : X.unfold.V => z.val.1) h
          exact off (m + 1) (Nat.le_refl _) (by simpa [s] using e.symm)
        rcases inv _ h with h | ⟨_, i, hi, e⟩
        · simp at h; omega
        · have := inj (m + 1) i hm (by omega) e
          omega
      · show l.length + 1 + 1 + 1 = m + 1 + 2 * ((List.range (m + 1)).filter chosen).length
        rw [len]; simp [List.range_succ, List.filter_append, c]; omega
      · intro b hb
        rcases List.mem_cons.mp hb with rfl | hb
        · exact Or.inl (Nat.le_refl _)
        rcases List.mem_cons.mp hb with rfl | hb
        · exact Or.inr ⟨rfl, m, by omega, rfl⟩
        rcases List.mem_cons.mp hb with rfl | hb
        · exact Or.inl (Nat.le_refl _)
        rcases inv b hb with h | ⟨h, _⟩
        · exact Or.inl (by omega)
        · exact Or.inl (by omega)

end Unfolding
