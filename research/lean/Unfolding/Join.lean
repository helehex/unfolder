import Unfolding.Basic

/-!
Joining every root of one graph (`docs/walks/join.md`).

`h` is a height that changes by one along every arrow: the time of a node in a graph of a
history. A walk from the root `r` ends its `d`-th step at time `h r + d + 1`. Over all roots,
the times at which a path ends on `v` are every other integer from `h v` up to the largest.
-/

namespace Unfolding

variable {G : Graph}

/-- The oldest vertex of the path `v :: l`, its root. -/
def rootOf (v : G.V) (l : List G.V) : G.V := (v :: l).getLast (by simp)

theorem rootOf_cons (w u : G.V) (l : List G.V) : rootOf w (u :: l) = rootOf u l := by
  simp [rootOf]

/-- **No time is skipped.** If a path from `r` to `v` has length `d`, then for every `n` with
`h v + 2n ≤ h r + d` some path to `v`, from some root `r'`, has `h r' + d' = h v + 2n`.
It is a last part of the first path. -/
theorem every_other_time (h : G.V → Nat)
    (step : ∀ a b, G.adj a b → h b = h a + 1 ∨ h a = h b + 1) (any : ∀ v, G.start v)
    {p : List G.V} (hp : G.IsPath p) :
    ∀ v l, p = v :: l → ∀ n, h v + 2 * n ≤ h (rootOf v l) + l.length →
      ∃ l', G.IsPath (v :: l') ∧ (∀ x ∈ l', x ∈ l) ∧
        h (rootOf v l') + l'.length = h v + 2 * n := by
  induction hp with
  | start =>
    intro v l e n hn
    cases e
    refine ⟨[], .start (any _), by simp, ?_⟩
    simp [rootOf] at hn ⊢
    omega
  | @step u w q _ a new ih =>
    intro v l e n hn
    cases e
    cases n with
    | zero => exact ⟨[], .start (any _), by simp, by simp [rootOf]⟩
    | succ n =>
      rw [rootOf_cons, List.length_cons] at hn
      have s := step u w a
      -- the same target, seen one step earlier, at `u`
      obtain ⟨m, hm⟩ : ∃ m, h u + 2 * m + 1 = h w + 2 * (n + 1) := by
        rcases s with s | s
        · exact ⟨n + 1, by omega⟩
        · exact ⟨n, by omega⟩
      obtain ⟨l', p', sub, val⟩ := ih u q rfl m (by omega)
      have fresh : w ∉ u :: l' := by
        intro hw
        apply new
        rcases List.mem_cons.mp hw with rfl | hw
        · exact List.mem_cons_self
        · exact List.mem_cons_of_mem _ (sub _ hw)
      refine ⟨u :: l', .step p' a fresh, ?_, ?_⟩
      · intro x hx
        rcases List.mem_cons.mp hx with rfl | hx
        · exact List.mem_cons_self
        · exact List.mem_cons_of_mem _ (sub _ hx)
      · rw [rootOf_cons, List.length_cons]
        omega

/-- The same for walks from every root of `G`. -/
theorem every_other_time_of_roots (h : G.V → Nat)
    (step : ∀ a b, G.adj a b → h b = h a + 1 ∨ h a = h b + 1)
    {v l} (p : G.everywhere.IsPath (v :: l)) (n : Nat)
    (hn : h v + 2 * n ≤ h (rootOf (G := G) v l) + l.length) :
    ∃ l', G.everywhere.IsPath (v :: l') ∧ h (rootOf (G := G) v l') + l'.length = h v + 2 * n := by
  obtain ⟨l', p', _, val⟩ :=
    every_other_time (G := G.everywhere) h step (fun _ => trivial) p v l rfl n hn
  exact ⟨l', p', val⟩

end Unfolding
